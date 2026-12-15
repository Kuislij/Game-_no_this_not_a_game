shader_type spatial;
render_mode cull_disabled,unshaded,shadows_disabled;
void fragment(){
	vec2 q=abs(fract(UV+.5)-.5);
	vec2 pixel=max(fwidth(UV),vec2(.0001));
	vec2 yarn=(1.-smoothstep(vec2(.034)-.53*pixel,vec2(.034)+.53*pixel,q))*min(vec2(1.),.105/pixel);
	yarn=mix(yarn,vec2(.068),smoothstep(vec2(.67),vec2(1.46),pixel));
	float knot=(1.-smoothstep(.047,.101+length(pixel)*.21,length(q)))*(1.-smoothstep(.3,1.,length(pixel)));
	ALBEDO=vec3(.806,.859,.893)*(.827+.162*abs(NORMAL.y)+.062*knot);
	ALPHA=clamp(yarn.x+yarn.y-yarn.x*yarn.y+.36*knot,.0,.957);
}
