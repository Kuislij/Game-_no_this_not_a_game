shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Eight individually scanned pine battens. Select the face from the model's
// axes and the board index before transforming to either side of the walk.
uniform sampler2D pine_rgb : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D pine_rao : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D pine_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 local;
varying vec3 local_n;
varying float shift;

void vertex() {
	local = VERTEX;
	local_n = NORMAL;
	shift = fract(MODEL_MATRIX[3].z*.327 + MODEL_MATRIX[3].x*.58);
}

void fragment() {
	vec3 n = normalize(local_n);
	bool upright = local.y > .48;
	float lane = upright ? round((local.y-.534)/.105) : round((local.x+.22)/.11);
	float angle = upright ? -.144 : .021*(lane-2.);
	vec3 width = vec3(cos(angle), sin(angle), 0.);
	vec3 top = vec3(-sin(angle), cos(angle), 0.);
	if (upright) {
		width = top;
		top = vec3(-cos(angle), -sin(angle), 0.);
	}
	vec2 center = upright ? vec2(.246+.0153*lane, .534+.105*lane) :
		vec2(.11*(lane-2.), .419+.00117*(lane-2.)*(lane-2.));
	vec2 crosscut = vec2(dot(local.xy-center,width.xy), dot(local.xy-center,top.xy));
	vec3 tu = vec3(0.,0.,1.);
	vec3 tv = width;
	float piece = mod(lane + floor(shift * 7.7) + (upright ? 3. : 0.), 8.);
	float offset = .37 + .53*shift + .316*piece;
	vec2 coord = vec2(.5*local.z+offset, (piece+.5-crosscut.x/.128)/8.);
	if (abs(dot(n,width)) > .707) {
		coord.y = (piece+.50-crosscut.y/.128)/8.;
		tv = top;
	}
	if (abs(n.z) > .71) {
		coord = vec2(.5*crosscut.x+offset, (piece+.51-crosscut.y/.128)/8.);
		tu = width;
		tv = top;
	}
	vec3 grain = texture(pine_rgb,coord).rgb;
	vec3 varnish = texture(pine_rao,coord).rgb;
	vec2 slope = texture(pine_n,coord).rg*2.-1.;
	float corner = min(.975-abs(local.z),(upright ? .046 : .0505)-abs(crosscut.x));
	float abrasion = (1.-smoothstep(.002,.011,corner))*(.42+.52*varnish.b);
	float endgrain = smoothstep(.63,.91,abs(n.z));
	vec2 cut_center = vec2(.084*sin(4.02*piece), -.058-.032*cos(3.21*piece));
	float annual = length((crosscut-cut_center)*vec2(.86,1.08));
	float ring = cos(annual*(1079.+113.*sin(4.69*piece))+varnish.b*6.9+lane);
	ring *= 1.-smoothstep(.00057,.0031,fwidth(annual));
	vec3 wood = grain * mix(vec3(.882,.758,.729),vec3(1.07,1.,.945),abrasion);
	wood *= mix(1.,.813+.073*ring,endgrain);
	float rim = smoothstep(.59,.98,n.y) * smoothstep(.11,.74,UV.y);
	float damp = .057+.11*max(0.,dot(top,n));
	float occlusion = (.62+.38*UV.x)*(.68+.32*varnish.g);
	float eroded = smoothstep(.49,.81,varnish.r+.11*varnish.b+.058*ring*endgrain);
	float frost = rim*(.085+.26*varnish.b+.247*eroded);
	ALBEDO = mix(wood*(.96+.088*sin(piece*8.15)),vec3(.817,.867,.923),frost)*occlusion;
	AO = occlusion;
	AO_LIGHT_AFFECT = .41;
	SPECULAR = .33;
	ROUGHNESS = clamp(.58+.34*(varnish.r-.5)+.16*abrasion+.22*frost-damp,.35,.87);
	vec3 variation = tu*slope.x + tv*slope.y;
	NORMAL = mat3(VIEW_MATRIX)*MODEL_NORMAL_MATRIX*normalize(n+variation-n*dot(n,variation));
}
