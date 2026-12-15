shader_type spatial;
render_mode unshaded, specular_disabled, shadows_disabled;
uniform bool room_lamps = true;

varying vec3 centre;
varying vec3 local;
varying vec3 world;

void vertex() {
	centre = MODEL_MATRIX[3].xyz;
	local = VERTEX;
	world = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

void fragment() {
	vec3 seed = floor(centre*1.41);
	float random = fract(sin(dot(seed,vec3(3.21,17.42,16.52)))*4021.63);
	vec2 uv = vec2(local.x+.50,local.y+.50);
	bool front = abs(centre.x)<12.;
	float open = front ? 0.62+random*0.34 : smoothstep(0.167,0.90,random)*0.63;
	if (centre.z>0.) open=0.88;
	if (!room_lamps) open=0.;
	float rib = sin(uv.x*66.+1.72*sin(uv.x*12.+random)*sin(uv.y*3.1));
	float glow = 0.71+0.33*sin(uv.y*2.83)+0.072*rib+0.14*cos(uv.x*9.);
	float height = smoothstep(0.35,0.73,uv.y);
	float falloff = mix(0.29,1.,smoothstep(0.,0.06,uv.x)*(1.-smoothstep(.94,1.,uv.x)));
	vec3 warmth = mix(vec3(0.50,0.239,0.099),vec3(0.99,0.68,0.36),height);
	vec3 sky = vec3(.132,.169,.216)+vec3(0.06,0.084,0.12)*height;
	ALBEDO = mix(sky,warmth*glow,open)*falloff + 0.037*max(sin(world.y*9.+world.x),0.);
}
