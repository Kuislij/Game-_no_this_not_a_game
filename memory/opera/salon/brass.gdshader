shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;
#include "res://memory/opera/salon/salon.gdshaderinc"
uniform bool cast_metal = false;
uniform bool moving = false;
uniform float show_time = .0;
varying vec3 world_p;
varying vec3 world_n;

// Only shallow metal tool marks are retained. The oxide, paint and pitting
// from the exterior scan are masked away before tinting the alloy.
uniform sampler2D metal_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D metal_crw : repeat_enable, filter_linear_mipmap_anisotropic;

varying vec2 coord;
varying vec2 face;
varying vec2 edge;
varying float rail;
varying float bead;

void vertex() {
	if (moving) VERTEX += sway(VERTEX,show_time);
	world_p = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	world_n = MODEL_NORMAL_MATRIX*NORMAL;
	vec3 size = vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	vec3 m = MODEL_MATRIX[3].xyz;
	edge = .5*vec2(length(TANGENT*size),length(BINORMAL*size));
	face = edge*(2.*UV-1.);
	rail = float(abs(size.z-.31)<.001 && abs(size.y-.092)<.001);
	bead = float(abs(size.x-size.z)<.001 || abs(size.x-size.y)<.001);
	coord = cast_metal ? UV/.61 : (face+vec2(m.x+.38*m.y,m.z))/.61;
}

void fragment() {
	vec3 grain = texture(metal_crw,coord).rgb;
	vec2 detail = texture(metal_n,coord).rg-.5;
	float intact = 1.-smoothstep(.005,.055,grain.b);
	vec2 gap = edge-abs(face);
	vec2 chamfer = (1.-smoothstep(vec2(.0),vec2(.004+.008*rail),gap))*(1.-bead);
	float step_in = abs(gap.y-.024);
	float groove = rail*(1.-smoothstep(.0012,.0045,step_in));
	detail = clamp(detail,vec2(-.059),vec2(.059))*(.29*intact);
	detail.y += .14*groove*sign(gap.y-.024)*sign(face.y);
	NORMAL_MAP = vec3(.5+detail+.31*chamfer*sign(face)*vec2(1.,-1.),1.);
	NORMAL_MAP_DEPTH = .96;
	float finish = intact*(grain.g-.53);
	float rub = max(chamfer.x,chamfer.y);
	ALBEDO = COLOR.rgb * (1.095+.18*rub+.48*intact*(grain.r-.505)-.38*groove);
	METALLIC = .78;
	ROUGHNESS = clamp(.405+.28*finish-.085*rub+.13*groove,.27,.54);
	SPECULAR = .45;
	if (cast_metal) {
		vec3 n = normalize(world_n);
		vec3 v = normalize(CAMERA_POSITION_WORLD-world_p);
		vec3 reflected = reflect(-v,n);
		vec3 brass = enamel(COLOR.rgb);
		float stripe = pow(max(.0,dot(reflected,normalize(vec3(.11,.83,.57)))),7.);
		float shade = .156+.105*n.y+.071*abs(reflected.z);
		float softbox = 1.-smoothstep(.028,.171,abs(reflected.y+.096));
		ALBEDO = brass*(1.+.45*finish);
		EMISSION = brass*(shade+.41*stripe+.138*softbox+float(moving)*.221);
		NORMAL_MAP = vec3(.5+detail,1.);
		METALLIC = .631;
		ROUGHNESS = clamp(.329+.33*finish,.23,.47);
	}
}
