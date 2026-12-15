shader_type spatial;
uniform sampler2D dimples:hint_normal,repeat_enable,filter_linear_mipmap_anisotropic;
uniform float melt=0.;
varying vec3 position;
void vertex(){position=VERTEX;}
void fragment(){
	float cut=position.y+.002*sin(position.x*370.+position.z*72.)-.156+.212*melt;
	if(melt>0. && cut>0.)discard;
	vec2 face=vec2(position.x+position.z*.33,-position.y)*23.;
	vec2 pit=texture(dimples,face).rg*2.-1.;
	float edge=smoothstep(.048,.059,abs(position.x));
	ALBEDO=vec3(.089,.093,.092)*(.88+.43*pit.y)+edge*vec3(.099,.064,.043);
	NORMAL=normalize(NORMAL+.53*vec3(pit,0.));
	ROUGHNESS=.57+pit.y*.29;
	if(melt>0.)EMISSION=vec3(1.,.45,.12)*exp(-abs(cut)*310.);
}
