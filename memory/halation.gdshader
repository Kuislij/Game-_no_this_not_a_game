shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, fog_disabled, shadows_disabled;
uniform bool bank=false;
uniform float clock;
uniform float energy;
varying float strength;
varying float phase;
void vertex(){
	vec4 seed=INSTANCE_CUSTOM;
	vec3 centre=(VIEW_MATRIX*MODEL_MATRIX[3]).xyz;
	float d=length(centre);
	// Clamp image-space size to protect the close-up on the scoreboard.
	float size=d/PROJECTION_MATRIX[1][1];
	float width=clamp(size*.125,1.4,16.)*(.54+.71*seed.y);
	float t=fract(seed.x+clock/(4.8+seed.z*7.))*(4.8+seed.z*7.);
	strength=(1.-smoothstep(.051,.36,t))*exp(-5.*t)*energy;
	phase=seed.w*6.28;
	if(bank){
		width=clamp(size*.36,4.,62.);
		strength=(.63+.39*seed.y)*smoothstep(.43,.92,-centre.z/d);
	}
	vec2 p=VERTEX.xy*width;
	if(bank)p.x*=1.71;
	POSITION=PROJECTION_MATRIX*vec4(centre+vec3(p,0.),1.);
}
void fragment(){
	vec2 v=UV*2.-1.;
	if(bank)v.x*=1.71;
	float d=length(v);
	float halo=pow(max(0.,1.-d),3.);
	float a=atan(v.y,v.x+.00001)+phase*.047;
	float ray=pow(max(abs(cos(a*3.)),.001),64.)*halo;
	float core=exp(-d*d*(bank?411.:143.));
	float anamorphic=exp(-abs(v.y)*(bank?33.:72.)-abs(v.x)*(bank?1.42:3.1))*(1.-smoothstep(.68,bank?1.67:1.,d));
	ALBEDO=mix(vec3(.39,.61,1.),vec3(.95,.974,1.),core+.44*halo);
	ALPHA=(bank?1.09:1.75)*strength*(core*2.35+.55*halo+1.23*ray+(bank?1.19:.68)*anamorphic);
}
