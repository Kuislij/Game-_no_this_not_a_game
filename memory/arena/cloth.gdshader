shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

// Группа материала передаётся при экспорте из Blender через UV.x.
varying vec3 local;
uniform float story_time;
void vertex(){
	int group = int(UV.x*8.+.5);
	float phase = dot(MODEL_MATRIX[3].xz, vec2(3.43,8.925));
	if (group==1 && COLOR.r>.265 && VERTEX.z<-.064) {
		// Развести пряди каре у глаз.
		float front=1.-smoothstep(-.123,-.071,VERTEX.z);
		float lift=front*(1.-smoothstep(.019,.083,abs(VERTEX.x)));
		VERTEX.y+=.078*lift*(1.-smoothstep(.18,.24,VERTEX.y));
		VERTEX.x*=1.+.18*lift;
		VERTEX.z+=.021*lift;
	}
	if(group==1 && VERTEX.y<.03){
		float lag=smoothstep(.03,.25,.06-VERTEX.y);
		VERTEX.x+=.028*lag*sin(3.72*story_time+phase);
		VERTEX.z+=.014*lag*cos(4.29*story_time+phase);
	}
	if (group==0 || group==7) {
		vec2 center = vec2(abs(VERTEX.x)-.03, VERTEX.y-.155);
		float radius=length(center/vec2(.023,.018));
		float blink=smoothstep(.996,1.,sin(story_time*1.86+phase));
		float eye=(1.-smoothstep(.69,1.09,radius))*(1.-smoothstep(-.076,-.049,VERTEX.z));
		if(group==7) VERTEX.z+=.019*blink;
		if(group==0) VERTEX.y+=eye*blink*(.154-VERTEX.y)*.919;
	}
	local = VERTEX;
}

float noise(vec2 p){
	vec3 v = fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
	v += dot(v,v.yzx+33.33);
	return fract((v.x+v.y)*v.z);
}
float fibre(vec2 p, float frequency){
	vec2 yarn = p*frequency;
	vec2 d = fwidth(yarn);
	float visible = smoothstep(.0,.944,1.-max(d.x,d.y));
	float wave = cos(6.28318*yarn.y)*cos(3.14159*yarn.x);
	return .96 + visible*(.08*wave+.143*(noise(floor(yarn))-.5));
}
float rib(vec2 p){
	vec2 stitches = p*vec2(176.,193.);
	vec2 d = fwidth(stitches);
	float visible = smoothstep(.0,.986,1.-max(d.x,d.y));
	float loop = 6.28318*(stitches.y+.73*abs(fract(stitches.x)-.5));
	return .97 + visible*(.144*cos(loop)+.084*cos(6.28318*stitches.x));
}
void fragment(){
	if(!FRONT_FACING) NORMAL=-NORMAL;
	vec3 p = local;
	vec3 tint = pow(max(COLOR.rgb,vec3(.00016)),vec3(.47));
	vec2 grain = vec2(p.x+.512*p.z,p.y+.136*p.z);
	float rough = .82;
	float rim = .09;
	float glint = .24;
	int cut = int(UV.x*8.+.5);
	if(cut==0){
		rough=.742;
		glint=.154;
		rim=.19;
		tint*=.922+.081*smoothstep(.02,.135,p.y);
	}else if(cut==1){
		float strand=924.*(p.x+.321*p.y+.71*p.z)+.724*sin(77.*p.y)+2.5*sin(119.*p.z);
		float strand2 = .071*cos(strand*1.76)+.23*(noise(floor(grain*vec2(531.,73.)))-.5);
		tint *= .912+.086*sin(strand)+strand2;
		glint=.337;
		rim=.25;
		rough=.661;
	}else if(cut==2){
		tint*=rib(grain);
		rough=.956;
	}else if(cut==3){
		float fold = .025*sin(p.y*89.+12.*p.x)+.024*cos(26.*p.y+21.*p.z+33.*p.x);
		tint *= fibre(grain,231.)*(.98+fold);
		rough=.687;
	}else if(cut==4){
		float crease = sin(99.*p.y+13.*p.x+sin(54.*p.x+p.z*31.));
		float folds = (1.-smoothstep(.0,.125,abs(p.y-.406))) + .7*(1.-smoothstep(.0,.087,abs(p.y-.194)));
		tint *= fibre(grain,296.)*(.92+.113*folds*crease);
	}else if(cut==5){
		tint *= fibre(grain,175.)*smoothstep(-.037,.044,p.y);
		rough=.627;
	}else{
		rough=.311;
		glint=.51;
	}
	ALBEDO = OUTPUT_IS_SRGB ? tint : pow(tint,vec3(2.2));
	RIM = rim;
	RIM_TINT = .88;
	ROUGHNESS = rough;
	SPECULAR = glint;
}
