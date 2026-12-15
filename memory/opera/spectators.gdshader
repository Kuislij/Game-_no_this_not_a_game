shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform float show_time = 0.0;
uniform bool is_head = false;
uniform bool in_pit = false;

varying float side_fill;
varying float weight;

void vertex() {
	vec3 pos = MODEL_MATRIX[3].xyz;
	float phase = dot(pos.xz,vec2(8.621,13.43));
	float f = sin(phase+2.03);
	float beat = cos(1.63*show_time + phase);
	vec3 origin = VERTEX;
	if (is_head) {
		float turn = (0.18*beat+0.10*f)*smoothstep(0.27,0.87,abs(f));
		float nod = (in_pit ? -0.07+0.1*sin(show_time*4.8+phase*.064) : 0.043*beat);
		mat2 tilt = mat2(vec2(cos(nod),sin(nod)),vec2(-sin(nod),cos(nod)));
		mat2 rot = mat2(vec2(cos(turn),sin(turn)),vec2(-sin(turn),cos(turn)));
		VERTEX.y += 0.10;
		VERTEX.yz = tilt*VERTEX.yz;
		VERTEX.xz = rot*VERTEX.xz;
		VERTEX.y -= 0.10;
		NORMAL.xz = rot*NORMAL.xz;
		NORMAL.yz = tilt*NORMAL.yz;
	} else {
		VERTEX.z += 0.007*cos(phase+1.79*show_time)*smoothstep(0.54,0.89,origin.y);
		if (in_pit) {
			float grip = 1.0-smoothstep(0.09,0.28,distance(origin,vec3(-0.165,0.905,0.29)));
			VERTEX.xy += vec2(0.086,0.044)*grip*sin(show_time*8.15+pos.x*0.15);
		}
	}
	weight = is_head ? (0.8+0.2*smoothstep(-0.08,0.09,VERTEX.y)) : smoothstep(0.,0.9,VERTEX.y)*0.63+0.37;
	vec3 dir = normalize(vec3(0.,4.,-1.) - pos);
	vec3 wn = normalize((MODEL_MATRIX * vec4(NORMAL,0.)).xyz);
	side_fill = pow(max(0.,dot(dir,wn)),2.)*smoothstep(2.,11.,pos.z);
}

void fragment() {
	vec3 dye = pow(max(COLOR.rgb,vec3(0.001)),vec3(0.48));
	ALBEDO = dye * weight;
	ROUGHNESS = is_head ? 0.63 : 0.84;
	SPECULAR = is_head ? 0.27 : 0.20;
	EMISSION = vec3(0.14,0.157,0.21)*side_fill*weight + dye*(in_pit ? 0.16 : 0.079);
}
