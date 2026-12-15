shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "res://memory/opera/salon/nap.gdshaderinc"
#include "res://memory/opera/salon/salon.gdshaderinc"

uniform bool moving = false;
uniform float show_time = 0.;
varying vec3 world_p;
varying vec3 world_n;

void vertex() {
	if (moving) VERTEX += sway(VERTEX, show_time);
	world_p = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	world_n = MODEL_NORMAL_MATRIX*NORMAL;
}

void fragment() {
	vec3 slope;
	float rough;
	vec3 velvet = pile(UV/SWATCH,enamel(COLOR.rgb),abs(dot(NORMAL,VIEW)),slope,rough);
	vec3 n = normalize(world_n);
	float folded = smoothstep(-.17,.73,n.z);
	float crown = .31+.69*folded;
	float cord = 1.-.36*exp(-19.*abs(world_p.y-4.187));
	if (moving) {
		// Red bounce from the wings. A soft cool edge picks up the cyc.
		float pleat = sin(UV.x*92.+2.8*sin(UV.y*2.93))+sin(UV.x*147.+.57*cos(UV.y*7.1));
		float needle = 1.-smoothstep(.0,.002,abs(fract(UV.x*.883)-.5));
		float gathered = 1.-smoothstep(.0,.317,abs(world_p.y-4.204));
		velvet *= vec3(.996,.839,.894)*cord*(1.+(.022+.046*gathered)*pleat-.108*needle);
		EMISSION = velvet*(.106+.156*crown)*vec3(1.,.811,.847);
		EMISSION += vec3(.037,.045,.089)*max(0.,-sign(world_p.x)*n.x)*smoothstep(4.,4.86,abs(world_p.x));
	} else {
		EMISSION = velvet*(.048+.073*max(n.y,0.));
	}
	ALBEDO = velvet;
	NORMAL_MAP = slope;
	NORMAL_MAP_DEPTH = .73;
	ROUGHNESS = rough;
	SPECULAR = .215;
	RIM = .15;
	RIM_TINT = .81;
}
