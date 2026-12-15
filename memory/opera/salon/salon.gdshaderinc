// Blender exports the cast colours in linear light. Compatibility computes
// lighting in sRGB. Keep the low values of the velvet and bronze intact.
vec3 enamel(vec3 paint) {
	return max(vec3(0.),1.055*pow(max(paint,vec3(.001)),vec3(.4166667))-.055);
}
vec3 sway(vec3 v, float seconds) {
	float weight = 1.-smoothstep(1.,4.02,v.y);
	float air = sin(seconds*1.65 + 1.4*sign(v.x) + 1.73*v.y + .94*v.x);
	return weight * weight * vec3(.047*air,.005*air,.026*air);
}
