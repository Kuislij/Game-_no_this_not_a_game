shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, depth_prepass_alpha;

varying vec3 world;
varying vec3 face;

void vertex() {
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	face=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment() {
	vec3 v=normalize(CAMERA_POSITION_WORLD-world);
	vec3 n=normalize(face);
	float ripple=sin(world.y*278.+world.z*73.+world.x*68.);
	n=normalize(n+vec3(.014,.064,.021)*ripple);
	float glint=pow(1.-clamp(dot(n,v),0.,1.),1.56);
	vec3 r=reflect(-v,n);
	float sky=smoothstep(-.31,.45,r.y);
	float line=pow(max(0.,dot(r,normalize(vec3(.12,.6,.35)))),13.);
	float slit=pow(max(0.,dot(normalize(r.xz),normalize(vec2(.63,.49)))),37.);
	float warm=pow(max(0.,dot(normalize(r.xz),normalize(vec2(-.61,.94)))),5.);
	ALBEDO=mix(vec3(.33,.51,.67),vec3(.74,.87,.96),glint);
	ROUGHNESS=.124+.046*ripple;
	SPECULAR=.54;
	EMISSION=vec3(.45,.62,.81)*(.61+.23*sky)*(.69+glint)+(.82*slit+line)*vec3(.83,.94,1.)+warm*vec3(.49,.29,.12);
	ALPHA=.49+.47*glint+.16*slit;
}
