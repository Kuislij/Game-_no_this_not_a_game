shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

uniform float story_time;
varying vec3 paper;

void vertex() {
	// Поворот каждой ленты вокруг собственной оси, боковой снос и падение.
	float phase = INSTANCE_CUSTOM.y * 6.2831853;
	float age = max(0., story_time - 4.25 - INSTANCE_CUSTOM.w * 1.21);
	float rotation = phase + age * (2.8 + INSTANCE_CUSTOM.x * 2.8);
	vec2 v = mat2(vec2(cos(rotation),sin(rotation)),vec2(-sin(rotation),cos(rotation))) * VERTEX.xy;
	VERTEX.xy = v;
	VERTEX.x *= cos(phase + age*4.2);
	VERTEX.y += (1.3 + .8 * INSTANCE_CUSTOM.z) * (.8-age) + .21 * cos(rotation);
	VERTEX.x += .49 * sin(rotation*.7) + .12*age;
	VERTEX.z += .51 * sin(rotation*.43);
	float reflection = .58+.42*abs(sin(rotation*.81));
	vec3 tint = COLOR.rgb * reflection;
	paper = OUTPUT_IS_SRGB ? tint : pow(tint, vec3(2.2));
}
void fragment() {
	ALBEDO = paper;
}
