shader_type spatial;
// Three advected populations. Light, shelter, wake and fall speed are evaluated
// in world space. Only the projected velocity and focus are camera dependent.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform float story_time;
uniform float travel;
uniform float strength;
uniform float breeze;
uniform float volume;
uniform float gust;
varying vec3 shade;
varying float opacity;
varying float haze;
varying float spin;
varying float tilt;

float radius2(vec3 p) { return dot(p,p); }
float lamp(vec3 p) {
	float dst=min(radius2(p-vec3(18.91,3.8,11.44)),radius2(p-vec3(25.47,3.8,4.1)));
	dst=min(dst,radius2(p-vec3(26.63,3.8,-7.33)));
	float wall=min(radius2(p-vec3(21.22,2.4,4.726)),radius2(p-vec3(22.54,4.38,-7.7)));
	float x=abs(p.x);
	float front=radius2(vec3(min(abs(x-9.04),abs(x-16.86)),p.y-4.68,p.z-4.37));
	return max(exp(-.116*min(min(dst,front),wall*1.72)),.37*exp(-.062*dst));
}
void vertex() {
	vec4 seed=INSTANCE_CUSTOM;
	float near_layer=1.-step(8.,volume);
	float far_layer=step(22.,volume);
	vec3 span=vec3(volume,volume*.75,volume);
	vec3 eye=INV_VIEW_MATRIX[3].xyz;
	// Fall speed must be statistically independent of the spawn height.
	// Using the same ordinate compresses the whole cloud into a sheet once
	// time * fall_range approaches the height of the volume.
	vec3 motion=fract(seed.w*vec3(73.91,17.04,43.32)+seed.w*seed.w*vec3(13.02,82.4,32.13));
	float phase=motion.z*27.+seed.x*18.;
	float fall=.57+motion.y*1.05;
	float t=story_time*(.66+seed.z*1.83)+phase;
	float speed=.59+motion.x*.69;
	float flutter=sin(t);
	vec3 shift=vec3(travel*speed+.19*cos(t),-story_time*fall+.097*flutter,-.325*travel+.28*sin(.86*t));
	vec3 offset=mod(seed.xyz*span+shift-eye,span)-span*.5;
	vec3 p=eye+offset;
	float depth=length(offset);
	float mask=1.-smoothstep(.396,.49,length(offset/span));
	// Shear on the sheltered north wall. Shelter affects the path as well
	// as billboarding: flakes spread more slowly as they leave the masonry.
	float wall=max(abs(p.x)-22.06,p.z-.14);
	float lee=smoothstep(.04,2.27,wall);
	float eddy=sin(.96*p.z+.317*p.x+.13*p.y-.27*travel);
	float swirl=cos(1.47*p.y+.84*p.z-.36*travel+.61*eddy);
	float roll=.16+.29*gust;
	float amplitude=roll*mix(.19,1.,lee);
	p.y+=amplitude*(.59*eddy+.47*swirl);
	p.x+=.23*lee*eddy;
	p.z+=.11*lee*swirl;
	mask*=smoothstep(.0,.13,p.y)*smoothstep(.06,.68,wall)*(.49+.51*lee);
	if (far_layer>.5)mask*=smoothstep(4.4,8.2,depth);
	if (near_layer>.5)mask*=smoothstep(.49,1.27,depth)*(.32+.68*smoothstep(.64,.82,seed.w));
	else mask*=smoothstep(1.22,2.48,depth);
	// Do not draw a floor of flakes just beyond the first visible gust.
	float pocket=clamp(.65+.25*eddy+.24*swirl,.21,1.);
	mask*=mix(.79,1.37,pocket)*exp(-(.032+.085*gust)*max(0.,depth-4.8));
	float speed_x=mix(.18,1.,lee)*breeze*speed;
	vec3 velocity=vec3(speed_x-.33*flutter+.47*eddy*amplitude,-fall+.15*cos(t)+amplitude*(.67*swirl+.91*eddy),-.33*breeze+.28*cos(.86*t));
	vec2 projected=(mat3(VIEW_MATRIX)*velocity).xy;
	vec2 axis=normalize(projected+vec2(.0001));
	vec2 perp=vec2(-axis.y,axis.x);
	float size=.0069+.014*motion.z*motion.z+.0059*seed.w;
	size*=1.+1.89*far_layer+.46*near_layer;
	// Streaks follow a short exposure. Large, defocused flakes pass only
	// occasionally. Their energy falls as their circle of confusion grows.
	float blur=(1.-smoothstep(.59,2.67,depth))*near_layer*(.013+.037*motion.z);
	float smear=(.0033+.009*seed.w+.0045*gust)*length(projected);
	float width=size+blur;
	float len=width+smear;
	vec2 xy=perp*VERTEX.x*width+axis*VERTEX.y*len;
	float hot=lamp(p);
	float facing=.5+.5*cos(.7*t+.33*eddy);
	float dark=pow(max(0.,.86+.14*facing),2.);
	shade=mix(vec3(.71,.83,.956),vec3(1.,.839,.609),smoothstep(.09,.86,hot));
	shade*=mix(.83,1.14,max(facing,hot));
	float visibility=(.73+.4*gust)*(.41+.55*seed.w+.43*hot);
	opacity=mask*strength*dark*visibility*mix(1.,.63,far_layer);
	opacity*=mix(.53,1.,smoothstep(.68,2.29,depth));
	spin=t*.81;
	haze=clamp(blur*24.,0.,1.);
	tilt=smear/len;
	vec3 view=(VIEW_MATRIX*vec4(p,1.)).xyz;
	POSITION=PROJECTION_MATRIX*vec4(view+vec3(xy,0.),1.);
}
void fragment() {
	vec2 v=UV*2.-1.;
	float d=length(v);
	float edge=.089*cos(atan(v.y,v.x+.00001)*6.+spin)*(1.-haze)*(1.-tilt);
	float alpha=opacity*(1.-smoothstep(.184-.19*haze,1.,d+edge));
	ALBEDO=shade;
	ALPHA=min(.93,alpha);
}
