shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

uniform float story_time;
uniform float cheer;
varying vec3 shade;
varying float design;
varying float light;

void vertex(){
	vec3 p = VERTEX;
	float phi = INSTANCE_CUSTOM.x*6.2831853;
	float t = story_time*(1.12+INSTANCE_CUSTOM.x*1.14) + phi;
	design = INSTANCE_CUSTOM.z;
	float wave = smoothstep(4.23,7.44,cheer-INSTANCE_CUSTOM.y*5.2);
	float lift = mix(.13,.74,wave);
	// Короткий взмах древка, вторая волна доходит до края ткани позже.
	float k = p.x*5.-3.2*t;
	float u = max(UV.x,0.);
	p.z += (.193*sin(k)+.077*sin(k*1.65+p.y)+.062*cos(k*.73-p.y*2.))*u;
	p.y += (-.17+.083*sin(k*1.04)+.034*sin(k*1.49+p.y))*u;
	p.x *= .90+.103*sin(k*.55);
	float tilt = (.31+.25*lift)*sin(t);
	vec2 local = vec2(p.x,p.y-1.23);
	p.xy = mat2(vec2(cos(tilt),sin(tilt)),vec2(-sin(tilt),cos(tilt)))*local;
	p.y += 1.16+.13*sin(t*1.3)+.21*lift;
	VERTEX = p;
	light = .716+.174*sin(k+1.31)+.115*sin(k*1.71+p.y);
	shade = vec3(.973,.322,.053) * (.813+.19*INSTANCE_CUSTOM.w);
}
void fragment(){
	vec3 tone = vec3(.086,.091,.112);
	if(UV.x<0.) tone = vec3(.62,.67,.68);
	else{
		if(design<.33){
			if(abs(UV.y-.5)>.192) tone = shade;
			if(abs(abs(UV.y-.5)-.223)<.026) tone = vec3(.82,.687,.464);
		}else if(design<.666){
			if(mod(floor(UV.x*6.)+floor(UV.y*4.),2.)<.5) tone = shade;
		}else{
			if(abs(UV.x-.5)>.083 && abs(UV.x-.5)<.36) tone = shade;
		}
	}
	vec3 result = tone*light + vec3(.029,.03,.046);
	ALBEDO = OUTPUT_IS_SRGB ? result : pow(result,vec3(2.2));
}
