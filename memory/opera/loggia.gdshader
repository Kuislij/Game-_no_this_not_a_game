shader_type spatial;
render_mode unshaded, cull_disabled;
uniform float lamps;
varying vec3 pos;
void vertex() { pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz; }
void fragment() {
	vec3 world=pos;
	vec2 pane=world.xy;
	vec3 ray=mat3(INV_VIEW_MATRIX)*VIEW;
	vec2 inside=pane-.96*ray.xy/max(.32,ray.z);
	float rib=.5+.5*sin(inside.x*34.+sin(inside.x*16.+.84*sin(inside.y)));
	float ceiling=fract(inside.y*.304);
	float u=fract(inside.x*.207);
	float shade=smoothstep(.15,.83,ceiling);
	float drape=smoothstep(.19,.42,abs(u-.5));
	vec2 l=vec2(u-.49,(ceiling-.71)*.81);
	float lum=exp(-length(l)*19.);
	vec3 lit=mix(vec3(.33,.171,.089),vec3(.856,.592,.32),shade)+vec3(1.,.795,.49)*lum;
	lit*=1.-drape*(.18+.34*rib);
	vec2 r=(world.xy+ray.xy*7.)*.2;
	float tree=pow(abs(cos(r.x*5.+sin(r.y*5.))),21.);
	vec3 reflection=vec3(.054,.103,.188)*(.65+.37*clamp(ray.y*3.+1.,0.,1.))*(1.-tree*.29);
	ALBEDO=lamps>0. ? mix(lit*vec3(1.34,1.12,.91),reflection,clamp(.17+.29*(1.-lamps)+.58*(1.-ray.z),.14,.91)) : reflection;
}
