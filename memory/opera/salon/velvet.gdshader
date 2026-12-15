shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

#include "res://memory/opera/salon/nap.gdshaderinc"

varying vec2 cloth;
varying vec2 panel;
varying vec2 extent;
varying float soft_edge;
varying float welt;

void vertex() {
	vec3 scale = vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	vec3 center = MODEL_MATRIX[3].xyz;
	bool rounded = abs(scale.x-scale.z)<.0001;
	bool headrest = abs(scale.x-.524)<.001;
	extent = .5*vec2(length(TANGENT*scale),length(BINORMAL*scale));
	panel = extent*(2.*UV-1.);
	soft_edge = (rounded || headrest) ? 0. : min(.025,min(extent.x,extent.y)*.45);
	welt = (!rounded && abs(scale.x-.51)<.001 && abs(NORMAL.z)>.95) ? 1. : 0.;
	// A cylinder wraps around its local Y axis. Godot reserves the lower
	// half of the cylinder's UV for the caps. Do not stretch the pile along it.
	vec2 size = rounded ? vec2(PI*scale.x,2.*scale.y) : 2.*extent;
	if (headrest) size = vec2(2.16*scale.x,1.49*scale.y);
	cloth = UV*size/SWATCH + fract(center.xz*1.927);
}

void fragment() {
	vec3 slope;
	float rough;
	vec3 dye = COLOR.rgb * vec3(1.075,.895,.91);
	vec3 cloth_color = pile(cloth,dye,dot(NORMAL,VIEW),slope,rough);
	vec2 gap = extent-abs(panel);
	vec2 roll = (1.-smoothstep(vec2(0.),vec2(max(.001,soft_edge)),gap))*float(soft_edge>.0);
	// Fade into the padded roll at the shoulder of a seat back.
	float seam = welt*(1.-smoothstep(.0008,.0034,abs(gap.x-.016)));
	float welt_light = welt*(1.-smoothstep(.0004,.0032,abs(gap.x-.021)));
	float fade = smoothstep(.013,.083,gap.y);
	float roll_light = max(roll.x,roll.y)*.048;
	ALBEDO = cloth_color*(1.+roll_light+fade*(.135*welt_light-.33*seam));
	NORMAL_MAP = vec3(slope.rg+.23*roll*sign(panel)*vec2(1.,-1.),1.);
	NORMAL_MAP_DEPTH = .94;
	ROUGHNESS = rough;
	SPECULAR = .25;
	RIM = .13;
	RIM_TINT = .81;
}
