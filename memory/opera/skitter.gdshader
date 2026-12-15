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
	vec2 speed=vec2(1.,-.325)*(seed.w*.54+.605);
	vec2 range=vec2(15.,14.);
	vec2 point=mod(seed.xy*range+wind*speed+vec2(.2*sin(phase),.118*cos(phase))-eye.xz,range)-range*.5;
	float edge=1.-smoothstep(.31,.5,length(point/range));
	point+=eye.xz;
	float pulse=.5+.5*sin(point.y*1.67+point.x*.33-wind*.56+sin(point.x*.75)+seed.z*.83);
	float lee=max(smoothstep(22.,24.4,point.x),smoothstep(.9,4.7,point.y));
	float y=.016+(.092+.38*pulse)*seed.z*seed.z*(.75+.25*cos(phase))*(.44+.56*gust);
	vec3 centre=vec3(point.x,y,point.y);
	vec3 offset=centre-eye;
	float d=length(offset);
	float mask=edge*smoothstep(1.01,2.34,d)*(1.-smoothstep(5.65,8.7,d));
	vec2 dir=normalize((mat3(VIEW_MATRIX)*vec3(speed.x,.04*sin(phase),speed.y)).xy+vec2(.001));
	float l=(.013+.086*gust)*(.56+.94*seed.z);
	float r=.0031+.0091*seed.w;
	vec2 quad=vec2(-dir.y,dir.x)*VERTEX.x*r+dir*VERTEX.y*l;
	strength=mask*(.21+.79*lee)*pow(pulse,1.12)*(.14+.8*gust)*(.39+.58*seed.w);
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
