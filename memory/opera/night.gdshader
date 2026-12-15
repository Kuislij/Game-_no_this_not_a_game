shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

float hash(vec2 p) {
	vec3 v = fract(vec3(p.xyx)*vec3(0.1031,0.1030,0.0973));
	v += dot(v,v.yzx + 33.33);
	return fract((v.x+v.y)*v.z);
}

void fragment() {
	vec2 pt = vec2(UV.x*2.0, UV.y);
	float d = distance(pt,vec2(0.66,0.54));
	vec3 sky = mix(vec3(0.014,0.015,0.084),vec3(0.23,0.53,0.81),smoothstep(0.24,1.03,UV.y));
	float cloud = (sin(18.5*UV.y+cos(4.0*UV.x))+sin(63.0*UV.y+sin(11.0*UV.x)))*0.012;
	sky += cloud;
	vec2 loc = pt*28.0;
	float spark = hash(floor(loc));
	sky += (1.-smoothstep(0.006,0.056,length(fract(loc)-0.50)))*step(0.76,spark)*spark;
	sky += vec3(0.52,0.71,0.94)*exp(-9.0*d);
	sky = mix(sky,vec3(1.0,0.973,0.867),1.-smoothstep(0.087,0.089,d));
	ALBEDO = sky;
}
