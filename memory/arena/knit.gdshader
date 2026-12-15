shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D pattern : source_color, filter_linear_mipmap, repeat_disable;
uniform float story_time;
uniform float variation;

void vertex(){
	// Обе точки хвата закреплены. Задержка свободных концов растёт к бахроме.
	float d = abs(UV.x-.5)*1.62;
	float t = story_time*3.48 + variation*2.7 + MODEL_MATRIX[3].x*1.41;
	float weight = smoothstep(.434,.84,d);
	float inner = 1.-smoothstep(.0,.434,d);
	VERTEX.z += weight*(.083*sin(t*1.17-d*7.3)+.034*sin(t*2. + VERTEX.y*8.6)) + inner*.012*sin(t*1.9+d*21.);
	VERTEX.x += weight*(.052*sin(t-d*7.3)+.016*cos(t*1.5+VERTEX.y*9.));
	VERTEX.y += inner*.018*cos(t*1.07) + weight*.014*sin(t*1.1 + VERTEX.y*12.);
}
void fragment(){
	vec2 p = UV*vec2(318.,35.);
	float edge = min(1.,.51/max(.01,length(fwidth(p))));
	float loop = 6.28318*(p.y+.72*abs(fract(p.x)-.5));
	float stitch = .81 + edge*(.163*cos(loop)+.086*cos(6.28318*p.x));
	float fibres = .96+.04*cos(3.14159*(p.x*1.5+p.y*1.6));
	// The opposite knitted face has its own correctly oriented lettering.
	vec2 face_uv = vec2(FRONT_FACING ? UV.x : 1.-UV.x,UV.y);
	vec3 shade = texture(pattern,face_uv).rgb*stitch*fibres;
	if(UV.x<.0005 || UV.x>.9995) shade *= .50+.47*step(.48,fract(UV.y*8.));
	if(!FRONT_FACING) NORMAL = -NORMAL;
	ALBEDO = shade;
	ROUGHNESS = .91;
	RIM = .15;
	RIM_TINT = .81;
}
