shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

// The snow is on the outside of each gore. Light passing through a
// snow-loaded panel is reduced when seen from the level of a cat.
uniform sampler2D shell : filter_linear_mipmap,repeat_enable;
uniform sampler2D rime : filter_linear_mipmap,repeat_enable;
varying vec2 layout;

void vertex() {
	layout = VERTEX.xz;
}

void fragment() {
	vec4 fibre = texture(shell, layout * 3.78);
	vec4 powder = texture(rime, layout * 2.71);
	float pile = 1.-smoothstep(.075,.81,UV.y+.129*(powder.r-.5)+.058*sin(12.*UV.x));
	float border = smoothstep(.929,.936,UV.y)-smoothstep(.961,.967,UV.y);
	float piping = smoothstep(.897,.901,UV.y)-smoothstep(.906,.91,UV.y);
	float pin = smoothstep(.47,.489,abs(UV.x-.5));
	vec3 dye = COLOR.rgb * (.976+.33*(fibre.b-.5)-.129*pin+.091*(powder.a-.5));
	dye = mix(dye,vec3(.84,.642,.421),.48*border+.71*piping);
	if (FRONT_FACING) {
		dye = mix(dye,vec3(.824,.859,.928),pile*(.64+.26*powder.g));
		ROUGHNESS = .458+.157*(fibre.a-.5)+.241*pile;
	} else {
		NORMAL = -NORMAL;
		dye = mix(dye,vec3(.381,.437,.472),.16)*(1.-.387*pile);
		ROUGHNESS = .746;
	}
	ALBEDO = OUTPUT_IS_SRGB?dye:pow(dye,vec3(2.2));
	RIM = .087;
	RIM_TINT = .91;
	SPECULAR = .292;
}
