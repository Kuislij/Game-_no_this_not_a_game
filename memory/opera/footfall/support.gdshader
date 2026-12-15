shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

varying float height;
varying float fade;

void vertex() {
	height = INSTANCE_CUSTOM.x*.36;
	float d = distance(CAMERA_POSITION_WORLD,MODEL_MATRIX[3].xyz);
	fade = INSTANCE_CUSTOM.y*(1.-smoothstep(13.,23.,d))*(1.-smoothstep(.13,.33,height));
	if (d>23.) VERTEX=vec3(0.);
}

float pad(vec2 p, vec2 dimensions, float spread) {
	vec2 q = p/dimensions;
	float radius = length(q);
	return 1.-smoothstep(.66-spread,1.25+spread,radius);
}

void fragment() {
	vec2 p = (UV-.5)*vec2(.60,.78);
	// Blend separate forefoot and heel penumbras over a softer occlusion
	// footprint. The dark core loses contrast rapidly after toe-off.
	float wide = height*1.77;
	float toe = pad(p+vec2(.0,.061),vec2(.068,.102)+wide*.28,.14+wide);
	float heel = pad(p-vec2(.0,.088),vec2(.056,.067)+wide*.25,.11+wide);
	float line = pad(p,vec2(.052,.15)+wide*.23,.21+wide);
	float narrow = max(max(toe,heel),.91*line);
	vec2 base = (p+vec2(.027,.017))/(vec2(.126,.190)+height*.65);
	float penumbra = exp(-1.3*dot(base,base));
	float density = .66*narrow*exp(-height*34.)+.42*penumbra*exp(-height*7.);
	vec3 dye = vec3(.052,.077,.117);
	ALBEDO = OUTPUT_IS_SRGB ? dye : pow(dye,vec3(2.2));
	ALPHA = min(.85,density)*fade;
}
