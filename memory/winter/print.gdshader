shader_type spatial;
render_mode cull_disabled, depth_draw_never, diffuse_burley, specular_schlick_ggx;
#include "res://memory/winter/snowfield/bed.gdshaderinc"

uniform sampler2D stamp : repeat_disable, filter_linear_mipmap_anisotropic;
varying vec3 bank;

void vertex() {
	// Conform the small grid to the four surrounding survey points.
	vec2 p = (MODEL_MATRIX * vec4(VERTEX, 1.)).xz;
	vec2 coord = survey(p);
	vec2 cell = floor(coord);
	vec2 w = fract(coord);
	float a = level(read_bed(cell).r);
	float b = level(read_bed(cell + vec2(1.,0.)).r);
	float c = level(read_bed(cell + vec2(0.,1.)).r);
	float d = level(read_bed(cell + vec2(1.,1.)).r);
	VERTEX.y = mix(mix(a, b, w.x), mix(c, d, w.x), w.y);
	bank = vec3(mix(a - b, c - d, w.y) * 20., 1., mix(a - c, b - d, w.x) * 20.);
}

void fragment() {
	// The packed stamp is a small height derivative and an occlusion
	// profile. As the sun rises it lights the opposite lip in each toe.
	vec4 pad = texture(stamp, UV);
	vec2 slope = (pad.rg - vec2(.5)) * 2.;
	vec3 rake = mat3(MODEL_MATRIX) * vec3(slope.x, 0., slope.y);
	NORMAL = mat3(VIEW_MATRIX) * normalize(bank + rake);
	float depth = clamp((pad.b - .22) * 1.29, 0., 1.);
	vec3 inside = mix(vec3(.94,.97,.99), vec3(.34,.439,.548), depth);
	ALBEDO = inside;
	AO = 1. - .53 * depth;
	AO_LIGHT_AFFECT = .48;
	SPECULAR = .21;
	ROUGHNESS = .87 - .19 * depth;
	ALPHA = pad.a * (1. - smoothstep(5., 11., length(VERTEX)));
}
