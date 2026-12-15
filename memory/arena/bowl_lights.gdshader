shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

uniform float cheer = -1.;
varying vec3 tint;

void vertex(){
	vec3 p = VERTEX;
	vec3 original = COLOR.rgb;
	vec3 result = original;
	float angle = atan(p.x,p.z+87.5);
	float wave = smoothstep(5.8,11.8,cheer+1.23*sin(angle*3.));
	// Холодное кольцо у верхнего прохода, медленный тёплый отсвет на фермах.
	if(p.y>19.5){
		float bounce = smoothstep(19.73,28.,p.y);
		float circle = .79+.21*sin(angle*17.);
		float blue = (1.-smoothstep(20.3,25.9,p.y))*.68;
		vec3 upper = vec3(.092,.123,.23);
		vec3 gold = vec3(.79,.411,.153);
		vec3 light = mix(upper,gold,wave*circle);
		float source = smoothstep(.764,.94,original.r);
		result *= .717+.217*source;
		result += blue*vec3(.023,.078,.193);
		result += light*bounce*(vec3(.053)+.706*original);
		result = mix(result,original,source);
	}else if(p.y>-.11 || p.z<-4.0 && p.y>-13.99){
		float sky = .5+.5*cos(angle*15.);
		result *= .816+.145*sky;
		result += vec3(.026,.034,.056);
		result += vec3(.069,.031,.011)*wave*sky;
	}
	tint = OUTPUT_IS_SRGB ? result : pow(result,vec3(2.2));
}
void fragment(){
	ALBEDO = tint;
}
