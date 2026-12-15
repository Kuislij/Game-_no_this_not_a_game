shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Each batten is 1.95 m long. Use the same two-metre wood atlas as the
// side entrance, with a different stain, finish and winter exposure.
uniform sampler2D pine_rgb : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D pine_rao : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D pine_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec2 uv;
varying vec3 point;
varying vec3 along;
varying vec3 across;
varying vec3 n;
varying float lane;
varying vec2 lip;
void vertex(){
	vec3 center = MODEL_MATRIX[3].xyz;
	n = normalize(MODEL_NORMAL_MATRIX*NORMAL);
	bool backrest = center.y>.49;
	bool end = abs(n.z)>.5;
	along = end ? vec3(1.,0.,0.) : vec3(0.,0.,1.);
	across = (end || abs(n.x)>.5) ? vec3(0.,1.,0.) : vec3(-1.,0.,0.);
	float w = backrest ? .022 : .052;
	float h = backrest ? .047 : .024;
	vec2 corner = abs(n.x)>.5 ? vec2(.975,h) : vec2(.975,w);
	if (end) corner = vec2(w,h);
	float index = backrest ? round((center.y-.529)/.115)+4. : round((abs(center.x)-2.72)/.11);
	lane = mod(index+floor(13.*fract(center.z*.427)),8.);
	vec2 local = vec2(dot(VERTEX,along),dot(VERTEX,across));
	uv = vec2(.5+local.x*.5+fract(lane*.39),(lane+.5-local.y/.123)/8.);
	lip = corner-abs(local);
	point = VERTEX;
}
void fragment(){
	vec3 grain = texture(pine_rgb,uv).rgb;
	vec3 varnish = texture(pine_rao,uv).rgb;
	vec2 relief = (texture(pine_n,uv).rg-.5)*1.6;
	vec2 bevel = 1.-smoothstep(vec2(0.),vec2(.004),lip);
	vec2 edge = bevel*sign(vec2(dot(point,along),dot(point,across)));
	NORMAL = mat3(VIEW_MATRIX)*normalize(n+along*(relief.x+edge.x*.38)+across*(relief.y+edge.y*.38));
	float wear = max(bevel.x,bevel.y)*varnish.g;
	float frost = smoothstep(.16,.84,n.y)*(.24+.28*varnish.r);
	grain = mix(grain,vec3(dot(grain,vec3(.25,.55,.2))),.345);
	ALBEDO = grain*vec3(.63,.664,.741)*(.67+.34*varnish.g+.21*wear+.08*sin(lane*13.9));
	ALBEDO = mix(ALBEDO,vec3(.78,.82,.86),frost);
	ROUGHNESS = clamp(.53+.33*(varnish.r-.46)+.12*wear+.25*frost,.37,.83);
	AO = .68+.32*varnish.g;
	SPECULAR = .32;
}
