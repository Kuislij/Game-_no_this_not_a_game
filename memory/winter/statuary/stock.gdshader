shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
varying vec3 local;
void vertex(){local=VERTEX;}
void fragment(){
	vec2 p=local.xz;
	vec2 d=abs(p-vec2(0.,-.008))-vec2(.151,.085);
	float rim=max(d.x,d.y);
	float press=smoothstep(-.0008,.0001,rim)*(1.-smoothstep(.0001,.0011,rim));
	float lip=smoothstep(.0002,.001,rim)*(1.-smoothstep(.001,.002,rim));
	vec2 texel=floor(p*1640.);
	float fibre=fract(52.982*fract(dot(texel,vec2(.06711056,.00583715))));
	float outer=smoothstep(.159,.1625,abs(p.x))+smoothstep(.105,.1085,abs(p.y));
	vec3 cotton=vec3(.973,.949,.894)*(.976+.032*fibre-.044*outer-.21*press+.052*lip);
	ALBEDO=cotton;
	ROUGHNESS=.79+.08*fibre;
	SPECULAR=.26;
}
