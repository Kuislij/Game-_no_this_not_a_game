uniform float story_time;

// Select one leg. A few short taps at the toe are followed by a quiet interval.
// Both boot and shadow read the same phase before posing the trousers.
float heel(vec3 base, vec3 point) {
	float seed = base.x*13.483;
	float active_leg = step(.0,point.x*sin(seed+2.271))*step(.42,base.y);
	float t = story_time*(4.17+1.317*fract(seed)) + seed;
	float phrase = smoothstep(-.19,.67,sin(.342*t));
	float raise = max(.0,.197+.803*cos(1.796*t));
	return active_leg*raise*raise*phrase;
}
