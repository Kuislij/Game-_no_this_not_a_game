shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

// The head, arms and legs use uninterrupted topology. The parent supplies
// rotations as the action advances. The last state holds during a photograph.
uniform mat3 rotation;
uniform vec3 pivot;
uniform bool face = false;
uniform vec3 fabric : source_color = vec3(1.);
void vertex() {
	float u = face ? smoothstep(-.193,-.084,VERTEX.y) :
			1.-smoothstep(pivot.y-.061,pivot.y+.056,VERTEX.y);
	VERTEX = mix(VERTEX,rotation*(VERTEX-pivot)+pivot,u);
	NORMAL = normalize(mix(NORMAL,rotation*NORMAL,u));
}
void fragment() {
	vec3 base = pow(max(COLOR.rgb,vec3(.001)), vec3(.72));
	ALBEDO = base*fabric*(face ? .832 : .89);
	ROUGHNESS = face ? .71 : .68;
	SPECULAR = face ? .31 : .38;
	RIM = .24;
	RIM_TINT = .81;
}
