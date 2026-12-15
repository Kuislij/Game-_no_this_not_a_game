shader_type spatial;
render_mode cull_disabled,unshaded,depth_draw_never;
float print_shape(vec2 p) {
	float arch = length((p-vec2(0.,.20))*vec2(.78,1.))-.225;
	arch=min(arch,length(vec2(abs(p.x)-.185,p.y-.302))-.151);
	p.y+=.21;
	p.x=abs(p.x);
	float toes = length((p-vec2(.127,-.12))*vec2(1.34,.9))-.145;
	vec2 ot=p-vec2(.339,.055);
	ot=mat2(vec2(.916,.401),vec2(-.401,.916))*ot;
	return min(arch,min(toes,length(ot*vec2(1.28,.96))-.128));
}
void fragment(){
	vec2 p=(UV-.5)*1.32;
	float aa=max(.012,fwidth(p.y)*.65);
	float d=print_shape(p);
	float edge=smoothstep(-aa,aa,d);
	float rim=smoothstep(0.,.073+aa,d);
	float line=print_shape(p-vec2(-.014,.06));
	ALBEDO=mix(vec3(.26,.35,.42),vec3(.11,.18,.25),smoothstep(-.05,.05,line));
	ALBEDO=mix(ALBEDO,vec3(.96,.97,1.),edge);
	ALPHA=mix(.6,.26,edge)*(1.-rim);
}
