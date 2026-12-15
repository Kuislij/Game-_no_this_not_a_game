shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

// Linear pbr masks, deliberately not source_color. Red stores a luminance detail,
// green stores inverted roughness. The green normal component points up the image.
uniform sampler2D hide_dr : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D hide_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D twill_dr : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D twill_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float angle = 0.;
varying vec3 unbent;
varying vec2 tilt;

void vertex() {
	unbent = VERTEX;
	float at_knee = smoothstep(.355,.583,VERTEX.y);
	float a = angle*at_knee;
	tilt = vec2(cos(a),sin(a));
	mat2 bend = mat2(tilt,vec2(-tilt.y,tilt.x));
	vec2 pivot = vec2(.481,-.022);
	VERTEX.yz = pivot+bend*(VERTEX.yz-pivot);
	NORMAL.yz = bend*NORMAL.yz;
}

void fragment() {
	vec3 n = FRONT_FACING ? NORMAL : -NORMAL;
	int cut = int(UV.x*8.+.5);
	vec3 dye = pow(max(COLOR.rgb,vec3(.00016)),vec3(.47));
	float spec = .261;
	float rough = .745;
	float metal = 0.;
	float rim = .071;
	vec3 p = unbent;
	vec3 u_axis=vec3(1.,.0,.571);
	vec3 v_axis=vec3(.0,-1.,.811);
	vec2 uv=vec2(dot(p,u_axis),dot(p,v_axis));
	vec2 slope = vec2(.0);
	if(cut==4) {
		uv *= vec2(3.54,3.54);
		vec2 info = texture(twill_dr,uv).rg-.5;
		slope = (texture(twill_n,uv).rg-.5)*.49;
		float fade = smoothstep(.02,.104,abs(p.x))*(1.-smoothstep(.0,.082,abs(p.y-.479)));
		float wash=.065*sin(17.*p.y+2.*p.x)+.038*sin(12.*p.z+62.*p.y);
		dye *= 1.+.684*info.x+wash+.119*fade;
		rough = .851-.257*info.y;
		spec = .154;
		rim = .119;
	} else if (cut==5 || cut==9) {
		uv*=2.83;
		vec2 info = texture(hide_dr,uv).rg-.5;
		slope = (texture(hide_n,uv).rg-.5)*.76;
		float suede = step(8.,float(cut));
		float wear = smoothstep(.083,.175,abs(p.z))*(1.-smoothstep(.04,.081,p.y));
		dye *= .982+.506*info.r+.063*wear;
		rough = .583-.367*info.g+.117*suede;
		spec=.311-.083*suede;
	} else if(cut==8) {
		rough=.766;
		dye*=.841+.15*smoothstep(.002,.012,p.y);
		rim=.019;
		spec=.211;
	} else if(cut==6) {
		metal=.576;
		spec=.37;
		rough=.401;
	} else {
		rough=.831;
		spec=.144;
	}
	vec3 fiber=u_axis*slope.x - v_axis*slope.y;
	fiber.yz=mat2(tilt,vec2(-tilt.y,tilt.x))*fiber.yz;
	fiber=mat3(VIEW_MATRIX)*MODEL_NORMAL_MATRIX*fiber;
	NORMAL=normalize(n+fiber-n*dot(n,fiber));
	dye*=.571+.429*smoothstep(-.004,.065,p.y);
	ALBEDO=OUTPUT_IS_SRGB ? dye : pow(dye,vec3(2.2));
	RIM=rim;
	RIM_TINT=.916;
	ROUGHNESS=clamp(rough,.336,.937);
	METALLIC=metal;
	SPECULAR=spec;
}
