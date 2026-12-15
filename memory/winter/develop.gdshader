shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D capture : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform float time_open = 1.;
uniform vec2 flex = vec2(0.);
varying vec3 local;

void vertex() {
	local = VERTEX;
	vec2 size = vec2(.1625,.1085);
	vec2 p = local.xz / size;
	// Bow and twist the stock and the emulsion together. The edges retain
	// a slight set when the centre has flattened against the snow.
	float rim = max(0., abs(p.x) - .70);
	VERTEX.y += flex.x*p.y*p.y + flex.y*p.x*p.y;
	VERTEX.y += rim*rim*(.014+.008*p.y*p.y);
	vec2 slope = vec2(flex.y*p.y, 2.*flex.x*p.y + flex.y*p.x);
	slope += vec2(sign(p.x)*rim*(.028+.016*p.y*p.y), .016*rim*rim*p.y);
	NORMAL.xz -= NORMAL.y*slope/size;
	NORMAL = normalize(NORMAL);
}

float grain(vec2 p) {
	return fract(52.982*fract(dot(floor(p),vec2(.06711056,.00583715))));
}

void fragment() {
	vec2 p = local.xz - vec2(0.,-.008);
	vec2 uv = p/vec2(.301,.169) + .5;
	vec2 d = abs(p) - vec2(.1505,.0845);
	float rim = max(d.x,d.y);
	float press = smoothstep(-.0008,.0001,rim)*(1.-smoothstep(.0001,.0011,rim));
	float lip = smoothstep(.0002,.001,rim)*(1.-smoothstep(.001,.002,rim));
	float fibre = grain(p*1720.)-.5;
	float outer = smoothstep(.159,.1625,abs(local.x))+smoothstep(.105,.1085,abs(local.z));
	vec3 cotton = vec3(.973,.949,.894)*(.976+.032*fibre-.044*outer-.21*press+.052*lip);
	float film = (1.-smoothstep(-.0005,.0001,rim))*step(.0,local.y);
	vec3 ink = texture(capture,uv).rgb;
	float luma = dot(ink,vec3(.25,.55,.20));
	vec3 silver = vec3(1.,.945,.84)*luma;
	// Develop dark areas first, then bring in colour. The irregular edge
	// belongs to the paper rather than the screen or the moving camera.
	float u = time_open - dot(uv-.5,vec2(.116,.17)) + .046*fibre;
	u += .021*sin(uv.x*11.+uv.y*4.)+.014*sin(uv.x*5.-uv.y*13.);
	float density = smoothstep(.04,.64,u+.1*(.5-luma));
	ink = mix(silver,ink,smoothstep(.22,.80,u));
	float coat = film*density;
	ALBEDO = mix(cotton,ink*.32,coat);
	EMISSION = (ink*.74+.012*fibre)*coat;
	ROUGHNESS = mix(.78+.055*fibre, .46+.04*fibre, film);
	SPECULAR = mix(.25,.34,film);
}
