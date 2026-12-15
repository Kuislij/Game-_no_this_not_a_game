shader_type spatial;
uniform sampler2D grain_map:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
varying vec3 point;
void vertex(){point=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
	vec2 st=vec2(point.z*.51,point.y*1.97+point.x*1.24);
	float shade=texture(grain_map,st).g*.63+texture(grain_map,st*vec2(1.3,4.)).g*.37;
	float nick=smoothstep(.27,.44,shade);
	ALBEDO=mix(vec3(.24,.119,.078),vec3(.61,.39,.196),shade)+vec3(.17,.18,.16)*nick;
	ROUGHNESS=.42+shade*.5;
}
