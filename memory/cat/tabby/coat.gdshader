shader_type spatial;
uniform sampler2D pattern: source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D satin: filter_linear_mipmap_anisotropic, repeat_disable;
uniform mat3 head_axes = mat3(1.);
uniform vec2 gaze;
uniform vec2 blink;
uniform float pupil:hint_range(0.,1.)=.6;
uniform float alertness:hint_range(0.,1.)=.54;

float square(float x) { return x*x; }
float falloff(float x, float r) { return exp(-square(x/r)); }
void fragment() {
	vec3 colour=texture(pattern,UV).rgb;
	vec3 surface=texture(satin,UV).rgb;
	float roughness=surface.b;
	vec2 front=vec2(128.*UV2.x-64.,96.*UV2.y-47.);
	float side=sign(front.x);
	vec2 mm=vec2(abs(front.x)-22.3,front.y+.7);
	float radius=length(vec2(mm.x*.092,(mm.y-.205*mm.x)*.115));
	float aa=clamp(fwidth(mm.x)*.64,.12,1.3);
	// Skin.r is the underside pad mask, g is the bib, b the ear rim.
	float pad = 1.-COLOR.r;
	float bib = 1.-COLOR.g;
	float fur_grazing = pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
	vec3 fibres = texture(satin,UV+vec2(.00024,.00013)).rgb;
	float breakup = clamp((fibres.g-.5)*.24+(surface.r-.5)*.13,-.08,.08);
	colour*=1.+breakup+.095*bib*(.55+breakup);
	colour*=mix(vec3(1.),vec3(1.055,.964,.932),1.-COLOR.b);
	ALBEDO=mix(colour*(1.+.117*fur_grazing),vec3(.39,.133,.097)*(1.+breakup),pad);
	ROUGHNESS=mix(max(.67,roughness+.043),.55,pad);
	SPECULAR=mix(.13,.21,pad);
	RIM=.047*(1.-pad);
	RIM_TINT=.85;
	NORMAL_MAP=vec3(surface.rg,1.);
	NORMAL_MAP_DEPTH=mix(.67,.14,pad)*smoothstep(.96,1.32,radius);
	if (radius<1.38) {
		// Coordinates in the orbital plane survive skinning and bending.
		// The dark strip is the lid in front of the sphere. It never frames
		// the entire eye like a painted outline.
		float x=clamp(mm.x/10.25,-1.,1.);
		float arc=pow(max(.0001,1.-x*x),.68);
		float chord=mm.y-3.26*x+1.23*x*x;
		float close=side>0.?blink.x:blink.y;
		float open=1.-close;
		float top=(mix(3.92,7.73,alertness)-1.16*x)*arc*open-1.6*close*arc;
		float bottom=-(mix(4.58,6.62,alertness)*open+1.6*close)*arc;
		float edge=min(min(top-chord,chord-bottom),10.25-abs(mm.x));
		float opening=smoothstep(-aa,aa,edge)*smoothstep(.0,.09,open);
		float shadow=exp(-max(0.,top-chord)*.35);
		vec3 lid=mix(vec3(.71,.443,.193),vec3(.902,.737,.547),smoothstep(.45,1.25,radius));
		lid*=.96+.04*sin(mm.x*2.+mm.y*.67);
		lid=mix(lid,colour,.33*smoothstep(.57,1.14,radius));
		lid=mix(lid,vec3(.31,.16,.104),falloff(chord-top,.82)*.87);
		lid=mix(lid,vec3(.52,.263,.162),falloff(chord-bottom,.56)*.75);
		lid=mix(lid,vec3(.26,.143,.097),close*falloff(chord-bottom,.48));
		float mask=1.-smoothstep(.842,1.134,radius);
		ALBEDO=mix(colour,lid,mask);
		// Shallow parallax between the curved corneal cap and iris.
		vec3 eye_view=transpose(head_axes)*(mat3(INV_VIEW_MATRIX)*VIEW);
		vec2 parallax=vec2(eye_view.x*side,eye_view.y);
		vec2 p=mm+parallax*1.72-vec2(gaze.x*side-.46,gaze.y+.42);
		float r=length(p);
		float angle=atan(p.y,p.x+.0001);
		float grain=.5+.24*sin(38.*angle+.7*r)+.14*sin(61.*angle+1.6*cos(angle*8.)-.35*r);
		// Moss green at the limbus, warm yellow radial fibres inside.
		vec3 iris=mix(vec3(.754,.658,.337),vec3(.487,.547,.326),smoothstep(3.,7.5,r));
		iris*=.938+.118*grain;
		iris*=1.-.53*shadow;
		iris=mix(iris,vec3(.105,.092,.047),smoothstep(7.23,8.48,r));
		float aperture=length(vec2(p.x*6.86/mix(1.68,5.46,pupil),p.y));
		iris=mix(vec3(.055,.067,.058),iris,smoothstep(5.24-2.*aa,5.95+2.*aa,aperture));
		iris=mix(iris,vec3(.165,.102,.056),smoothstep(8.27,10.3,r));
		vec3 n=vec3(side*(mm.x+1.90),mm.y-1.10,-1.);
		n.z=-sqrt(max(8.,211.7-dot(n.xy,n.xy)));
		vec3 normal=normalize(mat3(VIEW_MATRIX)*head_axes*n);
		vec3 reflection=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,normal);
		// The broad skylight and small glints are reflected in world space.
		// They move across the cornea as the head or the camera turns.
		vec3 sky_dir=normalize(vec3(-.39,.51,-.89));
		float window=falloff(length(reflection-sky_dir),.161);
		float bounce=falloff(length(reflection-normalize(vec3(.32,.43,.83))),.136);
		float sky=smoothstep(.04,.77,reflection.y)*.154;
		vec3 film=vec3(.64,.77,.94)*sky+vec3(.74,.82,.96)*window;
		film+=vec3(.71,.63,.54)*bounce;
		film+=vec3(.48,.52,.56)*falloff(length(reflection-normalize(vec3(-.08,.90,-.43))),.086);
		film+=vec3(.255,.205,.152)*falloff(edge-.37,.22)*smoothstep(.3,1.,bottom-chord+1.2);
		ALBEDO=mix(ALBEDO,iris,opening);
		NORMAL_MAP_DEPTH*=1.-opening;
		NORMAL=normalize(mix(NORMAL,normal,opening));
		ROUGHNESS=mix(max(ROUGHNESS,.68),.236,opening);
		SPECULAR=mix(.14,.28,opening);
		EMISSION=film*opening*(1.-.6*shadow);
		RIM=0.;
	}
}
