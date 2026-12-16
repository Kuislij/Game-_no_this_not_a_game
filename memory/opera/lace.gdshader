shader_type spatial;
render_mode cull_disabled, blend_mix, depth_draw_always, diffuse_burley, specular_schlick_ggx;

// Small ripples, buttonholes and picots belong to the fitted Blender mesh.
// The wind and the brush of the cat move every strand in the same frame.
uniform float show_time = 0.;
uniform float touch = 0.;
uniform float edge = 1.;
uniform sampler2D fibres : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D weft : repeat_enable, filter_linear_mipmap_anisotropic;
varying float ridge;
varying float yarn;

void vertex() {
	float u = UV.x;
	float y = UV.y;
	float a = show_time*1.94 + edge*1.33 - y*3.1 + u*2.7;
	float air = sin(a);
	float reach = y*y;
	float flutter = sin(touch*9.5+u*2.9-y*4.);
	// The folds gather outwards under the draft. Hold the gap until the tail clears.
	float lift = smoothstep(.76,1.65,touch)*(1.-smoothstep(3.21,4.21,touch));
	float gust = .142+.056*air+.04*sin(5.1*u+edge*.43);
	float pinch = smoothstep(.60,1.,y)*exp(-6.*abs(u-.62));
	float fold = VERTEX.z;
	float gather = clamp(.5-edge*VERTEX.x/.725,0.,1.);
	VERTEX.x += .048*reach*(air+edge)+edge*lift*smoothstep(.35,.99,y)*gather*(.48+.034*flutter);
	VERTEX.y += reach*(.017*air+.028*lift)+pinch*.031*lift;
	VERTEX.z += reach*(gust+lift*(.073+.045*flutter))+.009*reach*cos(a*3.+4.*u);
	NORMAL.y += (.19+.031*air)*reach*NORMAL.z;
	NORMAL.x -= (.19*cos(a)+.21*cos(5.1*u+edge*.43))*reach*NORMAL.z;
	NORMAL = normalize(NORMAL);
	ridge = clamp(.5+fold*9.,0.,1.);
	yarn = pow(max(.00001,COLOR.r),.4545);
}

float thread(float d, float r) {
	float aa = max(.00045,.68*fwidth(d));
	return 1.-smoothstep(r-aa,r+aa,abs(d));
}

void fragment() {
	vec3 n=normalize(NORMAL);
	NORMAL = dot(n,VIEW) < 0. ? -n : n;
	vec2 metres = UV*vec2(.719,2.85);
	float hem = 2.85-metres.y;
	vec3 warp = texture(fibres,metres*3.43).rgb;
	vec4 linen = texture(weft,metres*4.82)-.5;
	vec2 b = vec2((fract(UV.x*8.)-.5)*.089875,hem-.101);
	// Stitched six-point ice flowers, framed with raised metallic cords.
	float radius=length(b);
	float angle=atan(b.y,b.x+.00001);
	float sector=abs(mod(angle+.523599,1.047198)-.523599);
	vec2 branch=radius*vec2(cos(sector),sin(sector));
	float stitch=thread(branch.y,.00086)*(1.-smoothstep(.016,.0178,branch.x));
	stitch=max(stitch,thread(branch.y-branch.x+.008,.0011)*smoothstep(.007,.009,branch.x)*(1.-smoothstep(.011,.013,branch.x)));
	stitch=max(stitch,thread(radius-.005,.001));
	float mesh_line=thread(abs(b.x)*.46+abs(b.y)-.023,.00086);
	float edge_seam=thread(min(UV.x,1.-UV.x)*.719-.016,.00085);
	float cord=max(stitch,max(mesh_line,edge_seam));
	float border=smoothstep(.86,.95,UV.y);
	float hemstitch=thread(hem-.032,.0023)+thread(hem-.137,.0016);
	float holes=hemstitch*thread((fract(UV.x*80.)-.5)*.009,.00148);
	float raised=smoothstep(.14,.28,yarn);
	float gilt=max(cord,smoothstep(.43,.64,yarn));
	float fine=clamp(.80+.44*(warp.r-.31)+.26*linen.a,.66,1.1);
	vec3 dye=mix(vec3(.942,.855,.699),vec3(.69,.425,.174),gilt);
	float shade=(.53+.38*ridge)*fine;
	ALBEDO=dye*shade;
	SPECULAR=.145+.156*gilt;
	ROUGHNESS=clamp(.852+.211*linen.b-.317*gilt,.45,.96);
	NORMAL_MAP=vec3(.5+linen.rg*.114,1.);
	RIM=.134;
	RIM_TINT=.64;
	EMISSION=dye*vec3(.253,.21,.177)*(.66+ridge*.68)*fine;
	ALPHA=clamp(.81+.069*ridge+.045*border+.24*raised+.21*cord-.71*holes,.16,.993);
}
