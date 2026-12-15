shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
uniform sampler2D crust : source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D grains : hint_normal,repeat_enable,filter_linear_mipmap_anisotropic;
varying vec3 world;
void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
float pool(vec2 pos,vec2 aspect) {
	vec2 gap=(pos-world.xz)*aspect;
	return exp(-dot(gap,gap));
}
void fragment(){
	vec2 p=world.xz;
	vec2 uv=p*.375;
	vec3 snow=texture(crust,uv).rgb;
	vec3 detail=texture(crust,p*.078).rgb;
	vec2 n=texture(grains,uv).xy*2.-1.;
	float swirl=texture(crust,vec2(.13*p.x,.71*p.y+.11*sin(p.x*1.6))).r;
	float path=exp(-.51*pow(abs(p.x-22.72-.11*sin(1.38*p.y)),2.));
	ALBEDO=(.42+.5*snow+.17*detail)*vec3(.86,.923,.99)*(1.-.087*path)*(.85+.19*swirl);
	vec3 dir=vec3(n.x,.0,-n.y)*.49;
	NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*dir);
	ROUGHNESS=mix(.85,.51,path);
	SPECULAR=.26;
	float lamp=.38*pool(vec2(18.91,11.44),vec2(.39,.337))+.51*pool(vec2(25.47,4.1),vec2(.43,.313));
	lamp+=.31*pool(vec2(26.63,-7.33),vec2(.37,.32));
	lamp+=.18*pool(vec2(21.3,4.87),vec2(.72,.79))+.16*pool(vec2(22.7,1.66),vec2(.91,.646));
	lamp+=.26*pool(vec2(0.,5.46),vec2(.123,.36));
	// Snow glints between the compressed tracks. Fade detail with pixel footprint.
	vec3 h=normalize(VIEW+mat3(VIEW_MATRIX)*vec3(.8,.32,-.55));
	float sheen=pow(max(0.,dot(NORMAL,h)),21.)*path*.13;
	float crystal=smoothstep(.55,.94,n.x)*smoothstep(.0,.48,n.y);
	EMISSION=vec3(1.,.52,.184)*(lamp*(.47+.48*snow)+sheen)+vec3(.52,.63,.89)*crystal*.34;
}
