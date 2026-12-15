// Velour Velvet, colormass and Rico Cilliers. Physical scan size in metres.
const vec2 SWATCH = vec2(.28423,.2735);
uniform sampler2D fibres : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D nap_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D nap_r : repeat_enable, filter_linear_mipmap_anisotropic;

vec3 pile(vec2 at, vec3 tint, float facing, out vec3 slope, out float rough) {
	vec3 fibre = texture(fibres,at).rgb;
	slope = vec3(texture(nap_n,at).rg,1.);
	float wear = texture(nap_r,at).r-.725;
	rough = clamp(.76+.91*wear,.56,.95);
	// The upright fibres scatter light back towards the viewer at a grazing angle.
	// Keep the broad nap fluctuations in the albedo even beyond the normal mip.
	float fleck = dot(fibre-vec3(.68,.178,.28),vec3(.50,.28,.22));
	float edge = 1.-clamp(facing,0.,1.);
	float sheen = edge*edge*clamp(1.0-2.6*wear,.44,1.66);
	return tint*(1.+fleck*4.4-.38*wear) + vec3(.29,.11,.11)*sheen;
}
