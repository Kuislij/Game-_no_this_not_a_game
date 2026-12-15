shader_type spatial;
render_mode cull_back, blend_mix, depth_draw_always;

uniform float show_time = 0.;
uniform float touch = 0.;
uniform float edge = 1.;
uniform sampler2D fibres : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
varying float ridge;

void vertex() {
	float y = UV.y;
	float u = UV.x * 36.3 + edge * 1.77;
	float air = sin(show_time*1.53 + 1.1*edge - 3.1*y + UV.x*2.7);
	u += 0.96*sin(10.6*UV.x+2.6*y)+0.4*sin(u*0.71);
	u += (0.33+0.63*air)*y;
	float gather = sin(u)+0.26*cos(1.81*u);
	float width = mix(0.42,1.,smoothstep(.0,.97,y));
	float flutter = sin(touch*9.5+UV.x*2.9-y*4.);
	float lift = smoothstep(0.17,0.55,touch)*(1.-smoothstep(.62,1.67,touch));
	float gust = y*y*(.151+.062*air+0.043*sin(5.1*UV.x)) + y*y*lift*(.062+flutter*.037);
	float pleat = gather*width*.031;
	VERTEX.x += .048*y*y*(air+edge)+lift*y*y*(0.116+0.022*flutter);
	VERTEX.z += pleat+gust;
	VERTEX.y += (.017*gather+.018*air+.023*lift)*y*y;
	ridge = gather*.37+.51;
	NORMAL = normalize(vec3(-1.04*cos(u)*width,.16+.06*air,.71));
}

void fragment() {
	vec3 weave = texture(fibres,UV * vec2(5.,19.)).rgb;
	float hem = smoothstep(.935,.938,UV.y);
	float line = 1.-smoothstep(.00054,.0013,abs(UV.y-.929));
	line += 1.-smoothstep(.0007,.00151,abs(UV.y-.987));
	line += 1.-smoothstep(.0004,.00089,abs(UV.y-.914));
	vec2 point = vec2(fract(UV.x*16.)-.5,(UV.y-.962)*65.);
	float arch = abs(point.y+.24*cos(point.x*6.283));
	line += (1.-smoothstep(.046,.114,arch))*.61;
	float eyelet = 1.-smoothstep(.108,.151,length(point));
	float stitched = 1.-smoothstep(.025,.076,abs(length(point)-.18));
	float crease = smoothstep(.444,.49,abs(UV.x-.5));
	vec3 dye = mix(vec3(1.,.876,.704),vec3(.914,.662,.379),min(1.,.77*line+.54*stitched));
	float thread = mix(.83,1.,weave.r);
	ALBEDO = dye*(.49+.43*ridge)*thread;
	ROUGHNESS = .87;
	RIM = .4;
	RIM_TINT = .65;
	EMISSION = dye*(.211+.103*ridge)*thread;
	ALPHA = clamp(.867+.031*ridge+.09*hem+.19*crease+.10*line-.579*eyelet,.21,.977);
}
