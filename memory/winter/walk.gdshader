shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Reuse the cleaned scans. The park has no salt, puddles or exposed paving.
uniform sampler2D powder : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D powder_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D trodden : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D trodden_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec2 p;
void vertex(){
	p = (MODEL_MATRIX*vec4(VERTEX,1.)).xz;
}
void fragment(){
	vec2 co = p*.715;
	vec2 path = p*.486;
	vec3 soft = texture(powder,co).rgb;
	vec3 packed_snow = texture(trodden,path).rgb;
	vec3 banks = texture(powder,vec2(p.y-p.x,p.x+p.y)*.129).rgb;
	vec2 crystals = texture(powder_n,co).rg-vec2(.579,.581);
	vec2 tracks = texture(trodden_n,path).rg-vec2(.590,.597);
	float edge = abs(p.x-.33*sin(p.y*.35))+.4*(soft.b-.53)+.89*(banks.r-.54);
	float pressure = (1.-smoothstep(.41,2.,edge))*(.71+.28*packed_snow.b);
	float grain = .77 + .27*soft.r + .15*(soft.b-.5) + .17*(banks.r-.5);
	float ridge = .71 + .26*packed_snow.r + .19*(packed_snow.b-.52);
	ALBEDO = mix(grain*vec3(.967,.988,1.),ridge*vec3(.925,.958,.99),pressure);
	SPECULAR = .27;
	ROUGHNESS = clamp(.72+.21*soft.g-pressure*(.25-.27*packed_snow.g),.55,.91);
	vec2 slope = crystals*1.05 + tracks*pressure*.84;
	NORMAL = mat3(VIEW_MATRIX)*normalize(vec3(slope.x,1.,-slope.y));
}
