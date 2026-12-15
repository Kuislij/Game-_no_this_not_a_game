shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform sampler2D ink : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec2 panel;
uniform float mark;
varying float crease;
void vertex(){
	float slack=sin(UV.y*3.141592);
	float side=2.*UV.x-1.;
	float drift=.075*sin(8.*UV.y-1.6*mark+.33*side)+.042*sin(16.*UV.y+mark+2.*side);
	float fold=.025*sin(27.*UV.x+2.2*sin(4.*UV.y+.65*mark));
	crease=fold*slack;
	VERTEX.z+=slack*(drift+.08+.053*side*side+fold);
}
void fragment(){
	vec2 uv=panel+UV*vec2(.332,.498);
	vec3 dye=texture(ink,uv,-.37).rgb;
	vec2 line=sin(UV*vec2(1802.,2841.));
	float resolution=1.-smoothstep(.0008,.0023,fwidth(UV.x));
	ALBEDO=dye*(.82+2.2*crease+resolution*.056*line.x*line.y);
	float pool=exp(-4.3*UV.y)*(.63+.37*pow(sin(UV.x*3.14159),2.));
	EMISSION=dye*(.28+pool*.34)*vec3(1.,.884,.734);
	ROUGHNESS=.79;
	SPECULAR=.16;
}
