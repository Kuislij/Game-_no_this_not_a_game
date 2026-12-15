shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform float show_time = 0.0;
uniform bool is_head = false;
uniform bool in_pit = false;
uniform bool low_strings = false;

varying float side_fill;
varying float weight;

void vertex() {
	vec3 pos = MODEL_MATRIX[3].xyz;
	float phase = dot(pos.xz,vec2(8.621,13.43));
	float f = sin(phase+2.03);
	float beat = cos(1.63*show_time + phase);
	vec3 origin = VERTEX;
	if (is_head) {
		float closure = 1.-smoothstep(.0,.017,abs(fract(show_time*.231+phase)-.5));
		float lid = smoothstep(.042,.069,origin.z)*(1.-smoothstep(.005,.017,abs(origin.y)));
		VERTEX.y *= 1.-closure*lid*.86;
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
			if (pos.y>0.) {
				// The conductor stands. Move the seated asset's shoes back
				// under the trouser cuffs and plant them on the rostrum.
				if (origin.z>.21 && origin.y<.14) {
					VERTEX.x += sign(origin.x)*.061;
					VERTEX.y = origin.y*1.143-.306;
					VERTEX.z -= .291;
				}
				float beat = 1.0-smoothstep(.122,.35,distance(origin,vec3(-.278,.981,.258)));
				float curl = smoothstep(-.27,-.206,origin.x)*beat;
				VERTEX += vec3(-.031,-.029,.008)*curl;
				VERTEX.xy += vec2(-.045*sin(show_time*3.2),.062*cos(show_time*6.4))*beat;
				float signal = 1.0-smoothstep(.12,.29,distance(origin,vec3(.192,.965,.29)));
				VERTEX.xy += vec2(.051*sin(show_time*3.2),-.09*cos(show_time*3.2))*signal;
			} else {
				float grip = 1.0-smoothstep(0.09,0.28,distance(origin,vec3(-0.165,0.905,0.29)));
				// Play from the same clock and section offset as the bow in hall.gd.
				float scatter = sin(3.1*pos.x+1.72*pos.z);
				float phase_offset = low_strings ? 1.54 : (pos.x<0. && pos.z>2.11 ? -1.63 : 0.);
				float tempo = low_strings ? 4.075 : 8.15;
				float stroke = sin(show_time*tempo+.123*pos.x+.533*scatter+phase_offset);
				stroke *= .863+.213*cos(pos.x*3.4-pos.z);
				// Finger contact follows the frog's radial motion as well as the draw.
				float roll = .098*scatter+.031*stroke;
				vec3 pin = vec3(-.242*cos(roll)+.081*sin(roll),-.242*sin(roll)-.081*cos(roll),.0);
				pin.xy += vec2(.086,.044)*stroke;
				pin = vec3(.081+.9831*pin.x,.997+pin.y,.249-.183*pin.x);
				VERTEX += (pin-vec3(-.154,.898,.281))*grip;
				// Wrap the raised left palm around the neck. The thumb and wrist
				// stay beneath it while the fingertips come over the fingerboard.
				float neck = 1.-smoothstep(.068,.162,distance(origin,vec3(.149,.875,.373)));
				float curl = smoothstep(.34,.405,origin.z);
				VERTEX += neck*vec3(.027+.009*curl,.035+.036*curl,-.016*curl);
				float cello = 1.-smoothstep(.042,.122,distance(origin,vec3(.123,.859,.193)));
				if (low_strings) {
					VERTEX += cello*vec3(-.011,.019,.023+.018*stroke);
					float knees = (1.-smoothstep(.341,.487,origin.y))*smoothstep(.049,.229,origin.z);
					VERTEX.x += .093*sign(origin.x)*knees;
				}
				float low = 1.0-smoothstep(0.09,0.265,distance(origin,vec3(-0.179,0.602,0.371)));
				if (low_strings) {
					float angle = -.258+.054*scatter+.031*stroke;
					float x = -.291*cos(angle)+.109*sin(angle)+.14;
					float y = -.291*sin(angle)-.109*cos(angle)+.616;
					vec2 pin_low = vec2(x,y)+vec2(.100,-.0089)*stroke;
					float palm = low*smoothstep(.512,.542,origin.y);
					VERTEX.xy += (pin_low-vec2(-.164,.582))*palm;
				}
			}
		}
	}
	if (!in_pit) {
		// Subtle differences in lean prevent the box from reading as a line-up.
		float lean = .032*sin(phase*1.93);
		float lift = is_head ? 1. : smoothstep(.351,.967,origin.y);
		VERTEX.z += lift*lean;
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
	EMISSION = vec3(.117,.136,.181)*side_fill*weight + dye*(in_pit ? .168 : .082);
}
