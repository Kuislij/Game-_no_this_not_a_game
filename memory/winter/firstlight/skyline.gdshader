shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, world_vertex_coords;

uniform sampler2D silhouettes : repeat_disable, filter_linear_mipmap;
varying float contrast;

void vertex() {
	// Each trunk keeps its own position in the park as the camera travels.
	vec3 pivot = MODEL_MATRIX[3].xyz;
	vec2 toward = CAMERA_POSITION_WORLD.xz - pivot.xz;
	vec2 side = normalize(vec2(toward.y, -toward.x));
	VERTEX.xz = pivot.xz + side*(VERTEX.x - pivot.x);
	float distance_fade = 1. - smoothstep(13., 42., length(toward));
	contrast = distance_fade * INSTANCE_CUSTOM.w;
	UV.x = mix(UV.x, 1. - UV.x, INSTANCE_CUSTOM.z);
	UV = (UV + INSTANCE_CUSTOM.xy) * vec2(.25, .5);
}

void fragment() {
	float density = texture(silhouettes, UV).r;
	ALBEDO = vec3(.363,.435,.514);
	ALPHA = density * contrast;
}
