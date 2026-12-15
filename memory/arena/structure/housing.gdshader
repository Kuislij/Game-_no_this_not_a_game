shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, fog_disabled;

uniform sampler2D steel_cra : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D steel_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 local;
varying vec3 face;

// The viewport and its existing shader cover the entire aperture. Only the metal
// surround, structural steel, marker lenses and neoprene seals use this material.
void vertex(){
	local = VERTEX;
	face = NORMAL;
}
void fragment(){
	vec3 u = vec3(.82,.0,.61);
	vec3 v = vec3(.0,-1.,.52);
	vec2 uv = vec2(dot(local,u),dot(local,v))*1.13;
	vec3 aged = texture(steel_cra,uv).rgb;
	vec2 tilt = texture(steel_n,uv).rg-.5;
	float metal = 1.-step(.19,UV.x);
	float lamp = step(.34,UV.x);
	vec3 tint = pow(COLOR.rgb,vec3(.46));
	vec3 n = normalize(face);
	vec3 d = u*tilt.x-v*tilt.y;
	vec3 panel = vec3(.67,.78,1.)*smoothstep(.15,.43,n.z);
	float overhang = smoothstep(-3.96,-3.74,local.y);
	float glow = max(0.,1.-6.4*max(abs(local.x)-6.4,abs(local.y)-3.59));
	float rail = .5+.5*max(n.y,.0);
	float sky = .5+.5*n.y;
	float gloss = smoothstep(.19,.62,tint.r);
	float ao = clamp(UV.y,.44,1.);
	tint *= (.89+.19*aged.r)*(.93+.07*aged.b)*ao;
	ALBEDO = OUTPUT_IS_SRGB ? tint : pow(tint,vec3(2.2));
	METALLIC = metal*(.23+.46*gloss);
	SPECULAR = mix(.24,.43,metal);
	ROUGHNESS = mix(.78,.584-.185*gloss,metal)+.216*(.5-aged.g);
	vec3 outside = vec3(.55,.69,1.)*(.084+.245*sky+.084*overhang);
	vec3 spill = panel*.325*glow+outside;
	EMISSION = tint*spill + vec3(.033,.048,.077)*rail*metal*ao;
	EMISSION += lamp*tint*.824;
	NORMAL = normalize(NORMAL+.22*mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX)*(d-n*dot(n,d)));
}
