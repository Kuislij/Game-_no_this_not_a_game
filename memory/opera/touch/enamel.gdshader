shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;
uniform sampler2D enamel_crw : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D enamel_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 tint : source_color;
uniform bool brass = false;
uniform bool painted = false;

varying vec3 p;
varying vec3 axis;
varying float is_brass;
void vertex() {
	p = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	axis = normalize(MODEL_NORMAL_MATRIX*NORMAL);
	is_brass = float(brass || (painted && COLOR.r>1.17*COLOR.g && COLOR.r>.42));
}
void fragment() {
	vec3 n = normalize(axis);
	vec3 w = pow(abs(n),vec3(3.));
	w /= max(.001,w.x+w.y+w.z);
	vec2 face = vec2(p.x-p.z,-p.y)*1.48;
	vec2 flat_uv = p.xz*1.48;
	vec3 paint = mix(texture(enamel_crw,face).rgb,texture(enamel_crw,flat_uv).rgb,w.y);
	vec2 side = texture(enamel_n,face).rg*2.-1.;
	vec2 top = texture(enamel_n,flat_uv).rg*2.-1.;
	vec3 d = vec3(side.x*w.z,side.y*(1.-w.y),-side.x*w.x) + vec3(top.x,0.,-top.y)*w.y;
	vec3 normal = normalize(n+.49*d);
	NORMAL = mat3(VIEW_MATRIX)*normal;
	float damp = 1.-smoothstep(.0,.21,p.y);
	float age = clamp(paint.b*1.35+.095*damp,.0,.85);
	vec3 alloy = mix(tint,vec3(.753,.559,.302),is_brass);
	vec3 surface = mix(alloy,vec3(.266,.152,.073),age);
	ALBEDO = surface*(.42+1.12*paint.r)*(1.-.19*damp);
	ROUGHNESS = clamp(.415+.21*(paint.g-.5)+.31*age-.13*is_brass,.21,.76);
	// Enamel is an insulating coating. Only the exposed edges are metal.
	METALLIC = mix(.09+age*.42,.87,is_brass);
	SPECULAR = .41;
	// Thin cool rim from the square's sky, softened by paint and corrosion.
	vec3 view = normalize(CAMERA_POSITION_WORLD-p);
	float fresnel = pow(1.-clamp(dot(view,normal),.0,1.),3.);
	vec3 env = reflect(-view,normal);
	float sky = smoothstep(-.18,.16,env.y);
	float window = smoothstep(.3,.99,-env.x)*smoothstep(-.2,.19,env.y);
	EMISSION = surface*(.089+.31*sky+.31*fresnel+.14*window)*(.69+.69*is_brass);
	EMISSION += mix(vec3(.061,.099,.149),vec3(.18,.113,.044),window)*fresnel*(1.-age);
}
