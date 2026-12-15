shader_type spatial;
render_mode cull_disabled;

uniform float show_time = 0.0;
#include "res://memory/opera/salon/nap.gdshaderinc"
uniform float edge = 1.0;
uniform bool gauze = false;

varying float ridge;

void vertex() {
	float y = UV.y;
	float u = UV.x * 47.124;
	if (!gauze) u += 1.15*sin(16.1*UV.x+2.6*y)+0.4*sin(u*0.6);
	float wind = sin(show_time*1.65 + 1.4*edge - 2.5*y + UV.x*2.6);
	u += (0.18 + 0.28 * wind)*y;
	float wave = sin(u) + 0.31*cos(1.86*u);
	float width = mix(0.35, 1.0, smoothstep(0.12,1.0,y));
	float z = wave*width * (gauze ? 0.051 : 0.14);
	if (gauze) {
		VERTEX.x += 0.05*y*y*(wind + edge);
		VERTEX.z += z + (0.34+0.20*wind)*y*y;
	} else {
		VERTEX.z += z;
		VERTEX.x += edge*1.26*pow(max(sin(PI*y),0.),1.48) + y*y*0.095*wind;
	}
	VERTEX.y += wave*0.058*y*y;
	ridge = wave*0.42+0.52;
	NORMAL = normalize(vec3(-0.74*cos(u)*width,0.07,0.62));
}

void fragment() {
	vec3 slope;
	float rough;
	vec2 at = UV*vec2(3.25,7.38)/SWATCH;
	vec3 velvet = pile(at,vec3(.600,.119,.172),dot(NORMAL,VIEW),slope,rough);
	// Two lines of couching and a woven diamond border along the hem.
	float hem_y = abs(UV.y-.961);
	float hem = 1.-smoothstep(.0033,.0045,hem_y);
	float pattern = abs(fract(32.*UV.x)-.5)*2.+hem_y/.0038;
	float thread = (1.-smoothstep(.095,.29,abs(pattern-.81)))*(1.-smoothstep(.13,.5,fwidth(pattern)));
	float pinch = 1.-smoothstep(.0,.106,abs(UV.y-.565));
	float crease = sin(UV.x*123.+ridge*6.+.8*sin(UV.y*26.));
	float gather = pinch*(.72+.28*sin(UV.x*31.+4.*UV.y));
	float stitch = 1.-smoothstep(.00045,.0011,abs(abs(UV.y-.961)-.006));
	vec3 dye = gauze ? vec3(.82,.61,.39) : velvet;
	dye *= (1.-.34*gather)*(1.+(.071+.064*gather)*crease);
	dye = mix(dye,vec3(.79,.48,.21)*(1.+thread*.39),hem+.78*stitch);
	ALBEDO = dye*(.26+ridge*.75);
	NORMAL_MAP = slope+vec3(.053,.017,.0)*crease;
	NORMAL_MAP_DEPTH = .86;
	ROUGHNESS = mix(rough,.53,hem);
	SPECULAR = .26;
	RIM = .15;
	RIM_TINT = .77;
	EMISSION = dye*(gauze ? .45 : .12)*ridge;
}
