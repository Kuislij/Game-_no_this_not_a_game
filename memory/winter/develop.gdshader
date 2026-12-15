shader_type spatial;
render_mode unshaded;
uniform sampler2D capture:source_color,filter_linear_mipmap_anisotropic;
uniform float time_open=1.;
void fragment() {
	vec2 p=UV-.5;
	float paper=fract(52.982*fract(dot(FRAGCOORD.xy,vec2(.06711056,.00583715))));
	float border=smoothstep(.43,.5,max(abs(p.x),abs(p.y)));
	vec3 white=vec3(.923,.905,.83)-border*.07;
	vec3 ink=texture(capture,UV).rgb;
	vec3 monochrome=vec3(1.,.93,.84)*dot(ink,vec3(.25,.55,.20));
	float u = time_open - (p.y*.21+p.x*.095) + (paper-.5)*.045;
	ink=mix(monochrome,ink,smoothstep(.19,.85,u));
	vec3 result=mix(white,ink,smoothstep(.08,.84,u))+.017*(paper-.5);
	result+=.08*vec3(.92,.96,1.)*exp(-abs(p.x+.32*p.y+.99-time_open*1.9)*14.);
	ALBEDO=result;
}
