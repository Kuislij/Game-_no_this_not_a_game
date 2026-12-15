shader_type spatial;
render_mode unshaded, depth_draw_never;

#include "res://memory/winter/snowfield/bed.gdshaderinc"
uniform float clearance = 0.;

void vertex() {
	// Keep contact shading on the same shallow relief as the paw prints.
	vec2 p = survey((MODEL_MATRIX * vec4(VERTEX, 1.)).xz);
	vec2 cell = floor(p);
	vec2 w = fract(p);
	float a = level(read_bed(cell).r);
	float b = level(read_bed(cell + vec2(1.,0.)).r);
	float c = level(read_bed(cell + vec2(0.,1.)).r);
	float d = level(read_bed(cell + vec2(1.,1.)).r);
	VERTEX.y = mix(mix(a,b,w.x),mix(c,d,w.x),w.y);
}

void fragment() {
	vec2 d = abs(UV-.5)*vec2(.44,.332) - vec2(.1625,.1085);
	float distance_to_edge = length(max(d,vec2(0.))) + min(max(d.x,d.y),0.);
	float width = .009 + clearance*.32;
	float contact = 1.-smoothstep(-width*.65,width,distance_to_edge);
	ALBEDO = vec3(.082,.069,.094);
	ALPHA = contact * (.12 + .42*exp(-clearance*65.)) * (1.-smoothstep(.0,.155,clearance));
}
