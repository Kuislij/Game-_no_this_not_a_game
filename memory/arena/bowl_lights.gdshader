shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

uniform float cheer = -1.;
varying vec3 tint;

// The canopy has its own material. Steps, rails and castings only need the
// moving bounce on the stands. Trigonometric identities avoid atan per vertex.
void vertex(){
	vec2 n = normalize(vec2(VERTEX.x,VERTEX.z+87.5));
	float sine = n.x*(3.-4.*n.x*n.x);
	float c = n.y*(4.*n.y*n.y-3.);
	float sky = .5+.5*c*(5.+c*c*(16.*c*c-20.));
	float wave = smoothstep(5.8,11.8,cheer+1.23*sine);
	vec3 result = COLOR.rgb;
	if(VERTEX.y>-13.99){
		result *= .796+.171*sky;
		result += vec3(.024,.034,.057);
		result += vec3(.081,.042,.016)*wave*sky;
	}
	tint = OUTPUT_IS_SRGB ? result : pow(result,vec3(2.2));
}
void fragment(){
	ALBEDO = tint;
}
