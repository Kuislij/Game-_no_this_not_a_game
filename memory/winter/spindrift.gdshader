shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform sampler2D turbulence : repeat_enable, filter_linear_mipmap;
uniform float travel;
uniform bool street;
uniform float strength;
varying vec3 world;
void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	vec2 along=vec2(dot(world.xz,vec2(.96,-.28)),dot(world.xz,vec2(.28,.96)));
	vec2 advect=(along-vec2(travel*.89,0.))*vec2(.084,.48);
	float micro=texture(turbulence,advect*vec2(1.43,2.54)+vec2(-.069*travel,.06*travel)).r;
	float cloud=texture(turbulence,advect+vec2(.0,.091*micro)).r;
	float curl=texture(turbulence,advect*.43+vec2(.02*travel,0.)).r;
	float fleck=smoothstep(.37,.84,micro*.28+cloud*.53+curl*.33);
	float depth=length(VERTEX);
	float haze=smoothstep(.85,2.8,depth)*(1.-smoothstep(9.,19.,depth));
	ALBEDO=mix(vec3(.752,.841,.934),vec3(1.,.979,.926),curl);
	if(street){
		ALBEDO=mix(vec3(.239,.34,.525),vec3(.62,.752,.855),curl);
		float lamp=min(distance(world.xz,vec2(21.22,4.726)),distance(world.xz,vec2(18.91,11.44)));
		ALBEDO=mix(ALBEDO,vec3(.927,.749,.55),.71*(1.-smoothstep(.2,4.8,lamp)));
		fleck*=.68;
	}
	ALPHA=fleck*haze*strength*.29;
}
