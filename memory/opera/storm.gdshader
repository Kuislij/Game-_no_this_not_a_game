shader_type spatial;
// Depth-limited shafts and eddies in the street. Evaluate the ray in metres so
// the veil stops at a boot, coat or passing face instead of washing it out.
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, fog_disabled, shadows_disabled;
uniform sampler2D depth_map : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D field : repeat_enable, filter_linear_mipmap;
uniform float wind;
uniform float gust;
uniform float reveal;
void vertex(){ POSITION=vec4(VERTEX.xy,1.,1.); }
float glow(vec3 to_light, vec3 ray, float wall, float radius) {
	float t=dot(to_light,ray);
	float s=clamp(t,0.,wall);
	vec3 error=(to_light-ray*s)/radius;
	float ds=dot(error,error);
	return smoothstep(-1.,1.,t)*(1.-smoothstep(wall,wall+radius,t))*exp(-ds*2.7)/(1.+ds*6.);
}
void fragment(){
	float depth=textureLod(depth_map,SCREEN_UV,0.).x;
	vec4 look=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,depth*2.-1.,1.);
	vec3 cam=INV_VIEW_MATRIX[3].xyz;
	vec3 end=mat3(INV_VIEW_MATRIX)*(look.xyz/look.w);
	float d=length(end);
	vec3 ray=end/d;
	float lamp=glow(vec3(18.91,3.8,11.44)-cam,ray,d,3.85)
		+glow(vec3(25.47,3.8,4.1)-cam,ray,d,3.65)
		+glow(vec3(26.63,3.8,-7.33)-cam,ray,d,3.73)
		+glow(vec3(21.22,2.4,4.726)-cam,ray,d,2.04)*.55
		+glow(vec3(22.11,4.9,-6.76)-cam,ray,d,1.97)*.64;
	for(int i=0;i<4;i++){
		float lx=(i<2?-1.:1.)*((i%2)==0?9.04:16.86);
		lamp+=glow(vec3(lx,4.68,4.37)-cam,ray,d,3.65);
	}
	// Three slices through one drifting turbulent field. More snow is
	// entrained beside the facade and just above the paving.
	float vapour=0.;
	for(int i=0;i<3;i++){
		float range=2.1+float(i)*(3.1+float(i)*.67);
		vec3 p=cam+ray*range;
		vec2 noise_uv=vec2(p.x*.142+p.z*.056-wind*.091,p.y*.298+p.z*.17);
		float eddy=textureLod(field,noise_uv*.45,1.).r;
		float swirl=textureLod(field,noise_uv+vec2(.041*wind,.11*eddy),.7).r;
		float layer=smoothstep(.33,.85,.66*eddy+.44*swirl);
		float height=1.-smoothstep(.0,.71+eddy*1.34,p.y);
		vapour+=smoothstep(.0,1.,d-range*.72)*layer*(.038+.091*height);
	}
	float veil=clamp(vapour*(.42+2.03*gust)*mix(1.,.51,reveal),0.,.51);
	vec3 ice=mix(vec3(.34,.48,.64),vec3(.69,.77,.84),max(.0,ray.y));
	vec3 amber=vec3(1.,.595,.243);
	float light=min(.55,lamp*(.58+gust*.49+vapour));
	ALPHA=veil+light*(1.-veil);
	ALBEDO=(ice*veil*(1.-light)+amber*light)/max(ALPHA,.001);
}
