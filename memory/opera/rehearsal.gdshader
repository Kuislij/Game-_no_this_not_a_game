shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

// A second lit room behind the moving gauze. As the cat approaches from
// the right, the pilasters, lights and railing shift at different depths.
void fragment() {
	vec3 v = (INV_VIEW_MATRIX * vec4(VIEW,0.)).xyz;
	float shift = v.z/max(.41,v.x);
	float x = UV.x+shift*.33;
	float y = UV.y;
	vec3 wall = mix(vec3(.36,.095,.023),vec3(.90,.445,.13),smoothstep(.15,.83,y));
	float pilaster = abs(fract(x*.93)-.5);
	wall *= .71+.29*smoothstep(.058,.093,pilaster);
	wall *= 1.-.33*smoothstep(.66,.8,y);
	float cornice = 1.-smoothstep(.002,.021,abs(y-.21));
	wall += vec3(.38,.25,.13)*cornice;
	for (int j=0; j<3; j++) {
		float offset = float(j)-1.;
		vec2 delta = vec2(x-.58-offset*.16,y-.43+abs(offset)*.034);
		float glow = exp(-length(delta)*5.7);
		wall += glow*vec3(.763,.664,.36);
		wall += (1.-smoothstep(.013,.029,length(delta)))*vec3(.52,.56,.45);
	}
	// The box rail is now modelled in front of this distant row of curtains.
	float fold = sin(116.*x+7.*y)+.53*cos(213.*x-2.*y);
	float pleat = smoothstep(.60,.71,y);
	vec3 velvet = vec3(.32,.021,.014)*(.66+.26*fold);
	wall = mix(wall,velvet,pleat);
	float rail = abs(fract((UV.x+.124*shift)*9.)-.5);
	wall *= 1.-.29*smoothstep(.801,.839,y)*(1.-smoothstep(.039,.23,rail));
	wall *= 1.-.32*(1.-smoothstep(.004,.037,abs(y-.802)));
	float dusty = 0.06*(sin(x*14.+y*4.)+.64*cos(y*3.-x*7.));
	wall += dusty*vec3(1.,.72,.47);
	float falloff = sin(UV.x*PI)*sin(y*PI);
	ALBEDO = wall*(.83+.24*falloff);
}
