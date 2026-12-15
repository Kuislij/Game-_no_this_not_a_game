shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "res://memory/opera/salon/salon.gdshaderinc"
uniform sampler2D bake : repeat_disable, filter_linear_mipmap;
uniform sampler2D lime : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D lime_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 world_p;
varying vec3 world_n;

void vertex() {
	world_p = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	world_n = MODEL_NORMAL_MATRIX*NORMAL;
}

void fragment() {
	vec3 n = normalize(world_n);
	vec3 p = world_p;
	vec2 uv = vec2(p.x-p.z,-p.y)*.376;
	if (abs(n.y)>.735) uv = p.xz*.376;
	vec3 grain = texture(lime,uv).rgb;
	vec3 stone = enamel(COLOR.rgb)*(.653+.579*grain);
	vec2 ripple = texture(lime_n,uv).rg-.5;
	float undercut = 1.-smoothstep(.0,.164,abs(max(abs(p.x)-8.06,p.y-9.396)));
	float exposed = smoothstep(.08,.38,p.z);
	float frame = 1.-smoothstep(.0,.31,max(abs(p.x)-8.06,p.y-9.396));
	float falloff = mix(.735,1.,smoothstep(.96,4.676,p.y));
	float warm = .067+.093*smoothstep(3.,7.,p.y)+.123*max(.0,n.y);
	if (p.z<.68) {
		stone *= mix(1.,.809+.215*exposed,frame)*(1.-.153*undercut);
		warm += frame*(.044+.096*exposed);
	} else {
		// Reflected light from the cornice lamps.
		warm += .292*exp(-1.56*abs(p.y-10.739));
	}
	// The lamp masks follow the carved geometry. Fixed lights remain visible
	// at both ends of a long wall even under Compatibility's per-object cap.
	vec3 indirect = vec3(1.,.785,.614)*warm;
	if (p.z<1.01 && p.y<12.639) {
		vec3 vis = texture(bake,vec2(p.x/28.+.5,1.-p.y/13.)).rgb;
		float ao = mix(.29,1.,vis.r);
		vec3 to_lamp = vec3(sign(p.x)*10.95,6.813,1.136)-p;
		float distance2 = dot(to_lamp,to_lamp);
		float light = max(.0,dot(n,normalize(to_lamp)));
		float pool = (light+.278)/(1.+.644*distance2);
		indirect += vec3(1.026,.594,.284)*pool*(.274+.862*vis.b);
		stone *= ao*(.595+.405*vis.g);
	} else {
		float rim = abs(p.y-5.03);
		indirect += vec3(.34,.232,.117)*exp(-3.2*rim);
		float niche = smoothstep(6.41,7.33,p.y)*(1.-smoothstep(10.37,11.67,p.y));
		indirect += vec3(.227,.159,.087)*niche*max(.15,n.y+.416);
		stone *= .845+.211*max(.0,n.y);
	}
	ALBEDO = stone*falloff;
	EMISSION = indirect*stone*falloff;
	NORMAL_MAP = vec3(vec2(.5)+ripple*.25,1.);
	ROUGHNESS = .814;
	SPECULAR = .241;
}
