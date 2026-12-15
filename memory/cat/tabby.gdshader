shader_type spatial;
render_mode cull_disabled, diffuse_burley;

uniform sampler2D fibers : filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool flyaway = false;

void fragment() {
	// Positions in the bind pose, in millimetres. Strands move with the skin.
	vec3 p = vec3(UV.x-.5,.5-UV.y,UV2.x-.5) / .0009;
	float face = 1.0-smoothstep(-318.,-264.,p.z+.27*abs(p.x));
	float leg = 1.0-smoothstep(115.,193.,p.y);
	float spine = smoothstep(239.,299.,p.y) * smoothstep(-264.,-147.,p.z);
	float shoulder = smoothstep(-281.,-183.,p.z);
	vec2 flank = vec2(p.z,p.y+mix(.14,.49,shoulder)*p.z + (1.-shoulder)*(-.35*229.)+5.*sin(.022*p.z+.013*p.y));
	flank.y += .54*sin(.156*p.z+.071*p.y)+.27*sin(.19*p.z-.084*p.y);
	vec2 top = vec2(p.z,p.x+.05*p.z+1.6*sin(.041*p.z));
	vec2 shin = vec2(p.y,p.x+.21*p.y+.49*p.z);
	vec2 muzzle = vec2(length(vec2(p.x,p.y-288.)),atan(p.y-288.,p.x)*60.);
	vec3 side = texture(fibers,flank*.0077).rgb;
	vec3 back = texture(fibers,top*.0086).rgb;
	vec3 feet = texture(fibers,shin*.0095).rgb;
	vec3 toes = texture(fibers,vec2(p.y+p.z,p.x+.05*p.y)*.012).rgb;
	feet = mix(toes,feet,smoothstep(29.,72.,p.y));
	vec3 cheeks = texture(fibers,muzzle*.0088).rgb;
	vec3 haunch = texture(fibers, vec2(p.y,p.x+.36*p.z+.003*p.x*p.x)*.0085).rgb;
	vec3 fur = mix(mix(side,back,spine),haunch,smoothstep(165.,207.,p.z)*(1.-smoothstep(205.,232.,p.z)));
	vec3 strands = mix(mix(fur,feet,leg),cheeks,face);
	float grain = dot(strands-.5,vec3(.154,.137,.107)) * mix(.37,1.,smoothstep(8.,40.,p.y));
	vec3 dye = COLOR.rgb;
	if (OUTPUT_IS_SRGB) {
		dye = pow(max(dye,vec3(.002)),vec3(.71));
	}
	float gloss = pow(1.0-abs(dot(normalize(NORMAL),VIEW)),3.);
	if (flyaway && !FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	// Analytic height gradient in view space follows the combed undercoat.
	// Keep the effect bounded at grazing angles and with very small triangles.
	vec3 du = dFdx(VERTEX);
	vec3 dv = dFdy(VERTEX);
	vec3 r = cross(dv,NORMAL);
	vec3 s = cross(NORMAL,du);
	float det = dot(du,r);
	vec3 slope = (dFdx(grain)*r + dFdy(grain)*s) * sign(det) / max(abs(det),1.e-9);
	if (!flyaway) {
		NORMAL = normalize(NORMAL - slope * (.00054/(1.+.0022*length(slope))));
	}
	ALBEDO = dye * (.76 + grain + .087*gloss);
	SPECULAR = .11;
	ROUGHNESS = .92;
	RIM = .12;
	RIM_TINT = .65;
	EMISSION = dye * (.017 + .028 * gloss);
}
