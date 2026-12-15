shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// The scan follows each branch's longitudinal UV. R is local visibility,
// G marks physical snow and B grades sapwood, pruning cuts and hips.
uniform sampler2D bark_rgb : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D bark_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D bark_r : repeat_enable, filter_linear_mipmap;
uniform sampler2D loose_crh : repeat_enable, filter_linear_mipmap;
uniform sampler2D loose_n : hint_normal, repeat_enable, filter_linear_mipmap;

varying vec3 world_p;
varying vec3 world_n;
varying float silver;

void vertex() {
	world_p = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	world_n = normalize(MODEL_NORMAL_MATRIX*NORMAL);
	silver = .5+.5*sin(MODEL_MATRIX[3].x*4.137+MODEL_MATRIX[3].z*2.7);
}

void fragment() {
	vec3 n = normalize(world_n);
	float ambient = mix(.38,1.,COLOR.r);
	float fruit = smoothstep(.83,.96,COLOR.b);
	float cut = smoothstep(.53,.61,COLOR.b)*(1.-fruit);
	float tip = smoothstep(.04,.44,COLOR.b)*(1.-fruit-cut);
	vec3 grain = texture(bark_rgb,UV).rgb;
	vec3 furrow = texture(bark_n,UV).rgb;
	float rough = texture(bark_r,UV).r;
	vec2 snow_uv = world_p.xz+world_p.y*vec2(.34,-.88);
	vec3 frost = texture(loose_crh,snow_uv*1.21).rgb;
	vec3 field = texture(loose_crh,snow_uv*.324).rgb;
	float brine = 1.-smoothstep(.07,.46,world_p.y+.17*(field.b-.55));
	float lightness = dot(grain,vec3(.31,.52,.17));
	vec3 bark = mix(grain,vec3(lightness),.34)*vec3(.749,.73,.756);
	bark *= (.86+.27*silver+.31*(field.r-.5))*(1.-.33*brine);
	bark = mix(bark,bark*vec3(1.13,.91,.85)+vec3(.019,.011,.008),tip);
	bark = mix(bark,vec3(.217,.158,.115)*(.69+lightness),cut);
	bark = mix(bark,vec3(.548,.121,.052)*(.83+.27*frost.r),fruit);

	// Broken dust on upward-facing twigs, then windblown rime on bark ridges.
	// Keep the shaded underside of the branches and most of the trunk uncovered.
	float slope = n.y+.26*(frost.b-.55)+.13*(furrow.g-.5);
	float ridge = .23*(lightness-.33)+.58*(frost.b-.54)+.74*(field.r-.5);
	float wind = dot(n,vec3(-.69,.55,.47));
	float powder = smoothstep(.68-.48*tip,.96-.25*tip,slope)*(.63+.18*tip);
	float glaze = smoothstep(.72,1.08,wind+ridge)*(.42+.23*tip);
	float dust = smoothstep(.57,.98,slope+.48*brine+ridge)*brine;
	float hoar = tip*(.087+.098*field.r+.092*max(n.y,0.));
	float ice = max(COLOR.g,max(max(glaze,hoar),max(powder,dust))*(1.-.75*fruit));
	vec3 white = vec3(.901,.941,.99)*(.761+.31*frost.r+.125*field.b);
	ALBEDO = mix(bark,white,ice)*ambient;
	vec3 crystals = texture(loose_n,snow_uv*2.68).rgb;
	NORMAL_MAP = mix(furrow,crystals,ice);
	NORMAL_MAP_DEPTH = mix(.81-.52*tip-.66*fruit,.29,ice);
	ROUGHNESS = mix(.46+.44*rough-.47*fruit,.78+.14*frost.g,ice);
	SPECULAR = mix(.27+.18*fruit,.25,ice);
	AO = ambient;
	AO_LIGHT_AFFECT = .52;
}
