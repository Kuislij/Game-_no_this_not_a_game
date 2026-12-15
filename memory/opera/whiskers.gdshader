shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled;

uniform float show_time = 0.0;

// The near focal plane moves with the cat. The hairs are out of focus at
// this exposure and lower out of shot while the lead dancer takes flight.
void vertex() {
	POSITION = vec4(VERTEX.xy,0.,1.);
}

void fragment() {
	vec2 p = SCREEN_UV;
	float side = sign(p.x - 0.5);
	p.x = 0.5 - abs(p.x-0.5);
	float fade = smoothstep(2.78,3.8,show_time);
	float nudge = sin(show_time*2.7+side)*0.012+sin(show_time*7.7-side)*0.003;
	float opacity = 0.;
	vec3 hue = vec3(1.,.79,.54);
	for (int i=0; i<6; i++) {
		float k = float(i);
		float w = sin(k*4.74+side);
		float t = (p.x+0.026*w)/(0.329-0.012*k);
		float y = 0.648 + .068*k + .015*w + side*0.015 - 0.008*k*k*0.34;
		float axis = mix(y,1.09+0.037*w,t*t) - (0.042+0.025*w)*sin(2.9*t) + nudge;
		axis += fade*(1.17-axis);
		float a = abs(axis-p.y);
		float width = mix(0.0024,0.0065,smoothstep(0.,0.9,t));
		float strand = (1.-smoothstep(0.,width,a))*0.375 + (1.-smoothstep(0.,width*2.3,a))*0.112;
		float strength = strand*smoothstep(-0.032,0.215,t)*(0.86+0.22*w);
		opacity += strength;
	}
	ALBEDO = hue;
	ALPHA = clamp(opacity,0.,.42)*(1.-fade);
}
