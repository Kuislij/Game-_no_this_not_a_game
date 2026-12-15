shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;
// Linear channels: relative brightness, roughness and iron oxide.
uniform sampler2D patina : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D hammered : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D winter : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D sunrise : source_color, repeat_enable, filter_linear_mipmap;
uniform vec3 tint : source_color = vec3(.24,.275,.305);
uniform float polish = .4;
uniform float frost = 0.;
uniform bool baked=false;
uniform bool moving=false;
uniform float charge=0.;
uniform float warmth=0.;
uniform float heart=0.;
uniform float melt=0.;
varying vec3 world_p;
varying vec3 local_p;
varying vec3 world_n;

void vertex(){
	local_p=VERTEX;
	world_p = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	world_n = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

vec3 alley(vec3 r,float rough){
	float u = atan(r.x,r.z)/TAU+.5;
	float v = .5-asin(clamp(r.y,-1.,1.))/PI;
	vec2 uv=vec2(u,clamp(v,.045,.955));
	float lod=.43+rough*5.96;
	vec3 morning=textureLod(winter,uv,lod).rgb;
	if (warmth>.001) morning=mix(morning,textureLod(sunrise,uv,lod).rgb,warmth);
	return morning;
}

void fragment(){
	// Forging follows the animated part rather than sliding through a projected texture.
	vec3 p = (baked || moving ? local_p : world_p) * 1.42;
	float cut=local_p.y+.002*sin(local_p.x*370.+local_p.z*72.)-.156+.212*melt;
	if(melt>0. && cut>0.)discard;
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
	float occlusion=baked?mix(.56,1.,smoothstep(.0,.85,UV.x)):1.;
	float brightness=clamp(.63+.84*stain.r,.69,1.36);
	vec3 small=texture(patina,vec2(p.x-.71*p.z,p.z+p.y)*7.9).rgb;
	float abrasions=smoothstep(.64,.84,small.g+.21*(stain.r-.5));
	brightness*=1.+.11*(small.r-.5)+.095*abrasions;
	vec3 n = normalize(normal + (slope-normal*dot(slope,normal))*(.72-.49*unpainted));
	vec3 to_eye = normalize(CAMERA_POSITION_WORLD-world_p);
	if (dot(normal,to_eye)<0.) n = -n;
	NORMAL = mat3(VIEW_MATRIX)*n;
	float incidence = max(dot(n,to_eye),0.);
	float edge = pow(clamp(1.-incidence,0.,1.),4.);
	float rough = clamp(stain.g*.72+.31-.5*polish + .19*oxide,.14,.81);
	rough=clamp(rough-.071*abrasions+.043*(small.g-.5),.17,.82);
	vec3 base = tint * mix(brightness,1.,unpainted*.82);
	ALBEDO = mix(base,vec3(.28,.164,.108),oxide*.75);
	ALBEDO *= occlusion;
	AO=occlusion;
	METALLIC = mix(.36+.61*polish,.16,oxide);
	ROUGHNESS = rough;
	// Cold alley reflected in the dark lobes, warm horizon on the sunward edge.
	vec3 environment = alley(reflect(-to_eye,n),rough);
	vec3 reflection=reflect(-to_eye,n);
	environment*=mix(vec3(.96,.986,1.02),vec3(1.04,1.,.98),warmth);
	environment+=warmth*vec3(.62,.34,.12)*pow(max(0.,dot(reflection,normalize(vec3(-.41,.22,-.91)))),21.);
	vec3 veil = mix(environment*environment,environment,.52)*(.96-.45*rough);
	veil += vec3(.128,.148,.168)*(1.-rough*.67);
	vec3 strength = ALBEDO*(.24+.84*polish)+vec3(.082);
	EMISSION = veil*mix(strength,vec3(.57),edge)*(1.-.53*oxide)*occlusion;
	if (frost>.0) {
		// Thin rime on exposed upward surfaces. Preserve bare, black iron on
		// the sides. The micro relief breaks the line at the edge of a strip.
		float crust=normal.y+.38*(stain.r-.5)+.24*sy.g+.18*(small.g-.5);
		float sky=baked?smoothstep(.03,.78,UV.y):1.;
		float ice=clamp(sky*frost*smoothstep(.56,.94,crust)*(.82+.61*stain.g),0.,.97);
		ALBEDO = mix(ALBEDO,vec3(.74,.815,.88),ice);
		ROUGHNESS = mix(rough,.79,ice);
		METALLIC *= 1.-ice;
		EMISSION *= 1.-.67*ice;
	}
	if (charge>0.){
		float d=length(world_p-vec3(-.15,.84,.025));
		float core=abs(d-.97*charge);
		EMISSION+=vec3(.88,.365,.095)*sin(3.14159*charge)*(.58*exp(-core*45.)+.23*exp(-core*8.));
	}
	EMISSION+=vec3(1.,.51,.18)*heart;
	if(melt>0.)EMISSION+=vec3(.99,.44,.11)*exp(-abs(cut)*320.);
}
