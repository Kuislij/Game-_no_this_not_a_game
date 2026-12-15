// Square root coding resolves submillimetre changes at the walking line,
// while leaving a quarter metre for the drifts beyond the railings.
uniform sampler2D bed : repeat_disable, filter_nearest;
vec2 survey(vec2 p) {
	return (p + vec2(7.2, 46.4)) * 20.;
}
vec4 read_bed(vec2 cell) {
	return textureLod(bed, (cell + .5) / vec2(textureSize(bed, 0)), 0.);
}
float level(float r) {
	float k = r * 255.;
	return (k*k - 900.) * .000004;
}
