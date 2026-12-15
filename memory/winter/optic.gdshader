shader_type spatial;
render_mode unshaded;
void fragment() {
	vec3 v=reflect(-VIEW,normalize(NORMAL));
	float iris=length(v.xy+vec2(.23,.18));
	float aperture=1.-smoothstep(.22,.235,iris);
	float blades=pow(max(0.,cos(atan(v.y+.18,v.x+.23)*9.+iris*8.)),1.4);
	vec3 body=mix(vec3(.035,.058,.094),vec3(.06,.16,.17),iris)+vec3(.07,.08,.105)*blades;
	vec3 col=mix(body,vec3(.009,.015,.029),aperture);
	float spec=pow(max(0.,dot(v,normalize(vec3(-.25,.25,1.)))),144.);
	float glow=pow(max(0.,dot(v,normalize(vec3(.031,-.21,1.)))),73.);
	col+=vec3(.075,.17,.247)*exp(-23.*abs(iris-.38));
	col+=vec3(.22,.63,.77)*spec+vec3(.33,.16,.075)*glow;
	col+=vec3(.86,.95,1.)*pow(spec,10.);
	col+=vec3(.72,.49,.3)*exp(-130.*abs(iris-.55));
	ALBEDO=col;
}
