shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform float wind;
uniform float age;
uniform float gust;
varying float strength;
varying vec3 dye;
void vertex() {
	vec4 seed=INSTANCE_CUSTOM;
	vec3 eye=INV_VIEW_MATRIX[3].xyz;
	float phase=seed.z*33.+age*1.7;
	vec2 speed=vec2(1.,-.28)*(seed.w*.52+.52);
	vec2 range=vec2(15.,14.);
	vec2 point=mod(seed.xy*range+wind*speed+vec2(.2*sin(phase),.118*cos(phase))-eye.xz,range)-range*.5;
	float edge=1.-smoothstep(.31,.5,length(point/range));
	point+=eye.xz;
	float pulse=.5+.5*sin(point.y*1.67+point.x*.33-wind*.56+sin(point.x*.75)+seed.z*.83);
	float y=.017+(.064+.45*pulse)*seed.z*seed.z*(.68+.26*cos(phase));
	vec3 centre=vec3(point.x,y,point.y);
	vec3 offset=centre-eye;
	float d=length(offset);
	float mask=edge*smoothstep(.55,1.51,d)*(1.-smoothstep(5.65,8.7,d));
	vec2 dir=normalize((mat3(VIEW_MATRIX)*vec3(speed.x,.04*sin(phase),speed.y)).xy+vec2(.001));
	float l=(.021+.098*gust)*(.56+.94*seed.z);
	float r=.0038+.009*seed.w;
	vec2 quad=vec2(-dir.y,dir.x)*VERTEX.x*r+dir*VERTEX.y*l;
	strength=mask*pow(pulse,1.4)*(.23+.61*gust)*(.36+.64*seed.w);
	float warm=min(distance(point,vec2(18.91,11.44)),distance(point,vec2(25.47,4.1)));
	dye=mix(vec3(1.,.844,.63),vec3(.76,.876,1.),smoothstep(.85,3.8,warm));
	vec3 view=(VIEW_MATRIX*vec4(centre,1.)).xyz;
	POSITION=PROJECTION_MATRIX*vec4(view+vec3(quad,0.),1.);
}
void fragment(){
	vec2 p=UV*2.-1.;
	ALBEDO=dye;
	ALPHA=strength*(1.-smoothstep(.0,1.,dot(p,p)));
}
