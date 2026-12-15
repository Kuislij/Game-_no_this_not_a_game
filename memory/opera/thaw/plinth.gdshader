shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D plinth_rgb : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D plinth_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D plinth_rah : repeat_enable, filter_linear_mipmap_anisotropic;
uniform bool facade_lamps = true;
varying vec3 p;
varying vec3 n;
void vertex() {
	p = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	n = normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment() {
	// The plinth and steps use rectangular slabs. Project along the face,
	// keeping mineral grains at the same scale on risers and treads.
	vec3 axis = normalize(n);
	vec3 w = abs(axis);
	// A fixed face direction on a bevel avoids stretching the map with
	// interpolated surface normals above the treads.
	w = w.y>max(w.x,w.z) ? vec3(0.,1.,0.) : (w.x>w.z ? vec3(1.,0.,0.) : vec3(0.,0.,1.));
	vec2 uv = vec2(p.x*w.z-p.z*w.x+p.x*w.y, -p.y*(1.-w.y)+p.z*w.y)/1.802;
	uv += vec2(.418,.356);
	// The plinth is one quarried block. Keep small tile joints off the
	// decorative gilded panel, and set them in line along the stair treads.
	bool block = p.x > 22.20 && p.x < 23.1 && p.z < .38 && p.z > -.58 && p.y < 1.1;
	float frontage = 1.-smoothstep(8.,12.,abs(p.x));
	if (block) {
		uv = uv * .73 + vec2(.07,.121);
	}
	vec3 rock = texture(plinth_rgb,uv).rgb;
	vec2 grain = texture(plinth_n,uv).rg*2.-1.;
	vec3 rah = texture(plinth_rah,uv).rgb;
	vec3 detail = vec3(grain.x*w.z, grain.y, -grain.x*w.x)*(1.-w.y) + vec3(grain.x,0.,-grain.y)*w.y;
	NORMAL = mat3(VIEW_MATRIX)*normalize(axis + detail*.79);
	float seepage = 1.-smoothstep(.0,.28,p.y);
	float moisture = seepage*clamp(1.23-1.6*rock.r,.0,1.);
	float mineral = dot(rock,vec3(.32,.54,.14));
	vec3 pink = mix(rock,vec3(mineral),.67)*vec3(1.19,1.046,.956);
	ALBEDO = (.79*pink + .085)*(1.-.23*moisture);
	if (facade_lamps) {
		float stairs = frontage*smoothstep(3.71,4.14,p.z);
		float door = exp(-.36*pow(abs(p.x - round(p.x / 4.8)*4.8),2.));
		float snow = smoothstep(.08,.14,mod(p.y+.001,.14));
		float bounce = .37+.11*door+.088*snow;
		EMISSION = ALBEDO*vec3(1.,.77,.57)*stairs*bounce;
	}
	SPECULAR = .42;
	ROUGHNESS = clamp(.51+(rah.r-.5)*.24+(rock.r-.42)*.38-.12*moisture,.29,.76);
	AO = rah.g;
	AO_LIGHT_AFFECT = .54;
}
