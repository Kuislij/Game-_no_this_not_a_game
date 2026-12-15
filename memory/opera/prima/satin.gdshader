shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D silk : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float beat = .0;
varying flat float kind;
void vertex(){
	kind = floor(UV2.x*8.+.5);
	if (kind>6.5) {
		float rim = smoothstep(.124,.489,UV2.y);
		float lift = smoothstep(3.43,3.90,beat);
		VERTEX.y += (.038*lift + .018*sin(beat*5.73+VERTEX.x*7.+VERTEX.z*2.7))*rim;
	}
}
void fragment(){
	if (!FRONT_FACING) NORMAL=-NORMAL;
	vec3 color=pow(max(COLOR.rgb,vec3(.00004)),vec3(.45));
	float rough=.68;
	float spec=.205;
	float shine=.091;
	NORMAL_MAP=vec3(.5,.5,1.);
	vec4 swatch=texture(silk,UV*(kind==7. ? vec2(6.7,1.49):vec2(2.84,1.62)))-.5;
	vec2 fibre=swatch.rg;
	if(kind==0.){
		color*=vec3(.836,.843,.882);
		NORMAL_MAP=vec3(.5+fibre*.034,1.);
		rough=.665+.09*swatch.b;
	} else if(kind==3.){
		color*=.83;
		NORMAL_MAP=vec3(.5+fibre*.132,1.);
		rough=.50;
	} else if(kind==4.){
		rough=.39;
		METALLIC=.41;
		color*=.94;
	} else if(kind==5.){
		rough=.35;
		spec=.33;
	} else {
		color*=(kind==6. ? .729 : .754)*(1.+.21*swatch.a);
		NORMAL_MAP=vec3(.5+fibre*.191,1.);
		rough=(kind==1. ? .51 : .755)+.313*swatch.b;
		shine=.18;
	}
	ALBEDO=OUTPUT_IS_SRGB?color:pow(color,vec3(2.2));
	RIM=shine;
	RIM_TINT=.78;
	ROUGHNESS=rough;
	SPECULAR=spec;
}
