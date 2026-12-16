shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;
float pad(vec2 p,vec2 span){
	p/=span;
	return exp(-dot(p,p));
}
void fragment(){
	vec2 q=UV-.5;
	float base=pad(q,vec2(.267,.201))*.5;
	float paws=pad(q-vec2(.028,.139),vec2(.116,.059))*.74;
	float tail=pad(q-vec2(-.136,.122),vec2(.094,.063))*.69;
	float tucked=pad(q-vec2(.148,.036),vec2(.076,.056))*.46;
	ALBEDO=vec3(.008,.028,.061);
	ALPHA=clamp(base+paws+tail+tucked,0.,.94);
}
