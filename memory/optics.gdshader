shader_type canvas_item;
render_mode unshaded;
uniform sampler2D frame : hint_screen_texture, filter_linear_mipmap;
uniform float vignette = .14;
uniform float softness = 0.;
uniform vec2 focus = vec2(.5);
uniform float snow = 1.;
uniform float flash = 0.;
uniform float blink = 0.;
uniform float curtain = 0.;
uniform float clock = 0.;
uniform float warmth = 0.;
uniform float find = 0.;
float grain(vec2 co) {
	return fract(52.982*fract(dot(co,vec2(.06711056,.00583715))));
}
void fragment() {
	vec2 q = SCREEN_UV;
	vec2 p = (q-focus)*vec2(1.777,1.);
	float lm = clamp((length(p)-.13)*2.1,0.,1.);
	float iris = lm*lm*softness;
	vec3 col = textureLod(frame,q,iris).rgb;
	// Diffused highlights at the edge of the glass, with an unblurred centre.
	vec3 mist = textureLod(frame,q,3.5+iris*.3).rgb;
	col += max(vec3(0.),mist-.64)*.093;
	float y = dot(col,vec3(.24,.68,.08));
	col = mix(vec3(y),col,1.025);
	col += vec3(-.031,.0,.033)*snow*4.*y*(1.-y);
	col = (col-.46)*(1.+.059*snow)+.46;
	col += vec3(.09,.043,.012)*warmth*(1.-smoothstep(.06,.86,length(p)));
	vec2 v = (q-.5)*vec2(1.3,1.15);
	col *= 1.-dot(v,v)*(vignette+find*.29);
	col += .012*(grain(FRAGCOORD.xy+fract(clock*1.5))-.5);
	if(curtain>0.) {
		float x=q.x+sin(q.y*4.+clock*3.)*.06;
		float pleat=.5+.3*cos(x*27.+clock*4.)+.18*sin(x*67.);
		col=mix(col,vec3(.86,.83,.76)+pleat*.18,smoothstep(.0,.3,curtain*1.47-x+.12*pleat-.1));
	}
	float cover=smoothstep(.0,.3,blink*1.44+abs(q.y-.5)*1.57+.27*v.x*v.x-1.);
	col *= 1.-cover;
	float wave=clamp(flash*1.55-length(p)*.52,0.,1.);
	col=mix(col,vec3(1.,.99,.966),smoothstep(.0,1.,wave));
	COLOR=vec4(col,1.);
}
