shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Geometry carries the individual ashlar joints. World-space projection
// prevents roughness and mineral grains from stretching on a deep reveal.
uniform sampler2D lime_cra : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D lime_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 world_p;
varying vec3 world_n;
varying vec3 wall;
varying vec2 half_span;

void vertex() {
	world_p = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	world_n = normalize(MODEL_NORMAL_MATRIX*NORMAL);
	half_span = .5*vec2(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz));
	// Metric dimensions, including the scale of the individual MultiMesh box.
	wall = vec3(VERTEX.xy*2.*half_span,float(abs(NORMAL.z)>.999));
}

void fragment() {
	vec3 axis = normalize(world_n);
	bool top = abs(axis.y) > max(abs(axis.x),abs(axis.z));
	bool side = abs(axis.x) > abs(axis.z);
	vec2 uv = top ? world_p.xz : vec2(side ? -world_p.z : world_p.x, -world_p.y);
	vec3 u_axis = side && !top ? vec3(0.,0.,-1.) : vec3(1.,0.,0.);
	vec3 v_axis = top ? vec3(0.,0.,-1.) : vec3(0.,1.,0.);
	vec3 mixmap = texture(lime_cra,uv).rgb;
	vec2 slope = 2.*(texture(lime_n,uv).rg-.51);
	vec3 large = texture(lime_cra,uv*vec2(.34,.21)+.173).rgb;
	mixmap.r = (mixmap.r-.5)/2.65+.53;
	large.r = (large.r-.5)/2.65+.53;
	vec3 grain = u_axis*slope.x + v_axis*slope.y;
	vec3 tilt = vec3(0.);
	float stain = 0.;
	float joint = 0.;
	// Near a mortar joint the painted corner catches light on a thin bevel.
	// Use a metric width, not a constant fraction of the full stone.
	if (wall.z>.96 && half_span.x>.055 && half_span.y>.05) {
		vec2 clearance = half_span - abs(wall.xy);
		vec2 bevel = 1.-smoothstep(vec2(.0),vec2(.0046+.005*large.r),clearance);
		tilt = u_axis*sign(wall.x)*bevel.x + v_axis*sign(wall.y)*bevel.y;
		joint = (1.-smoothstep(.0,.017,min(clearance.x,clearance.y)))*.091;
		float runoff = (1.-smoothstep(.0,.089,half_span.y-wall.y));
		stain = runoff*(.018 + .103*(1.-large.r));
	}
	float wet_base = .19*(1.-smoothstep(.16,1.19,world_p.y))*(1.37-.63*large.r);
	float mineral = .878 + .70*(mixmap.r-.518) + .32*(large.r-.52);
	vec3 tint = pow(max(COLOR.rgb,vec3(.001)), vec3(.56));
	ALBEDO = vec3(.993,1.,1.014)*tint*min(1.05,mineral)*(1.-wet_base-stain-joint);
	NORMAL = mat3(VIEW_MATRIX)*normalize(axis+grain*.49+tilt*.53);
	ROUGHNESS = clamp(.861+.38*(mixmap.g-.5)-.28*wet_base,.69,.97);
	AO = .84+.16*mixmap.b;
	AO_LIGHT_AFFECT = .14;
	SPECULAR = .215;
}
