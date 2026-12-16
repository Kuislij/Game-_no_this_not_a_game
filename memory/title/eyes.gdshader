shader_type spatial;
// Close portrait of the fitted tabby. UV2 is the local eye plane in mm.
uniform sampler2D pattern: source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D satin: filter_linear_mipmap_anisotropic, repeat_disable;
uniform mat3 head_axes = mat3(1.);
uniform vec2 gaze;
uniform vec2 blink;
uniform float pupil=.95;
uniform float alertness=.92;
const float slope=1.26;
const float convergence=1.39;
const float size=1.036;
float glow(vec2 p,float width){
	return exp(-dot(p,p)/(width*width));
}
void fragment(){
	vec3 coat=texture(pattern,UV).rgb;
	vec3 fur=texture(satin,UV).rgb;
	ALBEDO=coat;
	NORMAL_MAP=vec3(fur.rg,1.);
	NORMAL_MAP_DEPTH=.40;
	ROUGHNESS=fur.b;
	SPECULAR=.12;
	vec2 face=vec2(128.*UV2.x-64.,96.*UV2.y-47.);
	float side=sign(face.x);
	vec2 mm=vec2(abs(face.x)-22.3,face.y+.7)/size;
	float d=length(mm*vec2(.093,.109));
	float aa=clamp(.65*fwidth(mm.x),.16,1.3);
	if(d<1.38){
		float x=clamp(mm.x/10.25,-1.,1.);
		float close=side>0.?blink.x:blink.y;
		float arc=pow(max(.00001,1.-x*x),.57);
		float y=mm.y-slope*x+.74*x*x;
		float top=(mix(4.5,8.35,alertness)*(1.-close)-1.45*close-.63*x*(1.-close))*arc;
		float low=-mix(7.5,1.45,close)*arc;
		float edge=min(min(top-y,y-low),10.25-abs(mm.x));
		float opening=smoothstep(-aa,aa,edge)*(1.-smoothstep(.955,1.,close));
		// Dark narrow waterline, then the cream fur of the lower lid.
		float line=exp(-pow(abs(edge+.25)/1.16,2.));
		vec3 lid=mix(vec3(.81,.567,.335),coat,smoothstep(.57,1.18,d));
		float hair=.89+.09*sin(mm.x*2.7+mm.y*1.8)+.055*cos(mm.x*3.97-mm.y*.82);
		vec3 closed_lid=mix(vec3(.81,.573,.343),vec3(.56,.288,.137),smoothstep(-2.,4.,mm.y));
		lid=mix(lid,closed_lid*hair,close*(1.-smoothstep(.87,1.28,d)));
		lid=mix(lid,vec3(.205,.105,.059),line*.92);
		ALBEDO=mix(coat,lid,1.-smoothstep(.91,1.23+.14*close,d));
		NORMAL_MAP_DEPTH*=smoothstep(.92,1.22+.14*close,d);
		vec3 eye_view=transpose(head_axes)*(mat3(INV_VIEW_MATRIX)*VIEW);
		vec2 p=mm+vec2(eye_view.x*side,eye_view.y)*1.25-vec2(gaze.x*side-convergence,gaze.y);
		float r=length(p);
		float a=atan(p.y,p.x+.0001);
		float fibre=.063*sin(51.*a+sin(2.4*r))+.035*sin(86.*a-.5*r)+.051*cos(29.*a-1.6*r);
		vec3 iris=mix(vec3(.90,.782,.315),vec3(.601,.753,.44),smoothstep(3.2,7.3,r));
		iris*=.99+fibre;
		iris=mix(iris,vec3(.148,.134,.061),smoothstep(7.17,8.7,r));
		iris=mix(iris,vec3(.225,.151,.078),smoothstep(8.82,10.4,r));
		float u=length(vec2(p.x*1.18,p.y));
		iris=mix(vec3(.027,.043,.039),iris,smoothstep(5.43*pupil-aa,5.43*pupil+aa,u));
		iris*=1.-.56*exp(-max(0.,top-y)*.34);
		vec3 n=vec3(side*(mm.x+1.6),mm.y-1.,-1.);
		n.z=-sqrt(max(8.,212.-dot(n.xy,n.xy)));
		vec3 normal=normalize(mat3(VIEW_MATRIX)*head_axes*n);
		NORMAL=normalize(mix(NORMAL,normal,opening));
		ALBEDO=mix(ALBEDO,iris*.88,opening);
		ROUGHNESS=mix(max(ROUGHNESS,.67),.36,opening);
		SPECULAR=mix(.14,.08,opening);
		// Paired window reflections above a soft blue sky reflection.
		vec2 light=vec2(p.x*side,p.y)+eye_view.xy*2.;
		vec3 wet=vec3(.69,.85,.98)*smoothstep(.21,.98,reflect(-VIEW,normal).y)*.21;
		wet+=vec3(.93,.983,1.)*glow((light-vec2(2.02,2.81))*vec2(.92,.8),1.16);
		wet+=vec3(.97,.824,.61)*glow(light-vec2(.12,3.35),.47);
		wet+=vec3(.68,.85,.97)*glow(light-vec2(-3.29,-2.46),.56)*.49;
		EMISSION=opening*(wet+iris*.24);
	}
}
