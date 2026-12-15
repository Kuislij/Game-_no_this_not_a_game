shader_type spatial;
uniform sampler2D dimples:hint_normal,repeat_enable,filter_linear_mipmap_anisotropic;
void fragment(){
	vec3 grain=texture(dimples,UV*vec2(2.5,1.8)).rgb;
	float edge=smoothstep(.441,.493, max(abs(UV.x-.5),abs(UV.y-.5)));
	ALBEDO=vec3(.077,.082,.08)*(.31+grain.b)+edge*vec3(.124,.092,.057);
	NORMAL_MAP=grain;
	NORMAL_MAP_DEPTH=1.2;
	ROUGHNESS=.42+grain.g*.26;
}
