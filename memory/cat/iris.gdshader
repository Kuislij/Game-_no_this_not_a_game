shader_type spatial;
render_mode cull_disabled, diffuse_burley;

// Preserve the cool sky reflection even in the blue shadow under the brow.
// The pigment and radial iris fibres are authored directly in the cornea mesh.
void fragment() {
	vec3 base = OUTPUT_IS_SRGB ? pow(max(COLOR.rgb,vec3(.001)),vec3(.78)) : COLOR.rgb;
	float iris = smoothstep(.074,.41,base.g);
	float fresnel = pow(1.-clamp(abs(dot(NORMAL,VIEW)),0.,1.),3.);
	vec3 reflected = reflect(-VIEW,NORMAL);
	float sky = smoothstep(.01,.56,reflected.y) * smoothstep(-.5,.4,reflected.z);
	vec3 sky_color = OUTPUT_IS_SRGB ? vec3(.08,.14,.19) : vec3(.018,.034,.05);
	ALBEDO = base * .84;
	ROUGHNESS = .23;
	SPECULAR = .32;
	EMISSION = base*(.08+.31*iris) + sky_color*(sky*.54+fresnel*.9);
}
