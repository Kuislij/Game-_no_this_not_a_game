shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D grain_map : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 p;
varying vec2 fibre;

void vertex() {
	p = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	vec3 scale = vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	vec3 u = VERTEX*scale;
	fibre = scale.x > scale.y ? vec2(u.z+u.y,u.x) : vec2(u.x-u.z,u.y);
}

void fragment() {
	vec2 uv = fibre*vec2(.996,.291)+vec2(.13*p.z,.33*p.x);
	float m = textureLod(grain_map,uv,2.).r;
	float v = .37 + .31*sin(311.*fibre.x + 5.2*m + sin(114.*fibre.x+fibre.y*4.9));
	vec3 warm = mix(vec3(.175,.097,.076),vec3(.474,.227,.117),m*.7+v*.39);
	ALBEDO = warm;
	ROUGHNESS = .33+v*.25;
	SPECULAR = .29;
}
