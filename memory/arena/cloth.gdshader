shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

// Группа материала передаётся при экспорте из Blender через UV.x.
varying vec3 local;
uniform float story_time;
uniform float seated = .0;
uniform float style = -1.;
uniform sampler2D canvas_dr : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D canvas_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
void vertex(){
	int group = int(UV.x*8.+.5);
	// The front hem slides onto the thigh as the pelvis turns.
	if (seated>.0) {
		float low = max(.0,1.082-VERTEX.y);
		float lap = smoothstep(-.022,.101,-VERTEX.z);
		VERTEX.z -= seated*max(.0,.954-VERTEX.y)*(.147+.477*lap);
		VERTEX.y += seated*low*(.347+.441*lap);
		VERTEX.x *= 1.+seated*low*.041;
	}
	float phase = dot(MODEL_MATRIX[3].xz, vec2(3.43,8.925));
	if (group==2 && VERTEX.y>.9 && style>=0.) {
		// Lower knitted ends drape over the chest, clear of the pocket zips.
		float tails = 1.-smoothstep(1.356,1.417,VERTEX.y);
		float forward = max(.0,.178+.018*smoothstep(1.09,1.237,VERTEX.y)+VERTEX.z);
		float tip = tails*(1.-smoothstep(1.032,1.314,VERTEX.y));
		float motion = sin(3.21*story_time+phase+VERTEX.y*8.+sign(VERTEX.x));
		VERTEX.z -= tails*(.005+forward*.911)+tip*(.012+.011*motion);
		VERTEX.x += .011*tip*motion;
		VERTEX.y += .003*tip*cos(phase+2.68*story_time);
		VERTEX.y -= .009*(1.-tails);
	}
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
		if (group==0) {
			VERTEX.y+=eye*blink*(.154-VERTEX.y)*.919;
			// A short call lifts the cheeks and drops the jaw. Keep the top lip fixed.
			float call = smoothstep(.335,.926,sin(2.31*story_time+phase));
			float jaw = (1.-smoothstep(.078,.106,VERTEX.y))*smoothstep(.001,.043,VERTEX.y);
			float face = (1.-smoothstep(-.086,-.041,VERTEX.z))*(1.-smoothstep(.025,.069,abs(VERTEX.x)));
			VERTEX.y-=.008*jaw*face*call;
			VERTEX.x*=1.+.037*call*face*jaw;
		}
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
		float cheeks = length(vec2(abs(p.x)-.049,p.y-.124));
		float flush = (1.-smoothstep(.005,.033,cheeks))*(1.-smoothstep(-.091,-.064,p.z));
		tint*=mix(vec3(1.),vec3(1.088,.939,.921),flush);
		float lips=length(vec2(p.x* .274,p.y-.092));
		tint*=mix(vec3(1.),vec3(1.016,.873,.862),(1.-smoothstep(.005,.011,lips))*step(p.z,-.113));
	}else if(cut==1){
		float strand=924.*(p.x+.321*p.y+.71*p.z)+.724*sin(77.*p.y)+2.5*sin(119.*p.z);
		float strand2 = .071*cos(strand*1.76)+.23*(noise(floor(grain*vec2(531.,73.)))-.5);
		tint *= .912+.086*sin(strand)+strand2;
		glint=.337;
		rim=.25;
		rough=.661;
	}else if(cut==2){
		tint*=rib(grain);
		if(style>=0. && p.y>.9) {
			float threads=1.-smoothstep(.0,.0026,abs(fract((p.y+.069*p.x)*14.)-.5)*.0714);
			float density=1.-smoothstep(.002,.007,fwidth(p.y));
			if(style<1.5 || style>3.5 && style<4.5) {
				tint=mix(tint,vec3(.86,.738,.592),threads*density*.747);
			}
			tint*=.944+.061*cos(88.*p.x+69.*p.z+12.*p.y);
		}
		if(style>=0. && p.y<.24) {
			if(style<.5) tint*=vec3(1.48,.93,.821);
			else if(style<1.5) tint*=vec3(.692,.744,.864);
			else if(style<2.5) tint*=vec3(1.614,1.43,1.269);
			else if(style<3.5) tint*=vec3(.526,.596,.765);
			else if(style<4.5) tint*=vec3(.893,.766,.675);
			else tint*=vec3(.576,.602,.693);
			rim=.146;
		}
		rough=.956;
	}else if(cut==3){
		float fold = .025*sin(p.y*89.+12.*p.x)+.024*cos(26.*p.y+21.*p.z+33.*p.x);
		tint *= fibre(grain,231.)*(.98+fold);
		rough=.743;
		if(style>=0.) {
			vec2 uv=grain*3.77;
			vec2 scan=texture(canvas_dr,uv).rg-.5;
			vec2 nap=texture(canvas_n,uv).rg-.5;
			vec3 fibre=mat3(VIEW_MATRIX)*MODEL_NORMAL_MATRIX*vec3(nap.x,nap.y,nap.x*.512+nap.y*.136);
			NORMAL=normalize(NORMAL+.194*(fibre-dot(NORMAL,fibre)*NORMAL));
			tint *= 1.+.342*scan.r;
			rough -= .142*scan.g;
			// Quilting follows the front seam and tapers below the shoulder.
			float crown = smoothstep(.76,1.08,p.y)*(1.-smoothstep(1.33,1.448,p.y));
			float perimeter = smoothstep(.091,.142,length(p.xz));
			float seam = sin(6.28318*(p.y+.031*abs(p.x*4.)+.008*cos(p.x*24.))*9.1);
			float stitch = pow(max(.0,seam),12.);
			float puff = .048-.197*stitch;
			if(style<.5 || style>2.5 && style<4.5){
				tint *= 1.+puff*crown*perimeter;
				rough -= .049*crown*perimeter;
			}
			if(style>3.5 && style<4.5) tint *= vec3(.748,.94,.851);
			if(style>1.5 && style<2.5) tint *= vec3(1.384,.776,.816);
			if(style>2.5 && style<3.5) tint *= vec3(.82,.871,1.148);
			// Worn panel edges and narrow amber piping across the shoulder yoke.
			float join=abs(p.y-1.339+.023*sin(p.x*9.));
			float stripe=1.-smoothstep(.004,.008,join);
			float rim_edge=smoothstep(.048,.116,p.z);
			if(style>.5 && (style<1.5 || style>4.5)) {
				tint=mix(tint,vec3(.904,.343,.066),.78*stripe*rim_edge);
			}
		}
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
		if (cut==7) {
			float white=smoothstep(.441,.659,tint.g);
			tint=mix(tint,vec3(.87,.833,.769),white*.52);
			rough=.217;
		}
	}
	ALBEDO = OUTPUT_IS_SRGB ? tint : pow(tint,vec3(2.2));
	RIM = rim;
	RIM_TINT = .88;
	ROUGHNESS = rough;
	SPECULAR = glint;
}
