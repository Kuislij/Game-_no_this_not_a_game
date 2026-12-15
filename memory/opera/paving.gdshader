shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Metres in world XZ. Data textures are linear. OpenGL +Y points up the
// source image, i.e. towards -Z on the square.
uniform sampler2D setts_rgb : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D setts_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D setts_rah : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D press_crh : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D press_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D loose_crh : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D loose_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D traffic : repeat_disable, filter_linear_mipmap;
uniform bool facade_lamps = true;
uniform vec4 bases; // Seat and plinth centres from the actual jump supports.

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
}

float pool(vec2 pos, vec2 aspect) {
	vec2 gap = (pos - world.xz) * aspect;
	return exp(-dot(gap, gap));
}

float reflection(vec3 towards, vec3 normal_world, vec2 delta) {
	// Low streak of reflected light on wet stone. A broad source softens
	// the reflection as the camera moves, rough snow breaks it up.
	vec3 source = normalize(vec3(delta.x, .69, delta.y));
	float h = max(0., dot(normal_world, normalize(source + towards)));
	float fade = max(0., 1. - .014 * dot(delta, delta));
	return (pow(h, 128.) + .39 * pow(h, 21.)) * fade;
}

// A broad window reflected in a discontinuous film of water. At grazing
// angles the source is elongated along the line of sight. Stone normal and
// slab exposure break up the reflection at seams and where salt snow sticks.
float wet_source(vec3 view, vec3 water, vec3 point, float spread) {
	vec3 delta=point-world;
	float distance2=dot(delta,delta);
	vec3 dir=delta*inversesqrt(distance2);
	vec3 bisector=normalize(view+dir);
	vec3 b=water-bisector;
	vec2 across=vec2(-view.z,view.x);
	float lateral=dot(b.xz,across);
	float s=dot(b,b)+1.6*lateral*lateral;
	float image=exp(-134.*s/spread)+.28*exp(-19.*s/spread);
	return image*exp(-.019*distance2);
}

void fragment() {
	vec2 p = world.xz;
	vec3 wear = texture(traffic, (p + vec2(13.,4.)) / vec2(44.,22.)).rgb;
	vec2 path_uv = p * .50 + .052 * wear.bb;
	vec2 snow_uv = p * .78;
	vec2 stones = p / 1.50;
	vec3 powder = texture(loose_crh, snow_uv).rgb;
	vec3 rut = texture(press_crh, path_uv).rgb;
	vec3 pbr = texture(setts_rah, stones).rgb;
	vec3 cobble = texture(setts_rgb, stones).rgb;
	// Remove the measurable DC bias of these three older OpenGL scans
	// at source-flat texels before combining their tangent directions.
	vec2 n_worn = 2.*(texture(press_n, path_uv).rg - vec2(.590,.597));
	vec2 n_fresh = 2.*(texture(loose_n, snow_uv).rg - vec2(.579,.581));
	vec2 n_stone = 2.*(texture(setts_n, stones).rg - vec2(.533));
	float drift = wear.b - .5;
	// Add a finer-scale layer of dislodged grains at the edge of the path.
	// Keep fine variation off wet stone and attenuate with the texture mips.
	vec3 chips = texture(loose_crh,vec2(-p.y,p.x)*1.84).rgb;
	powder.rg = (powder.rg-.5)*vec2(.37,.32) + vec2(.37,.43);
	chips.rg = (chips.rg-.5)*vec2(.37,.32) + vec2(.37,.43);
	pbr.r = pbr.r*.42+.58;
	float relief = .64*(rut.b - .46) + .47*(rut.r - .55) + .48*(powder.b - .52);
	float compact = smoothstep(.08,.57,wear.r - .19*relief);
	float wet = smoothstep(.18,.93,wear.g + .13*wear.r - .47*(pbr.g-.64));
	float hollow = smoothstep(.11,.82,pbr.g);
	float fine = (chips.r - .37) + .32*(chips.b-.55);
	float exposure = wear.r - .69*relief - .22*drift + .17*(pbr.b-.44) - .87*fine;
	float bare = smoothstep(.685,.823,exposure);
	float slush = smoothstep(.49,.68,exposure);
	float edge = 4.*bare*(1.-bare);
	float runoff = bare * wet;

	// Clear grit is darker at the base of a sett. Powder gathers in pockets
	// everywhere except on the heavily trodden wet strip.
	vec3 powder_colour = vec3(.83,.895,.97) * (.53 + .91*powder.r + .109*drift + .24*fine);
	vec3 packed_colour = vec3(.76,.812,.867) * (.54 + .74*rut.r);
	vec3 snow_colour = mix(powder_colour,packed_colour,compact);
	snow_colour *= 1. - (.085 + .12*wet) * slush + .23*fine + .094*edge;
	vec3 slab_colour = cobble * vec3(1.18,1.22,1.27) * (.61 + .43*hollow);
	slab_colour *= (1.-.24*wet) * (.94+.14*wear.b);
	ALBEDO = mix(snow_colour,slab_colour,bare);
	AO = mix(.96,.54 + .46*hollow,bare);
	AO_LIGHT_AFFECT = .58;

	// Local ambient occlusion under the raised seat, cast iron shoes and
	// lowest granite step. The directional shadow only catches direct light.
	vec2 a = abs(p - bases.xy);
	vec2 seat = max(a - vec2(.68,.16), vec2(0.))*vec2(2.94,3.54);
	vec2 pier = max(abs(p - bases.zw) - vec2(.415), vec2(0.));
	float ring = 1.-smoothstep(.059,.134,length(a - vec2(.723,.26)));
	float shelter = .32*exp(-dot(seat,seat))+.53*ring+.42*exp(-48.*dot(pier,pier));
	AO *= 1.-shelter;
	ALBEDO *= 1.-shelter*.39;

	vec2 grooves = mix(n_fresh*.90, n_worn*.91, compact);
	vec2 slope = mix(grooves*(1.-.23*slush), n_stone*(1.12-.32*wet),bare);
	slope += edge * (.39*n_worn + .47*n_fresh);
	vec3 n = normalize(vec3(slope.x,1.,-slope.y));
	NORMAL = mat3(VIEW_MATRIX)*n;
	float stone_rough = mix(.84*pbr.r,.13+.21*pbr.r,wet);
	float rime = .65 + .35*mix(powder.g,rut.g,compact);
	ROUGHNESS = clamp(mix(rime - .20*compact - .16*slush,stone_rough,bare),.19,.97);
	SPECULAR = mix(.26,.46,runoff);

	if (facade_lamps) {
		float lamp = .38*pool(vec2(18.91,11.44),vec2(.39,.337)) + .51*pool(vec2(25.47,4.1),vec2(.43,.313));
		lamp += .31*pool(vec2(26.63,-7.33),vec2(.37,.32));
		lamp += .18*pool(vec2(21.3,4.87),vec2(.72,.79)) + .16*pool(vec2(22.7,1.66),vec2(.91,.646));
		lamp += .26*pool(vec2(0.,5.46),vec2(.123,.36));
		vec3 view = normalize(CAMERA_POSITION_WORLD - world);
		float shine = reflection(view,n,vec2(21.3,4.87)-p);
		shine += reflection(view,n,vec2(22.7,1.16)-p);
		shine += reflection(view,n,vec2(25.47,4.1)-p);
		float skim = pow(1.-clamp(dot(view,n),0.,1.),4.);
		float slick = runoff*smoothstep(.22,.74,wet-.27*(pbr.b-.44));
		float frost = pow(max(0.,dot(n,normalize(vec3(.8,.32,-.55)+view))),25.);
		EMISSION = ALBEDO*vec3(1.,.52,.184)*(lamp + .086*frost*compact);
		vec3 film=normalize(mix(vec3(0.,1.,0.),n,.46+.27*pbr.g));
		float reflected=wet_source(view,film,vec3(21.3,1.76,4.87),1.31);
		reflected+=wet_source(view,film,vec3(18.91,3.8,11.44),1.42);
		reflected+=wet_source(view,film,vec3(25.47,3.8,4.1),1.53);
		reflected+=.54*wet_source(view,film,vec3(22.17,1.44,1.16),.92);
		float melt=wet*mix(.17*slush,smoothstep(.02,.7,pbr.g),bare);
		EMISSION+=vec3(1.,.69,.363)*(.36*shine*slick+reflected*melt*.625);

		EMISSION += vec3(.15,.23,.33)*skim*slick;
	}
}
