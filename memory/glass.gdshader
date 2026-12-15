shader_type canvas_item;
render_mode unshaded;
uniform sampler2D scene : hint_screen_texture, filter_linear_mipmap;
uniform float angle = 0.1;
uniform float appear = 1.;
uniform float light = .0;
void fragment() {
	// Inverse projection of a hinged glass plate. The texture holds only the type.
	vec2 p = (UV-.5)*vec2(1.29,1.54);
	float cs = cos(angle);
	float sn = sin(angle);
	float z = 1.-p.x*sn*.49;
	vec2 q = vec2(p.x/cs, p.y)/z+.5;
	float edge = min(min(q.x,1.-q.x)*396., min(q.y,1.-q.y)*164.);
	float cover = smoothstep(-.5,.5,edge);
	vec3 sky = textureLod(scene,SCREEN_UV,3.8).rgb;
	vec3 ink = mix(vec3(.026,.066,.094),vec3(.076,.124,.152),q.x*.65+q.y*.35);
	vec3 glass = mix(ink,sky,.18);
	float weight = exp(-24.*abs(q.x-light+q.y*.25));
	glass += .036*vec3(1.,.88,.75)*weight;
	glass += mix(vec3(.085),vec3(.018),q.y)*(1.-smoothstep(.2,1.2,edge));
	vec4 type = texture(TEXTURE,clamp(q,0.,1.));
	vec3 col = mix(glass,type.rgb,type.a);
	float shadow = .28*exp(min(0.,edge-5.)*.17);
	COLOR=vec4(mix(vec3(.026,.042,.063),col,cover),appear*mix(shadow,.986,cover));
}
