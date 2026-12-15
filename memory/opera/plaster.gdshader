shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D limestone : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D pores : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 p;
varying vec3 n;

void vertex() {
	p = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	n = normalize(MODEL_NORMAL_MATRIX*NORMAL);
}

void fragment() {
	vec3 axis = normalize(n);
	vec3 w = pow(abs(axis),vec3(3.6));
	w /= max(dot(w,vec3(1.)),.002);
	vec2 side = p.zy*vec2(-.327,-.327);
	vec2 top = p.xz*.327;
	vec2 front = p.xy*vec2(.327,-.327);
	vec3 stone = texture(limestone,side).rgb*w.x + texture(limestone,top).rgb*w.y + texture(limestone,front).rgb*w.z;
	vec2 broad = vec2(p.x-p.z,p.y+.35*p.z)*.111;
	vec3 weather = texture(limestone,broad).rgb;
	vec3 base = stone*.89 + weather*.42 + vec3(.225,.247,.302);
	vec2 a = texture(pores,side).xy*2.-1.;
	vec2 b = texture(pores,top).xy*2.-1.;
	vec2 c = texture(pores,front).xy*2.-1.;
	vec3 detail = vec3(0.,a.y,-a.x)*w.x + vec3(b.x,0.,-b.y)*w.y + vec3(c.x,c.y,0.)*w.z;
	NORMAL = normalize((VIEW_MATRIX*vec4(normalize(axis+detail*.36),0.)).xyz);
	float dirt = smoothstep(0.39,1.45,p.y);
	float drip = 1.-smoothstep(.0,.32,abs(p.y-17.93));
	vec3 dye = pow(max(COLOR.rgb,vec3(0.001)),vec3(.49));
	ALBEDO = base*dye*(.82+.18*dirt)*(1.-.104*drip);
	ROUGHNESS = .87;
	SPECULAR = .22;
}
