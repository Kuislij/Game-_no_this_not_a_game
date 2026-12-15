shader_type sky;
render_mode disable_fog;

uniform sampler2D cloud : repeat_enable, filter_linear_mipmap;
uniform vec3 sun_axis;
uniform vec3 horizon;
uniform float dawn = 0.;

void sky() {
	vec3 d = normalize(EYEDIR);
	float h = max(0., d.y);
	// A shallow cloud deck. Projecting on a horizontal plane compresses the
	// wisps naturally at the skyline. Scud and high cloud shear independently.
	vec2 p = d.xz / (h + .19);
	vec2 uv = vec2(p.x - .27*p.y, .27*p.x + p.y) * vec2(.102, .139);
	uv += vec2(.71 - .023*dawn, .29);
	float roll = textureLod(cloud, uv, .45).r;
	float wisp = textureLod(cloud, p*vec2(.284, .429) + vec2(.11*roll, .017*dawn), .12).r;
	float veil = textureLod(cloud, uv*5.7 + .047*wisp, .47).r;
	float body = .64*roll + .24*wisp + .12*veil;
	float shade = textureLod(cloud, uv + .033*sun_axis.xz, 1.27).r;
	float cover = smoothstep(.27, .7, body - .077*dawn);
	float edge = clamp(.43 + 1.86*(roll - shade) + .27*(wisp - .5), 0., 1.);
	vec3 zenith = mix(vec3(.486,.61,.754), vec3(.545,.682,.831), dawn);
	vec3 high = mix(horizon, zenith, 1. - exp(-2.8*h));
	vec3 low = mix(vec3(.684,.747,.807), vec3(.823,.768,.761), dawn);
	vec3 billow = mix(low, vec3(.965,.979,.99), edge);
	vec3 sky_color = mix(high, billow, .93*cover);

	// Both scattering lobes follow the light that casts the branch shadows.
	float r2 = max(0., 1. - dot(d, sun_axis));
	float air = exp(-7.*r2);
	float ice = exp(-71.*r2) * (1. - .47*cover);
	vec3 gold = mix(vec3(1.,.945,.84), vec3(1.,.766,.525), dawn);
	sky_color = mix(sky_color, gold, air*(.41 + .36*dawn) + ice*.44);
	sky_color = mix(sky_color, horizon, exp(-7.3*h));
	float disc = 1. - smoothstep(.00009, .00018, r2);
	float glow = exp(-1210.*r2)*(.46 - .26*cover);
	vec3 core = mix(vec3(1.,.993,.959), vec3(1.,.932,.786), dawn);
	sky_color = mix(sky_color, core, min(1., glow + disc));

	// The separate alley panorama supplies the high-frequency iron reflections.
	// Keep only a low-energy sky bounce in the shared specular probe.
	if (AT_CUBEMAP_PASS) {
		sky_color *= mix(.22, .43, smoothstep(-.19, .45, d.y));
	}
	COLOR = sky_color;
}
