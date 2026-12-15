shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform sampler2D grain_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool brass = true;

void fragment() {
	vec3 p = vec3(UV.x-.5,.5-UV.y,UV2.x-.5)/.0009;
	vec2 q = p.xy + vec2(.37,-.31)*p.z;
	float scuff = texture(grain_map,q*.0091).g;
	float grain = dot(texture(grain_map,vec2(q.x+q.y,q.y-q.x)*.0123).rg,vec2(.38,.62));
	vec3 pigment = OUTPUT_IS_SRGB ? pow(max(COLOR.rgb,vec3(.003)),vec3(.66)) : COLOR.rgb;
	float gloss = pow(1.-abs(dot(NORMAL,VIEW)),3.);
	if (brass) {
		float scratch = smoothstep(.78,.93,scuff);
		vec3 gold = mix(pigment,vec3(.93,.68,.39),.72*scratch);
		ALBEDO = gold*(.84+.16*grain);
		METALLIC = .41;
		SPECULAR = .54;
		ROUGHNESS = .29+.21*grain;
		EMISSION = gold*(.11+gloss*.10);
	} else {
		ALBEDO = pigment*(.63+.55*grain);
		SPECULAR = .27;
		ROUGHNESS = .57+.26*grain;
	}
}
