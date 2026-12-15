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
varying vec3 terrain;

void vertex() {
	terrain = normalize(MODEL_NORMAL_MATRIX*NORMAL);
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
	// Shelter and melt: use the geometry of each depression and the leeward
	// face of each snowbank, independently of the camera direction.
	float cleft = 1.-smoothstep(-.0115,-.0012,world.y);
	float bank = smoothstep(.008,.114,world.y);
	float bare = smoothstep(.626,.785,exposure+.062*(pbr.g-.67))*(1.-bank);
	float slush = smoothstep(.49,.68,exposure);
	float edge = 4.*bare*(1.-bare);
	float runoff = bare * wet;
	vec2 block = floor(stones*10.+.019);
	float cut = fract(52.982*fract(dot(block,vec2(.06711056,.00583715))));
	float salt = smoothstep(.39,.73,exposure)*(1.-smoothstep(.72,.93,exposure));
	float fines = smoothstep(.38,.63,chips.r+.34*chips.b-.17);

	// Clear grit is darker at the base of a sett. Powder gathers in pockets
	// everywhere except on the heavily trodden wet strip.
	vec3 powder_colour = vec3(.83,.895,.97) * (.53 + .91*powder.r + .109*drift + .24*fine);
	vec3 packed_colour = vec3(.76,.812,.867) * (.54 + .74*rut.r);
	vec3 snow_colour = mix(powder_colour,packed_colour,compact);
	snow_colour *= 1. - (.085 + .12*wet) * slush + .23*fine + .094*edge;
	vec3 slab_colour = cobble * vec3(1.18,1.22,1.27) * (.61 + .43*hollow);
	slab_colour *= (1.-.24*wet) * (.94+.14*wear.b);
	slab_colour *= (.86+.25*cut)*(1.-.26*cleft);
	slab_colour *= mix(vec3(1.,.945,.94),vec3(.88,.955,1.08),cut);
	snow_colour *= mix(vec3(1.),vec3(.91,.935,.96),.93*salt);
	snow_colour *= (.945-.12*cleft+.035*bank+.08*bank*terrain.x);
	ALBEDO = mix(snow_colour,slab_colour,bare);
	ALBEDO = mix(ALBEDO,vec3(.54,.56,.58),.31*salt*fines);
	ALBEDO *= 1.-.18*smoothstep(.04,.44,1.-terrain.y);
	AO = mix(.96,.54 + .46*hollow,bare);
	AO_LIGHT_AFFECT = .58;

	// Local ambient occlusion under the raised seat, cast iron shoes and
	// lowest granite step. The directional shadow only catches direct light.
	vec2 a = abs(p - bases.xy);
	vec2 seat = max(a - vec2(.68,.16), vec2(0.))*vec2(2.94,3.54);
	vec2 pier = max(abs(p - bases.zw) - vec2(.415), vec2(0.));
	float ring = 1.-smoothstep(.059,.134,length(a - vec2(.723,.26)));
	float shelter = .32*exp(-dot(seat,seat))+.53*ring+.42*exp(-48.*dot(pier,pier));
	shelter += .53*pool(vec2(21.22,4.726),vec2(1.13,1.13));
	shelter += .29*pool(vec2(25.47,4.1),vec2(2.48,2.25))+.39*pool(vec2(18.91,11.44),vec2(2.31,2.36));
	shelter += .19*exp(-abs(22.13-world.x)*3.5)*smoothstep(-.6,.11,-p.y);
	shelter = min(.86,shelter);
	AO *= (1.-shelter)*(1.-.39*cleft);
	ALBEDO *= 1.-shelter*.39;

	vec2 grooves = mix(n_fresh*.90, n_worn*.91, compact);
	vec2 slope = mix(grooves*(1.-.23*slush), n_stone*(1.12-.32*wet),bare);
	slope += edge * (.39*n_worn + .47*n_fresh);
	vec3 n = normalize(mix(vec3(0.,1.,0.),terrain,.83-.25*bare)+vec3(slope.x,0.,-slope.y));
	n=normalize(mix(n,vec3(0.,1.,0.),runoff*cleft*.59));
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
		EMISSION = ALBEDO*vec3(.764,.517,.312)*(lamp + .074*frost*compact);
		vec3 film=normalize(mix(vec3(0.,1.,0.),n,.46+.27*pbr.g));
		float reflected=wet_source(view,film,vec3(21.3,1.76,4.87),1.31);
		reflected+=wet_source(view,film,vec3(18.91,3.8,11.44),1.42);
		reflected+=wet_source(view,film,vec3(25.47,3.8,4.1),1.53);
		reflected+=.54*wet_source(view,film,vec3(22.17,1.44,1.16),.92);
		float melt=wet*mix(.17*slush,smoothstep(.02,.7,pbr.g),bare);
		EMISSION+=vec3(.961,.755,.488)*(.33*shine*slick+reflected*melt*.539);

		// Reflections of the book-shaped playbill case and lanterns in the
		// meltwater. The film only levels inside low, saturated joints.
		float flood = smoothstep(.31,.82,wear.g+.24*cleft+.29*wear.r-.21*pbr.b);
		float shine_mask=bare*(.18+.82*flood);
		vec3 puddle = normalize(mix(vec3(0.,1.,0.),n,.49-.29*flood));
		float ribbons = wet_source(view,puddle,vec3(21.28,2.27,4.71),.61)*1.21;
		ribbons += wet_source(view,puddle,vec3(25.47,3.98,4.1),.68);
		ribbons += wet_source(view,puddle,vec3(18.91,3.8,11.44),.76);
		ribbons += .57*wet_source(view,puddle,vec3(22.66,1.24,1.28),.92);
		ribbons += .66*wet_source(view,puddle,vec3(21.46,2.71,1.93),.84);
		EMISSION += vec3(.97,.672,.366)*ribbons*shine_mask*.831;
		EMISSION += vec3(.21,.32,.49)*skim*shine_mask*(.41+.84*cleft);
		float fleck = pow(max(0.,dot(n,normalize(view+vec3(.68,.57,-.49)))),242.);
		EMISSION += vec3(.51,.68,.85)*fleck*(1.-bare)*(.06+.31*fines);
		ROUGHNESS=mix(ROUGHNESS,.18+.096*pbr.r,.73*shine_mask);
	}
}
