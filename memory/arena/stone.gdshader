shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Linear data. Red carries sRGB luminance, green inverse roughness, blue occlusion.
uniform sampler2D cast_cra : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D cast_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 p;
varying vec3 face;

void vertex() {
	p = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	face = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

float segment_distance(vec2 pos, float z0, float z1) {
	return length(vec2(pos.x, pos.y - clamp(pos.y,z0,z1)));
}

void fragment() {
	vec3 n = normalize(face);
	vec3 t = abs(n.y)>.5 ? vec3(1.,0.,0.) : normalize(cross(vec3(0.,1.,0.),n));
	vec3 b = cross(n,t);
	// The horizontal and upright casts have independent UVs. Compute the
	// derivatives before shifting slabs, or the boundary fetches the last mip.
	vec2 q = vec2(dot(t,p),-dot(b,p))/2.4;
	vec2 dx = dFdx(q);
	vec2 dy = dFdy(q);
	float index = floor(p.x/1.2+.5);
	vec2 uv = q + vec2(.6103,.2751)*index;
	vec3 raw = textureGrad(cast_cra,uv,dx,dy).rgb;
	raw = .5 + (raw-.5)*vec3(.6135,-.51282,2.04082);
	vec2 slope = textureGrad(cast_n,uv,dx,dy).rg*2.-1.;
	float chips = .5+(texture(cast_cra,q*1.873+vec2(.342,.13)).b-.5)*2.04082;
	float grit = .410+.469*(raw.r-.5)+.086*(chips-.56);
	float rough = .77+.55*(raw.g-.5);
	float shade = .91+.16*raw.b;
	vec3 color = grit*vec3(.975,.99,1.);
	float tangent = .402;

	// Small recessed joints, worn arrises and grime at the foot of the riser.
	float joint = (fract(p.x/1.2+.5)-.5)*1.2;
	float dist = abs(joint)+.004*(chips-.56);
	float pixel = min(.012,fwidth(p.x));
	float gap = 1.-smoothstep(.002-pixel,.004+pixel,dist);
	float bevel = 1.-smoothstep(.003,.010+pixel,dist);
	shade *= 1.-.54*gap-.11*bevel;
	n.x -= sign(joint)*bevel*(1.-gap)*.49;
	rough += .08*bevel;
	if (face.y>.5) {
		float traffic = 1.-smoothstep(.14,.46,abs(p.z+.033));
		rough -= .074*traffic;
		shade *= .792+.134*traffic;
		// Old safety pigment breaks up at gritty high spots and slab joints.
		float line = abs(p.z+.508) + .008*(chips-.56);
		float edge = min(.025,fwidth(p.z));
		float stripe = 1.-smoothstep(.024-edge,.028+edge,line);
		float cover = smoothstep(.40,.56,raw.r*.49+raw.b*.27+chips*.24);
		stripe *= (.16+.84*cover)*(1.-gap);
		color = mix(color,vec3(.915,.681,.263)*(.77+.49*raw.r),stripe);
		rough = mix(rough,.615,stripe);
		tangent *= 1.-stripe*.4;
		float riser = p.y < .1 ? .634 : 1.448;
		shade *= .68+.32*smoothstep(.0,.14,abs(p.z-riser));
		float x = abs(fract(p.x/.6+.5)-.5)*.6;
		float foot = segment_distance(vec2(x-.185,p.z-(p.y>.1 ? 1.19 : .0)),.031,.217);
		float rail = length(vec2((fract(p.x/1.35)-.5)*1.35,p.z+.724));
		bool seat = p.x>-.305 || abs(p.x+5.4)<.305 || p.x< -7.51 || p.y>.1;
		float proximity = seat ? min(foot,rail) : rail;
		shade *= .66+.34*smoothstep(.016,.109,proximity);
	} else {
		shade *= .56+.262*smoothstep(.001,.08,p.y);
		float lip = 1.-smoothstep(.0,.016,abs(.47-p.y));
		n.y += .424*lip;
		color *= .978+.093*lip;
	}
	color *= shade;
	NORMAL = normalize(mat3(VIEW_MATRIX)*(n+tangent*(t*slope.x+b*slope.y)));
	ALBEDO = OUTPUT_IS_SRGB ? color : pow(color,vec3(2.2));
	ROUGHNESS = clamp(rough,.51,.96);
	SPECULAR = .26;
}
