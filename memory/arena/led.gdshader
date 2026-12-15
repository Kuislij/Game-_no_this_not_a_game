shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;

uniform sampler2D live : filter_linear, repeat_disable;
void fragment(){
	// Preserve each pixel of the replay at the close end of the pan.
	vec2 n = vec2(textureSize(live,0));
	vec2 px = UV*n;
	vec2 footprint = fwidth(px);
	float resolve = 1.-smoothstep(.38,1.15,max(footprint.x,footprint.y));
	vec2 sample_at = mix(UV,(floor(px)+.5)/n,resolve);
	vec3 rgb = texture(live,sample_at).rgb;
	// При удалении усредняем площадь, а не берём один случайный пиксель
	// из быстро уменьшающейся цифры.
	if (footprint.x>1.) {
		vec2 q = min(footprint/n,vec2(.035))*.33;
		rgb = rgb*.24+.19*(texture(live,UV+q).rgb + texture(live,UV-q).rgb
		    +texture(live,UV+vec2(q.x,-q.y)).rgb+texture(live,UV+vec2(-q.x,q.y)).rgb);
	}
	float dots = 1.-smoothstep(.27,.615,length(fract(px)-.5));
	float mask = mix(.945,.78+dots*.24,resolve);
	ALBEDO = vec3(.022,.027,.035) + rgb*mask;
}
