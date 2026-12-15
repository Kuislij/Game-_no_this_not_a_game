// Geometry from e87326c. Only loaded by --review.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Разная частота нитей для джинсовой ткани, нейлона и шерсти.
uniform int cut;
uniform float style;
varying vec3 local;
varying vec3 normal_world;
void vertex(){
	local = VERTEX;
	normal_world = NORMAL;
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
	vec3 p = local;
	vec3 tint = COLOR.rgb;
	vec2 uv = vec2(p.x*normal_world.z-p.z*normal_world.x, p.y);
	float rough = .82;
	float rim = .09;
	float glint = .24;
	if (cut==0){
		vec2 grain = vec2(p.x+.72*p.z,p.y);
		float crease = sin(99.*p.y+13.*p.x+sin(54.*p.x+p.z*31.));
		float folds = (1.-smoothstep(.0,.125,abs(p.y-.406))) + .7*(1.-smoothstep(.0,.087,abs(p.y-.194)));
		if(p.y>.136){
			tint *= fibre(grain,296.)*(.92+.113*folds*crease);
			tint *= .88+.14*sin(p.y*4.2);
		}else{
			tint *= fibre(grain,162.)*smoothstep(-.037,.044,p.y);
			rough = .57;
		}
	}else if(cut==1){
		float fold = .025*sin(p.y*89.+12.*p.x+3.1*style)+.024*cos(26.*p.y+21.*p.z+33.*p.x);
		float seam_y = p.y+.011*sin(9.*p.x)+.008*sin(12.*p.z+style);
		float seam = abs(fract(10.*seam_y)-.5);
		bool knitted = (p.y>1.396 && p.z<.099) || p.z<-.184;
		if(knitted){
			tint *= rib(vec2(p.x+.58*p.z,p.y));
			rough = .97;
		}else{
			tint *= fibre(vec2(p.x+.64*p.z,p.y),227.);
			tint *= (.914+fold+.05*sin(43.*p.y+9.*p.x));
			tint *= 1.-.13*smoothstep(.43,.495,seam);
			tint *= (1.-.21*smoothstep(1.235,1.421,p.y));
			rough = .659;
		}
	}else if(cut==2){
		bool wool = p.y>.19 && (style<.5 || style>1.5 && style<3.5 || style>4.5);
		if(wool) {
			vec2 cap = vec2(atan(p.x,p.z+.011)*.099,p.y);
			tint *= rib(cap)*(.94+.068*sin(726.*cap.x));
			rough = .99;
		}else if(p.z>.035 || p.y>.212){
			tint *= .89+.068*sin(547.*(p.x+.179*p.y+.535*p.z));
			rough = .68;
			glint = .19;
		}else{
			rough = .91;
			glint = .089;
			tint *= .814+.143*smoothstep(.046,.221,p.y);
		}
	}else if(cut==3){
		float angle = atan(p.x,p.z);
		vec2 tube = vec2(angle*.08,p.y*.31);
		tint *= fibre(tube,219.);
		float quilt = sin(24.*p.y+1.6*sin(angle*1.6+style));
		tint *= .917+.068*quilt+.025*sin(105.*tube.y+3.*angle);
		rough = .71;
	}else{
		tint *= rib(vec2(p.x+.36*p.z,p.y));
		rough = .93;
	}
	ALBEDO = OUTPUT_IS_SRGB ? tint : pow(tint,vec3(2.2));
	RIM = rim;
	RIM_TINT = .88;
	ROUGHNESS = rough;
	SPECULAR = glint;
}
