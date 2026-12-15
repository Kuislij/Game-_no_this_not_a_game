shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;
// Linear channels: relative brightness, roughness and iron oxide.
uniform sampler2D patina : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D hammered : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D winter : source_color, repeat_enable, filter_linear_mipmap;
uniform vec3 tint : source_color = vec3(.24,.275,.305);
uniform float polish = .4;
uniform float frost = 0.;
varying vec3 world_p;
varying vec3 world_n;

void vertex(){
	world_p = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	world_n = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

vec3 alley(vec3 r,float rough){
	float u = atan(r.x,r.z)/TAU+.5;
	float v = .5-asin(clamp(r.y,-1.,1.))/PI;
	return textureLod(winter,vec2(u,clamp(v,.045,.955)),.48+rough*6.).rgb;
}

void fragment(){
	vec3 p = world_p * 1.42;
	vec3 normal = normalize(world_n);
	vec3 b = normal*normal;
	b *= b;
	b /= max(dot(b,vec3(1.)),.001);
	// +Y is the top of the scan. Offset the axes so the corrosion does not
	// form a mirrored seam along the diagonal of a rounded steel bar.
	vec2 side = vec2(p.z,-p.y)+vec2(.17,.53);
	vec2 top = p.xz+vec2(.39,.24);
	vec2 face = vec2(p.x,-p.y);
	vec3 stain = texture(patina,side).rgb*b.x + texture(patina,top).rgb*b.y + texture(patina,face).rgb*b.z;
	vec2 sx = texture(hammered,side).rg*2.-1.;
	vec2 sy = texture(hammered,top).rg*2.-1.;
	vec2 sz = texture(hammered,face).rg*2.-1.;
	vec3 slope = vec3(0.,sx.y,sx.x)*b.x + vec3(sy.x,0.,-sy.y)*b.y + vec3(sz,0.)*b.z;
	float unpainted = smoothstep(.60,.9,polish);
	float oxide = stain.b*(1.-unpainted);
	float brightness = clamp(.57+.93*stain.r,.67,1.48);
	vec3 n = normalize(normal + (slope-normal*dot(slope,normal))*(.72-.49*unpainted));
	vec3 to_eye = normalize(CAMERA_POSITION_WORLD-world_p);
	if (dot(normal,to_eye)<0.) n = -n;
	NORMAL = mat3(VIEW_MATRIX)*n;
	float incidence = max(dot(n,to_eye),0.);
	float edge = pow(clamp(1.-incidence,0.,1.),4.);
	float rough = clamp(stain.g*.72+.31-.5*polish + .19*oxide,.14,.81);
	vec3 base = tint * mix(brightness,1.,unpainted*.82);
	ALBEDO = mix(base,vec3(.28,.164,.108),oxide*.75);
	METALLIC = mix(.36+.61*polish,.16,oxide);
	ROUGHNESS = rough;
	// Compatibility has no scene reflection in the white, colour-only sky.
	// Use a low-frequency capture of this same alley on glossy surfaces.
	vec3 environment = alley(reflect(-to_eye,n),rough);
	vec3 veil = mix(environment*environment,environment,.52)*(.96-.45*rough);
	veil += vec3(.128,.148,.168)*(1.-rough*.67);
	vec3 strength = ALBEDO*(.24+.84*polish)+vec3(.082);
	EMISSION = veil*mix(strength,vec3(.57),edge)*(1.-.53*oxide);
	if (frost>.0) {
		// Thin rime on exposed upward surfaces. Preserve bare, black iron on
		// the sides. The micro relief breaks the line at the edge of a strip.
		float crust = normal.y + .27*(stain.r-.5) + .21*sy.g;
		float ice = frost*smoothstep(.77,1.075,crust)*(.63+.45*stain.g);
		ALBEDO = mix(ALBEDO,vec3(.74,.815,.88),ice);
		ROUGHNESS = mix(rough,.79,ice);
		METALLIC *= 1.-ice;
		EMISSION *= 1.-.67*ice;
	}
}
