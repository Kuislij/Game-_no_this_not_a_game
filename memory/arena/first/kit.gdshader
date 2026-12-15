shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D dye : source_color, filter_linear_mipmap_anisotropic;
uniform int layer = 0;

float mark(float position,float radius){
	float aa=max(.00062,fwidth(position)*.64);
	return 1.-smoothstep(radius-aa,radius+aa,abs(position));
}
float twill(vec2 pos){
	vec2 p=pos*vec2(152.,237.);
	float fade=1.-smoothstep(.2,1.08,max(fwidth(p.x),fwidth(p.y)));
	return 1.+fade*(.048*cos(p.y*6.28318)+.035*cos(6.28318*(p.x+p.y*.47)));
}

void fragment(){
	if(!FRONT_FACING) NORMAL=-NORMAL;
	vec3 q=vec3(UV2.x,1.-UV2.y,COLOR.r-.5);
	vec3 orange=vec3(.917,.332,.065);
	vec3 charcoal=vec3(.103,.111,.134);
	vec3 ivory=vec3(.94,.923,.853);
	vec3 rgb=vec3(.5);
	float rough=.741;
	float spec=.211;
	float wrap=.073;
	float rim=.09;
	if(layer==0){
		vec3 skin=texture(dye,UV).rgb;
		rgb=skin*vec3(.967,.897,.837);
		float stubble=smoothstep(.011,.045,abs(q.x))*(1.-smoothstep(1.58,1.646,q.y))*smoothstep(1.54,1.58,q.y);
		rgb*=1.-stubble*.193;
		rough=.598+.087*(skin.g-.5);
		spec=.227;
		wrap=.116;
		rim=.139;
	} else if(layer==1){
		rgb=texture(dye,UV).rgb*.753;
		rough=.335;
		spec=.409;
		wrap=.17;
	} else if(layer<=4){
		vec4 hair=texture(dye,UV);
		if(hair.a<.32)discard;
		float grain=.5+.5*cos(q.x*809.+177.*q.z+2.6*sin(q.y*181.));
		rgb=hair.rgb*vec3(.834,.674,.565);
		if(layer==4){
			float edge=smoothstep(1.668,1.75,q.y);
			rgb+=vec3(.052,.043,.039)*(.67+.31*grain);
			rgb*=.972+.056*grain;
			rim=.19+edge*.073;
		}
		rough=.669;
		wrap=.078;
	} else if(layer==5){
		rgb=ivory*.568;
		wrap=.108;
	} else if(layer==6){
		rgb=orange;
		float collar=length(vec2(q.x,(q.z-.028)*.714));
		float cut=1.522-.05*smoothstep(.034,.088,q.z)+.317*abs(q.x);
		float neck=smoothstep(-.004,.003,q.y-cut)*mark(collar,.093);
		float sleeve=abs(q.x)*.777-q.y*.629;
		float cuff=smoothstep(.178,.222,abs(q.x))*smoothstep(-.641,-.619,sleeve);
		float side=smoothstep(.105,.175,abs(q.x))*(1.-smoothstep(.085,.124,abs(q.z-.027)))*(1.-smoothstep(1.207,1.279,q.y));
		rgb=mix(rgb,charcoal,clamp(neck+side+cuff,0.,1.));
		rgb=mix(rgb,ivory*.84,mark(sleeve+.626,.0022)*cuff);
		float badge=length(q.xy-vec2(.082,1.371));
		if(q.z>.068){
			rgb=mix(rgb,charcoal,mark(badge,.022));
			rgb=mix(rgb,ivory,mark(badge-.016,.0018));
			rgb=mix(rgb,orange,mark(badge,.01));
			rgb=mix(rgb,charcoal,mark(q.y-1.37,.004)*mark(q.x+.08,.024));
		}
		// Double piping on the side seam and a transfer number on the back.
		float seam=mark(abs(q.z-.027)-.076,.0028)*smoothstep(.114,.162,abs(q.x));
		rgb=mix(rgb,charcoal,.87*seam*(1.-smoothstep(1.18,1.32,q.y)));
		if(q.z<.0){
			vec2 local=vec2(-q.x,q.y-1.312);
			float band=mark(local.x,.059)*max(mark(local.y-.093,.012),max(mark(local.y,.013),mark(local.y+.093,.012)));
			float z1=mark(local.x+.047,.012)*mark(local.y-.046,.043);
			float z2=mark(local.x-.047,.012)*mark(local.y+.046,.043);
			rgb=mix(rgb,charcoal,clamp(band+z1+z2,.0,1.));
		}
		float hem=mark(q.y-.981,.0042);
		rgb*=1.-.153*hem;
		rgb*=twill(q.xy+vec2(.5,.46)*q.z);
		rough=.824;
		wrap=.109;
	} else if(layer==7){
		rgb=charcoal;
		float edge=mark(q.y-.631,.006);
		float stripe=mark(q.z-.017,.018)*smoothstep(.175,.191,abs(q.x));
		rgb=mix(rgb,orange,.93*max(edge,stripe))*twill(q.xy+q.z*.38);
	} else if(layer==8){
		vec3 shoe=texture(dye,UV).rgb;
		rgb=mix(charcoal*.86,ivory*.91,shoe.g);
		rough=.568;
	} else if(layer==9){
		rgb=orange*.92;
		float bands=max(mark(q.y-.437,.013),mark(q.y-.41,.004));
		rgb=mix(rgb,charcoal,bands)*twill(q.xy+q.z*.293);
		rough=.882;
	} else if(layer==11){
		rgb=ivory*.688;
	} else {
		rgb=charcoal;
	}
	ALBEDO=OUTPUT_IS_SRGB?rgb:pow(rgb,vec3(2.2));
	RIM=rim;
	RIM_TINT=.924;
	ROUGHNESS=rough;
	SPECULAR=spec;
	EMISSION=ALBEDO*wrap;
}
