shader_type spatial;
render_mode cull_disabled,unshaded,depth_draw_never,shadows_disabled;
uniform sampler2D turbulence : repeat_enable,filter_linear_mipmap;
varying vec4 life;
void vertex(){
	life=INSTANCE_CUSTOM;
	float phase=life.x;
	vec3 p=(VIEW_MATRIX*MODEL_MATRIX[3]).xyz;
	p.xy+=VERTEX.xy*vec2(.13+phase*.49,.092+phase*.362);
	POSITION=PROJECTION_MATRIX*vec4(p,1.);
}
void fragment(){
	vec2 v=UV*2.-1.;
	float swirl=texture(turbulence,UV*.63+vec2(life.w-life.x*.31,life.x*.11)).r;
	float mask=1.-smoothstep(.06,.68+.69*swirl,length(v));
	float density=sin(life.x*3.141592)*life.y*mix(.56,1.51,swirl);
	ALBEDO=vec3(.69,.78,.85);
	ALPHA=.244*mask*density;
}
