shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

void fragment() {
	vec3 v = normalize(VIEW);
	vec3 r = reflect(-v,normalize(NORMAL));
	float fire = pow(max(0.,dot(r,normalize(vec3(.69,.17,.76)))),8.);
	float spark = pow(max(0.,dot(r,normalize(vec3(-.84,.22,.52)))),16.);
	vec3 base = pow(max(COLOR.rgb,vec3(.001)),vec3(.50));
	ALBEDO = base*(.86+.25*pow(abs(r.x),2.)) + (fire*.74+spark)*vec3(1.,.94,.75);
}
