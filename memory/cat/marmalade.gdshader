shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D tabby : source_color, filter_linear_mipmap_anisotropic;
uniform int part = 0;
uniform vec3 tint : source_color = vec3(1.);
void fragment() {
	vec3 base = texture(tabby,UV).rgb * tint;
	if(part < 2){
		// Grade in display space on both rendering backends. Preserve dark
		// markings and keep the muzzle pale even in the warm key light.
		vec3 tex=OUTPUT_IS_SRGB?base:pow(base,vec3(.4545));
		float l=dot(tex,vec3(.45,.44,.11));
		float pale=smoothstep(.57,.84,tex.g);
		float mask=smoothstep(.74,.97,tex.b/max(tex.r,.01));
		vec3 gold=mix(vec3(.235,.108,.046),vec3(.835,.467,.213),smoothstep(.06,.47,l));
		gold=mix(gold,vec3(.985,.84,.623),smoothstep(.45,.84,l));
		gold+=.68*(l-.45)*vec3(.19,.13,.09);
		vec3 dye=mix(gold,tex,max(pale,mask));
		ALBEDO=OUTPUT_IS_SRGB?dye:pow(max(dye,vec3(.001)),vec3(2.2));
		EMISSION=ALBEDO*.069;
		ROUGHNESS=.88;
		SPECULAR=.16;
		RIM=.24;
		RIM_TINT=.69;
		if(part==1 && !FRONT_FACING) NORMAL=-NORMAL;
	} else {
		ALBEDO=base;
		ROUGHNESS=part==2?.18:.61;
		SPECULAR=part==2?.56:.19;
		if(part==2){
			float fres=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),4.);
			EMISSION=vec3(.11,.16,.19)*fres + vec3(.073,.086,.084)*smoothstep(.42,.85,NORMAL.y);
		}
	}
}
