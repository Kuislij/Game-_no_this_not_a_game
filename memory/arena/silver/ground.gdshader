shader_type spatial;
render_mode unshaded,shadows_disabled,fog_disabled;
float rand(vec2 p){return fract(sin(dot(mod(p,100.),vec2(32.4,64.9)))*4652.13);}
void fragment(){
	vec2 v=UV*vec2(76.,28.);
	vec2 cell=floor(v);
	float freq=rand(cell);
	float flash=pow(.5+.5*sin(freq*43.+TIME*5.),9.);
	float r=length(fract(v)-.26-.47*vec2(freq,rand(cell+12.)));
	vec3 bulbs=mix(vec3(.57,.74,.92),vec3(1.,.51,.19),freq);
	float glare=(1.-smoothstep(.061,.48,r))*(.16+.23*flash)*smoothstep(.45,1.,freq);
	float tiers=.12*exp(-abs(v.y-11.)*1.6)+.08*exp(-abs(v.y-17.)*1.5);
	ALBEDO=mix(vec3(.048,.057,.085),vec3(.24,.316,.376),.82*UV.y)+bulbs*glare+tiers*vec3(.8,.76,.71);
}
