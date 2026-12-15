shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
varying vec3 local;
varying float variation;
void vertex(){
	local = VERTEX;
	variation = fract(MODEL_MATRIX[3].x*6.79 + MODEL_MATRIX[3].y*.42);
}
float noise(vec2 p){
	vec3 v = fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
	v += dot(v,v.yzx+33.33);
	return fract((v.x+v.y)*v.z);
}
void fragment(){
	if(!FRONT_FACING) NORMAL=-NORMAL;
	vec3 tint = pow(max(COLOR.rgb,vec3(.00016)),vec3(.47));
	vec3 p = local;
	vec2 pos = vec2(p.x+.378*p.z,p.z+p.y);
	float grain = noise(floor(pos*367.));
	float wear = noise(floor(pos*vec2(12.,102.)));
	float material = round(UV.x*8.);
	float base = (.817+.126*variation)*(.919+.072*grain+.047*wear);
	tint *= base;
	if (material<.5){
		float abrasion = smoothstep(.995,1.,noise(floor(pos*vec2(22.,572.))));
		tint+=vec3(.112,.09,.078)*abrasion;
	}
	ALBEDO = OUTPUT_IS_SRGB ? tint : pow(tint,vec3(2.2));
	METALLIC = material==1. ? .565 : .0;
	SPECULAR = material>1.5 ? .226 : .474;
	ROUGHNESS = material==1. ? .369 : .437+.198*grain;
}
