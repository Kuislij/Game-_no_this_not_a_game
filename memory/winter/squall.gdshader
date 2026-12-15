shader_type spatial;
// Three world-locked volumes. Wrap far behind the lens, not in camera space.
// Advect by the integral of each gust and stretch along projected velocity.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform float story_time;
uniform float travel;
uniform float strength;
uniform float breeze;
uniform float volume;
uniform bool street;
varying vec3 shade;
varying float opacity;
varying float veil;
varying float roll;
void vertex(){
	vec4 random=INSTANCE_CUSTOM;
	float near_layer=1.-step(8.,volume);
	float far_layer=step(22.,volume);
	vec3 span=vec3(volume,volume*.75,volume);
	vec3 eye=INV_VIEW_MATRIX[3].xyz;
	float phase=random.w*39.+random.y*14.;
	float flutter=story_time*(.93+random.z*2.)+phase;
	float speed=.67+random.x*.57;
	float drop=.58+random.y*.65;
	vec3 offset=vec3(travel*speed+.19*cos(flutter),-story_time*drop+.081*sin(flutter),-.33*travel+.24*sin(.86*flutter));
	vec3 relative=mod(random.xyz*span+offset-eye,span)-span*.5;
	vec3 centre=eye+relative;
	float depth=length(relative);
	float fraction=length(relative/span);
	float mask=1.-smoothstep(.38,.51,fraction);
	mask*=smoothstep(.012,.19,centre.y);
	mask*=smoothstep(.31,1.,depth);
	if(far_layer>0.) mask*=smoothstep(3.,7.,depth);
	vec2 wind=(mat3(VIEW_MATRIX)*vec3(breeze*speed-.32*sin(flutter),-drop+.17*cos(flutter),-.33*breeze+.27*cos(.86*flutter))).xy;
	if(street){
		// In the lee of the building snow drifts down instead of streaking.
		float wave=sin(centre.z*1.51+centre.x*.41-story_time*1.61);
		float eddy=.41*sin(centre.x*1.23+centre.y*1.71+wave-story_time*2.4);
		centre.y+=eddy*.41+.14*wave;
		centre.x+=.26*wave;
		wind+=(mat3(VIEW_MATRIX)*vec3(.46*wave,eddy*1.36,-.35*wave)).xy;
		mask*=smoothstep(.0,.13,centre.y);
		if(centre.x<22. && centre.x>-22. && centre.z<.1)mask=0.;
	}
	vec2 axis=normalize(wind+vec2(.0001));
	vec2 perp=vec2(-axis.y,axis.x);
	float radius=(.009+.025*random.z*random.z)*(1.+2.7*far_layer+.16*near_layer);
	float blur=(1.-smoothstep(.39,2.4,depth))*(.012+random.w*.048);
	if(street)radius*=mix(.61,.96,random.w);
	float len=radius+(street?.013:.019)*length(wind)+blur;
	vec2 coord=perp*VERTEX.x*(radius+blur)+axis*VERTEX.y*len;
	vec3 view=(VIEW_MATRIX*vec4(centre,1.)).xyz;
	veil=blur*12.;
	opacity=mask*strength*(.69+.31*random.w)*mix(.36,1.,smoothstep(0.,2.8,depth));
	opacity*=mix(.45,1.,smoothstep(.5,1.3,depth))*(1.-far_layer*.23);
	float sun=.5+.5*cos(dot(centre,vec3(.69,.17,.48))+.18*travel);
	shade=mix(vec3(.90,.945,1.),vec3(1.,.992,.961),sun);
	if(street){
		vec3 p=centre;
		float dist=min(distance(p,vec3(18.91,3.8,11.44)),distance(p,vec3(25.47,3.8,4.1)));
		dist=min(dist,min(distance(p,vec3(21.22,2.4,4.73)),distance(p,vec3(22.8,4.9,-6.8))));
		float hot=1.-smoothstep(.6,4.8,dist);
		shade=mix(vec3(.58,.747,.94),vec3(1.,.839,.561),hot);
		opacity*=mix(.72,1.32,max(hot,random.w))*(1.-.41*far_layer);
	}
	roll=flutter;
	POSITION=PROJECTION_MATRIX*vec4(view+vec3(coord,0.),1.);
}
void fragment(){
	vec2 v=UV*2.-1.;
	float d=length(v);
	float edge=.07*cos(atan(v.y,v.x+.00001)*6.+roll)*(1.-veil);
	float alpha=opacity*(1.-smoothstep(.17-.28*veil,1.,d+edge));
	ALBEDO=shade;
	ALPHA=min(.97,alpha);
}
