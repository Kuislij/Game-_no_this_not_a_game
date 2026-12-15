shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://memory/opera/salon/salon.gdshaderinc"
varying vec3 facet;
varying vec3 house;
void vertex() {
	facet = MODEL_NORMAL_MATRIX*NORMAL;
	house = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

void fragment() {
	vec3 n = normalize(facet);
	vec3 ray = normalize(CAMERA_POSITION_WORLD-house);
	vec3 r = reflect(-ray,n);
	float rim = pow(1.-clamp(abs(dot(n,ray)),.0,1.),3.);
	float flame = pow(max(.0,dot(r,normalize(vec3(.74,.363,.668)))),22.);
	float flash = pow(max(.0,dot(r,normalize(vec3(-.84,.181,.517)))),17.);
	float silver = pow(max(.0,dot(r,normalize(vec3(.066,-.557,-.74)))),12.);
	float tier = sin(atan(house.x,house.z-5.23)*16.)*.5+.5;
	float core = smoothstep(8.76,10.17,house.y);
	float glass = .686+.171*tier+.159*abs(r.x)+.084*core;
	vec3 glow = enamel(COLOR.rgb)*glass+vec3(.119,.095,.081)*rim;
	glow += vec3(.945,.898,.84)*(flame+flash)+silver*vec3(.654,.812,.987);
	ALBEDO = glow;
}
