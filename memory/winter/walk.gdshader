shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://memory/winter/snowfield/bed.gdshaderinc"

// Poly Haven Snow 01/02. Packed channels are reflectance, roughness, height.
// The two scans have different flat normal values in the game's encoding.
uniform sampler2D powder : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D powder_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D trodden : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D trodden_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 world;
varying vec3 terrain;
varying vec3 cover;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	vec2 cell = round(survey(world.xz));
	vec4 data = read_bed(cell);
	float x0 = level(read_bed(cell - vec2(1.,0.)).r);
	float x1 = level(read_bed(cell + vec2(1.,0.)).r);
	float z0 = level(read_bed(cell - vec2(0.,1.)).r);
	float z1 = level(read_bed(cell + vec2(0.,1.)).r);
	terrain = normalize(vec3(x0 - x1, .10, z0 - z1));
	world.y = level(data.r);
	VERTEX.y = world.y;
	cover = data.gba;
}

void fragment() {
	vec2 p = world.xz;
	vec3 n = normalize(terrain);
	// A slight shear on the scan changes continuously between the two
	// paths. The old, partly filled boot impressions keep their true scale.
	float lee = cover.b - .5;
	vec2 snow_uv = p * .79 + vec2(.15, .12) * world.y;
	vec2 old_uv = p * .594 + vec2(.094, -.052) * lee;
	vec2 grain_uv = vec2(p.x - p.y, p.x + p.y) * 1.43;
	vec3 soft = texture(powder, snow_uv).rgb;
	vec3 grit = texture(powder, grain_uv).rgb;
	vec3 old = texture(trodden, old_uv).rgb;
	vec2 fresh = texture(powder_n, snow_uv).rg - vec2(.579,.581);
	vec2 packed_n = texture(trodden_n, old_uv).rg - vec2(.590,.597);
	vec2 fine = texture(powder_n, grain_uv).rg - vec2(.579,.581);
	float clump = .45 * (soft.r - .51) + .64 * (soft.b - .56) + .36 * (grit.r - .51);
	float dent = .57 * (old.r - .56) + .57 * (old.b - .43);
	float ridge = smoothstep(.003, .051, world.y);
	float pressure = smoothstep(.08, .95, cover.r - .63 * clump - .13 * dent);
	float compact = pressure * (.8 + .16 * old.g) * (1. - .82 * ridge);

	// Under the windrows a few short runs of rounded granite still show
	// through. The curb returns beneath the snow at each bench recess.
	float s = abs(p.x) - 2.405;
	float profile = 1. - smoothstep(.051, .083, abs(s));
	float joint = abs(fract((p.y + sign(p.x)*.18) / .86) - .5);
	float inset = 1. - smoothstep(.002, .013, joint);
	float crust = lee + clump*.71 + .24*(grit.b-.55) + world.y * 8.;
	float stone = profile * (1. - smoothstep(-.037,.072,crust));
	vec3 granite = vec3(.405,.442,.478) * (.79 + .38 * grit.r + .24 * clump - .34 * inset);
	vec3 loose = vec3(.928,.958,.991) * (.97 + .38 * clump + .075 * lee);
	vec3 tread = vec3(.808,.86,.923) * (.978 + .38 * dent + .14 * clump + .117 * lee);
	vec3 colour = mix(loose, tread, compact);
	colour = mix(colour, granite, stone);
	float shelter = cover.g;
	float crease = max(0., -dent) * compact;
	colour *= 1. - .36*shelter - .125*crease - .09*(1. - n.y);
	ALBEDO = clamp(colour, vec3(.075), vec3(.99));
	AO = max(.16, 1. - .86*shelter - .23*crease);
	AO_LIGHT_AFFECT = .41;
	float top = mix(.75 + .23*soft.g, .399 + .27*old.g, compact);
	ROUGHNESS = clamp(top + (grit.g-.5)*.136 - .072*stone + .12*dent*compact, .49, .96);
	SPECULAR = .22 + .083*compact;
	// Both detail normals are rotated back into metric XZ. The actual
	// bank normal stays intact under the crystalline surface.
	vec2 slope = mix(fresh*1.25, packed_n*.96, compact) * vec2(1., -1.);
	slope += vec2(fine.x - fine.y, -fine.x - fine.y) * (.44 - .095*compact);
	slope.x += stone * .16 * sign(p.x) * s * 12.;
	vec3 d = vec3(slope.x, 0., slope.y);
	NORMAL = mat3(VIEW_MATRIX) * normalize(n + d - n*dot(n,d));
}
