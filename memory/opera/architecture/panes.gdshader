shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform float lamps;
uniform bool room_lamps=true;
uniform bool wing=false;
uniform sampler2D lime_cra : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 p;
void vertex() { p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz; }
void fragment() {
	vec3 v=mat3(INV_VIEW_MATRIX)*VIEW;
	vec2 pane=vec2(wing ? -p.z : p.x,p.y);
	vec2 ray=vec2(wing ? -v.z : v.x,v.y);
	float incidence=wing ? abs(v.x) : abs(v.z);
	vec2 q=pane-.73*ray/max(.245,incidence);
	float u=fract(.312*q.x+.71);
	float h=fract(.304*q.y-.118);
	float fold=sin(q.x*29.+1.68*sin(q.x*7.+1.847*sin(q.y*.713)));
	float curtain=smoothstep(.22,.423,abs(u-.5));
	float ceiling=smoothstep(.04,.77,h);
	vec2 l=vec2(u-.49,(h-.745)*.89);
	float lumi=exp(-length(l)*21.);
	vec3 lit=mix(vec3(.312,.163,.093),vec3(.927,.638,.341),ceiling);
	lit+=vec3(.981,.804,.492)*lumi;
	lit*=1.-curtain*(.281+.137*fold);
	float seam=smoothstep(.14,.37,abs(fract(pane.x*1.436)-.5));
	vec2 r=(pane+ray*6.7)*.198;
	float branches=pow(abs(cos(r.x*5.+sin(r.y*5.))),21.);
	vec3 blue=vec3(.072,.144,.24)*(.69+.55*clamp(v.y*3.+1.,0.,1.))*(1.-branches*.38);
	float fresnel=.14+.712*pow(1.-incidence,2.);
	float brightness=room_lamps ? lamps : 0.;
	vec3 window=mix(blue,lit*vec3(1.23,1.021,.88),brightness*(1.-fresnel));
	vec3 frost=texture(lime_cra,pane*.719).rgb;
	float haze=(.09+.085*seam)*smoothstep(.382,.828,frost.x);
	ALBEDO=mix(window,vec3(.706,.784,.872),haze);
}
