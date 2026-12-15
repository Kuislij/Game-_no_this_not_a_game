shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

// A painted drop behind the cut-out birches. Positions are in cloth heights.
float hash(vec2 p) {
	vec3 v = fract(vec3(p.xyx)*vec3(0.1031,0.1030,0.0973));
	v += dot(v,v.yzx + 33.33);
	return fract((v.x+v.y)*v.z);
}

float wash(vec2 pt) {
	vec2 cell = floor(pt);
	vec2 f = fract(pt);
	f = f*f*(3.0-2.0*f);
	return mix(mix(hash(cell),hash(cell+vec2(1.,0.)),f.x),
	           mix(hash(cell+vec2(0.,1.)),hash(cell+vec2(1.)),f.x), f.y);
}

float paint(vec2 p) {
	return wash(p)*0.58+wash(p*2.7)*0.28+wash(p*6.1)*0.14;
}

float forest(vec2 xy, float scale, float offset) {
	float x = xy.x*scale+offset;
	float n = floor(x);
	float grain = hash(vec2(n,offset));
	float slope = wash(vec2(0.07*x,offset));
	float y = xy.y-0.98;
	float t = 1.+y/(0.093+(0.10+0.12*grain+0.075*slope)*(0.33+abs(xy.x-1.0)*1.84));
	float a = abs(fract(x)-0.50+(grain-0.5)*0.24);
	float boughs = sin(98.*t-23.*a+grain*5.)*0.094;
	float width = (0.44+boughs+0.18*hash(vec2(n,floor(t*85.))))*max(t,0.);
	return (1.0-smoothstep(width,width+0.042,a))*smoothstep(0.,0.09,t);
}

void fragment() {
	vec2 pt = vec2(1.+(UV.x-.5)*2.8888889, UV.y);
	float d = distance(pt,vec2(0.69,0.54));
	vec3 sky = mix(vec3(0.019,0.031,0.083),vec3(0.19,0.39,0.61),smoothstep(0.27,0.97,UV.y));
	float cloud = paint(pt*vec2(5.,29.)+paint(pt*4.3));
	sky += (cloud-0.52)*0.13;
	vec2 loc = pt*36.0;
	float spark = hash(floor(loc));
	sky += (1.-smoothstep(0.004,0.057,length(fract(loc)-0.50)))*step(0.87,spark)*spark;
	sky += vec3(0.42,0.54,0.67)*exp(-6.1*d);
	float moon = 1.-smoothstep(0.079,0.081,d);
	vec3 silver = vec3(1.,0.98,0.88)*(1.07-0.26*paint(pt*49.));
	sky = mix(sky,silver,moon);
	sky = mix(sky,vec3(0.72,0.80,0.89),smoothstep(0.46,0.92,cloud)*0.22);
	float mountains = 0.79 - 0.092*paint(vec2(pt.x*8.6,1.)) + 0.066*sin(5.*pt.x-3.);
	sky = mix(sky,vec3(0.27,0.39,0.56),smoothstep(mountains,mountains+0.02,pt.y)*0.66);
	sky = mix(sky,vec3(0.12,0.23,0.39),forest(pt,23.1,18.3)*0.72);
	sky = mix(sky,vec3(0.073,0.14,0.25),forest(pt,12.,3.1)*0.89);
	sky = mix(sky,vec3(0.63,0.75,0.86),smoothstep(0.74,0.974,pt.y)*cloud);
	sky = mix(sky,vec3(0.029,0.073,0.161),forest(pt,8.3,1.2));
	float drifts = .967-.085*paint(vec2(pt.x*4.77,4.));
	sky = mix(sky,vec3(0.287,0.39,0.528)+cloud*.13,smoothstep(drifts,drifts+0.006,pt.y));
	sky *= 0.92+0.08*hash(floor(pt*614.));
	sky = mix(sky,vec3(0.16,0.129,0.195),smoothstep(0.927,1.,pt.y));
	ALBEDO = sky;
}
