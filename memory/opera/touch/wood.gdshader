shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D pine_rgb : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D pine_rao : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D pine_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec2 uv;
varying vec2 edge;
varying vec3 along;
varying vec3 up;
varying vec3 axis;
varying vec3 world;
varying vec2 box;
varying float bench;

void vertex() {
	vec3 scale = vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	vec3 center = MODEL_MATRIX[3].xyz;
	world = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	axis = normalize(MODEL_NORMAL_MATRIX*NORMAL);
	bench = float(center.y < .65);
	bool crossbar = scale.x >= scale.y;
	bool face = abs(NORMAL.z) > .85;
	vec3 u = crossbar ? vec3(1.,0.,0.) : vec3(0.,1.,0.);
	vec3 v = face ? (crossbar ? vec3(0.,1.,0.) : vec3(1.,0.,0.)) : vec3(0.,0.,-1.);
	if (abs(dot(u,NORMAL))>.99) {
		u = vec3(0.,0.,-1.);
		v = crossbar ? vec3(0.,1.,0.) : vec3(1.,0.,0.);
	}
	along = normalize(mat3(MODEL_MATRIX)*u);
	up = normalize(mat3(MODEL_MATRIX)*v);
	vec3 q = VERTEX*scale;
	edge = vec2(dot(q,u),dot(q,v));
	box = .5*vec2(abs(dot(scale,u)),abs(dot(scale,v)));
	float lane = floor(8.*fract(dot(center,vec3(.381,.773,.426))));
	if (bench>.5) {
		lane = round((center.z-1.025)*9.090909);
	}
	float start = fract(lane*.237 + center.y*.18);
	// The long axis of each strip is 2 metres. Keep the edges of the
	// neighbouring source boards out of the texture footprint.
	float grain = edge.y/max(.128,box.y*2.18);
	uv = vec2(.5+start+edge.x*.5,(lane+.5-grain)/8.);
}
void fragment() {
	vec3 pine = texture(pine_rgb,uv).rgb;
	vec3 coat = texture(pine_rao,uv).rgb;
	vec2 slope = texture(pine_n,uv).rg*2.-1.;
	vec2 bevel = 1.-smoothstep(vec2(.0),vec2(.0038),box-abs(edge));
	vec3 n = normalize(axis);
	vec3 wear = along*(slope.x*1.17+.31*bevel.x*sign(edge.x)) + up*(slope.y*1.17+.31*bevel.y*sign(edge.y));
	NORMAL = mat3(VIEW_MATRIX)*normalize(n + wear - n*dot(n,wear));
	float exposed = max(bevel.x,bevel.y)*coat.g;
	float contact = bench*(1.-smoothstep(.0,.012,box.y-abs(edge.y)));
	float stain = mix(.93,1.08,bench);
	pine = mix(vec3(dot(pine,vec3(.31,.53,.16))),pine,.86);
	ALBEDO = pine*vec3(.94,.86,.81)*stain*(.48+.55*coat.g+.50*exposed)*(1.-.33*contact);
	ROUGHNESS = clamp(.42+(coat.r-.5)*.37+.20*exposed+.071*bench,.28,.74);
	AO = .61+.39*coat.g;
	SPECULAR = .36;
	// Varnish catches soft blue sky between the snow drifts.
	float sky = pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
	EMISSION = vec3(.047,.063,.095)*sky*(1.-.56*exposed);
}
