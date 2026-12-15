shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "res://memory/opera/salon/salon.gdshaderinc"

uniform int surface = 0;
varying vec3 world_n;
varying vec3 world_p;
void vertex() {
	world_n = MODEL_NORMAL_MATRIX*NORMAL;
	world_p = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
float grain(vec2 at) {
	vec3 n = fract(at.xyx*vec3(.1417,.1323,.1529));
	n += dot(n,n.yzx + 31.7);
	return fract((n.x+n.y)*n.z);
}
float frost_wash(vec2 at) {
	vec2 cell = floor(at);
	vec2 f = fract(at);
	f = f*f*(3.-2.*f);
	return mix(mix(grain(cell),grain(cell+vec2(1.,0.)),f.x),
			   mix(grain(cell+vec2(0.,1.)),grain(cell+vec2(1.)),f.x),f.y);
}
void fragment() {
	vec3 dye = enamel(COLOR.rgb);
	ALBEDO = dye;
	ROUGHNESS = .614;
	SPECULAR = .28;
	if (surface==1) {
		float row = fract(UV.y*21.);
		float bars = step(.241,row)*step(row,.763);
		float lines = step(.643,fract(row*8.775))*bars;
		float note = step(.678,fract(sin(floor(UV.x*86.)+floor(UV.y*21.))*317.693))*bars;
		float ink = max(lines,note)*(1.-smoothstep(.002,.011,fwidth(UV.y)));
		ALBEDO = dye*(1.-ink*.718);
		EMISSION = ALBEDO*.312;
	} else if (surface==2) {
		vec2 at = vec2(world_p.x+.418*world_p.z,world_p.y-world_p.z*.167);
		float cloud = frost_wash(at*vec2(1.776,9.74)+frost_wash(at*5.15));
		float flake = grain(floor(at*182.));
		float frost = .714+.165*normalize(world_n).y+.067*sin(3.1*world_p.x);
		frost += .164*cloud+.083*flake+.058*frost_wash(at*23.);
		frost *= .63+.37*smoothstep(.981,1.173,world_p.y);
		ALBEDO = dye*.226;
		EMISSION = dye*vec3(.744,.833,.99)*frost;
	} else if (surface==3) {
		float skin = abs(dot(NORMAL,VIEW));
		EMISSION = dye*mix(vec3(.949,.735,.517),vec3(1.284,1.176,1.113),skin);
		ALBEDO = vec3(.022);
	}
}
