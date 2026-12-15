shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D powder : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D powder_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 world;
varying vec3 up;

void vertex() {
	world = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	up = MODEL_NORMAL_MATRIX*NORMAL;
}

void fragment() {
	vec3 n = normalize(up);
	vec2 uv = vec2(world.x-.34*world.y, world.z+.52*world.y);
	vec3 field = texture(powder,uv*1.14).rgb;
	vec3 clumps = texture(powder,vec2(uv.x+.28*uv.y,uv.y-.18*uv.x)*3.78).rgb;
	vec2 grain = texture(powder_n,uv*1.14).rg-vec2(.579,.581);
	vec3 slope = vec3(grain.x, -.34*grain.x-.52*grain.y, -grain.y);
	NORMAL = mat3(VIEW_MATRIX)*normalize(n + 1.29*(slope - n*dot(n,slope)));
	float cover = .962 + .225*(field.r-.51)+.14*(clumps.b-.56)+.087*(clumps.r-.51);
	float shelter = (.895+.105*UV.x)*(.875+.125*smoothstep(-.4,.74,n.y));
	ALBEDO = min(vec3(.99), vec3(.93,.961,.99)*cover*shelter);
	AO = .55+.45*UV.x;
	AO_LIGHT_AFFECT = .35;
	ROUGHNESS = .73+.193*field.g;
	SPECULAR = .236;
}
