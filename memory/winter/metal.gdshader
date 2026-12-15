shader_type spatial;
render_mode cull_disabled;
uniform sampler2D patina : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D hammered : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec3 tint : source_color = vec3(.24,.275,.305);
uniform float polish = 0.4;
uniform float scale = 2.45;
varying vec3 world_p;
varying vec3 world_n;
void vertex(){
	world_p = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	world_n = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}
void fragment(){
	vec3 p = world_p * scale;
	vec3 b = abs(world_n);
	b = pow(b,vec3(4.));
	b /= max(dot(b,vec3(1.)),.001);
	vec3 stain = texture(patina,p.xy).rgb*b.z+texture(patina,p.yz).rgb*b.x+texture(patina,p.xz).rgb*b.y;
	vec3 dent = texture(hammered,p.xy).rgb*b.z+texture(hammered,p.yz).rgb*b.x+texture(hammered,p.xz).rgb*b.y;
	float m = texture(grain,p.xy).r*b.z+texture(grain,p.yz).r*b.x+texture(grain,p.xz).r*b.y;
	vec3 n = normalize(NORMAL + (dent-.5)*vec3(.69,.69,0.));
	NORMAL = n;
	vec3 refl = (INV_VIEW_MATRIX * vec4(reflect(-VIEW,n),0.)).xyz;
	float horizon = smoothstep(-.06,.04,refl.y);
	float slim = pow(abs(sin(refl.x*6.7+refl.z*3.1)),24.);
	float stripe = mix(.18,.63,horizon)+.31*slim+.26*smoothstep(.04,.44,-refl.y);
	float rim = pow(1.-clamp(dot(n,VIEW),0.,1.),2.);
	ALBEDO = tint*(.63+stain*.65+(.4-m)*.35);
	METALLIC = .44+polish*.42;
	ROUGHNESS = clamp(.5-.36*polish+m*.22,.12,.87);
	EMISSION = tint*(stripe+.28*rim)*polish*(.8+stain*.38) + vec3(.22,.26,.29)*rim*.44;
}
