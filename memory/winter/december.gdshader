shader_type sky;
render_mode disable_fog;
uniform sampler2D field : repeat_enable,filter_linear_mipmap;
uniform bool stadium=false;
void sky(){
	vec3 dir=normalize(EYEDIR);
	float h=clamp(dir.y,0.,1.);
	vec2 uv=dir.xz/(.37+h);
	float n=textureLod(field,uv*.22,1.).r;
	float fine=textureLod(field,uv*.75+vec2(n*.18,.1),.6).r;
	float roll=smoothstep(.24,.84,n*.64+fine*.36);
	vec3 dark=stadium?vec3(.009,.019,.058):vec3(.028,.052,.113);
	vec3 haze=stadium?vec3(.087,.139,.24):vec3(.205,.291,.428);
	float band=exp(-h*(stadium?6.:4.4));
	vec3 night=mix(dark,haze,band);
	night+=vec3(.057,.079,.12)*(roll-.24)*(.62+.38*band);
	if (!stadium) {
		float town=pow(max(0.,dot(dir,normalize(vec3(-.69,.06,-1.)))),12.);
		night+=town*band*vec3(.149,.067,.027);
	}
	COLOR=night;
}
