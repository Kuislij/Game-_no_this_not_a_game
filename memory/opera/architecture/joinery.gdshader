shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D wood : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rough : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grain : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform bool facade_lamps = true;
varying vec3 p;
varying vec3 n;
void vertex() {
	p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment() {
	vec3 norm=normalize(n);
	bool top=abs(norm.y)>.68;
	float u=abs(p.x)>21.44 ? -p.z : p.x;
	float v=abs(p.x)>21.44 ? p.x : p.z;
	vec2 uv=top ? vec2(u*.55,v*.42) : vec2(p.y*.509,(u+.237)*.71);
	vec3 pine=texture(wood,uv).rgb;
	vec3 coat=texture(rough,uv).rgb;
	vec2 detail=texture(grain,uv).rg*2.-1.;
	vec3 grain_axis=abs(norm.x)>.69 ? vec3(0.,detail.x,detail.y) : vec3(detail.y,detail.x,.0);
	if(top) grain_axis=vec3(detail.x,0.,detail.y);
	NORMAL=mat3(VIEW_MATRIX)*normalize(norm+.64*grain_axis);
	vec3 color=mix(pine,vec3(dot(pine,vec3(.31,.53,.16))),.11)*vec3(.946,.768,.704);
	ALBEDO=color*(.66+.36*coat.g)*(.531+.469*COLOR.r);
	ROUGHNESS=clamp(.369+(coat.r-.5)*.49,.25,.69);
	SPECULAR=.414;
	AO=.42+.58*COLOR.r;
	if(facade_lamps){
		float edge=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
		float door=1.-smoothstep(3.,7.,abs(p.x));
		EMISSION=vec3(.069,.09,.135)*edge+ALBEDO*vec3(.41,.234,.145)*(.42+.67*door);
	}
}
