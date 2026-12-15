shader_type spatial;
render_mode cull_disabled, diffuse_burley;

uniform sampler2D fibers : filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool flyaway = false;

void fragment() {
	// Positions in the bind pose, in millimetres. Strands move with the skin.
	vec3 p = vec3(UV.x-.5,.5-UV.y,UV2.x-.5) / .0009;
	float face = 1.0-smoothstep(-275.,-218.,p.z);
	float leg = 1.0-smoothstep(115.,193.,p.y);
	float spine = smoothstep(239.,299.,p.y);
	vec2 flank = vec2(p.z,p.y+.49*p.z+8.*sin(.024*p.z+.013*p.y));
	vec2 top = vec2(p.z,p.x+.05*p.z+1.6*sin(.041*p.z));
	vec2 shin = vec2(p.y,p.z+.22*p.y+.44*p.x);
	vec2 muzzle = vec2(length(vec2(p.x,p.y-280.)),atan(p.y-280.,p.x)*60.);
	vec3 side = texture(fibers,flank*.0052).rgb;
	vec3 back = texture(fibers,top*.0056).rgb;
	vec3 feet = texture(fibers,shin*.0071).rgb;
	vec3 cheeks = texture(fibers,muzzle*.0067).rgb;
	vec3 strands = mix(mix(mix(side,back,spine),feet,leg),cheeks,face);
	float grain = dot(strands-.5,vec3(.39,.28,.26));
	vec3 dye = COLOR.rgb;
	if (OUTPUT_IS_SRGB) {
		dye = pow(max(dye,vec3(.002)),vec3(.73));
	}
	float gloss = pow(1.0-abs(dot(normalize(NORMAL),VIEW)),3.);
	if (flyaway && !FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	ALBEDO = dye * (.86 + grain + .07*gloss);
	SPECULAR = .14;
	ROUGHNESS = .92;
	RIM = .35;
	RIM_TINT = .65;
	EMISSION = dye * .043 * gloss;
}
