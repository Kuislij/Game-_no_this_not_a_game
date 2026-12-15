shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
uniform float cheer = -1.;
varying vec3 tint;
varying vec3 panel;
varying float stripe;
varying float tier;
varying float sweep;
varying float pane;

// Painted aluminium mullions, brushed rails, cast concrete and office windows.
// Glazing uses one opaque reflection layer with individual lighting per suite.
void vertex(){
	vec3 p = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	vec3 normal = normalize(MODEL_NORMAL_MATRIX*NORMAL);
	vec3 view = normalize(CAMERA_POSITION_WORLD-p);
	vec3 base = pow(max(COLOR.rgb,vec3(.00016)),vec3(.464));
	float group = round(UV.x*8.);
	float az = atan(p.x,p.z+87.5);
	float wave = smoothstep(5.8,11.8,cheer+1.23*sin(az*3.));
	float bay = .5+.5*cos(az*17.);
	float facing = max(.0,dot(normal,view));
	float sky = max(.0,dot(normal,normalize(vec3(.41,.8,-.52))));
	float variation = INSTANCE_CUSTOM.r;
	float warm = smoothstep(.57,.84,variation);
	vec3 colour;
	panel = VERTEX;
	stripe = INSTANCE_CUSTOM.g;
	tier = INSTANCE_CUSTOM.b;
	pane = step(5.5,group);
	sweep = wave;
	if(group==3.){
		colour = base*(.84+.221*variation);
	} else if(group==4.){
		colour = mix(vec3(.216,.306,.441),vec3(.829,.536,.318),warm);
		colour *= .766+.42*bay;
		colour += vec3(.132,.156,.181)*pow(1.-facing,3.);
	} else if(group==5.){
		colour = base*mix(.17,1.,warm);
	} else {
		colour = base*(.49+.41*sky+.146*facing)*(.86+.21*bay);
		colour += vec3(.049,.064,.095)*step(.5,group)*facing;
		colour += vec3(.12,.053,.019)*wave*bay;
	}
	colour *= .186+.814*UV.y;
	tint = colour;
}
void fragment(){
	vec3 colour = tint;
	if(pane>.5){
		// Dark end bays frame the existing stadium lettering. The score is a
		// separate viewport, left completely independent of this fascia.
		float x = panel.x/2.5+.5;
		float y = clamp(-panel.y+.017,.0,1.);
		float angle = (fract((stripe+x*.125)*8.+.394*y));
		float bevel = 1.-smoothstep(.0,.037,min(x,1.-x));
		float blade = smoothstep(.12,.3,angle)*(1.-smoothstep(.43,.88,angle));
		float gate = smoothstep(.681,.871,stripe);
		float shine = 1.-smoothstep(.021,.126,abs(.74-y));
		vec3 amber = mix(vec3(.761,.195,.067),vec3(.98,.358,.097),blade*.49+.36*(1.-y));
		vec3 ink = mix(vec3(.082,.102,.159),vec3(.186,.25,.32),blade*.635+.22);
		float dark = gate;
		if(tier>.25 && tier<.75) dark = .719+.251*stripe;
		colour = mix(amber,ink,dark);
		colour *= 1.-.19*bevel-.17*smoothstep(.72,.91,y);
		colour += vec3(.157,.092,.032)*shine*(.5+.5*sweep);
	}
	ALBEDO = OUTPUT_IS_SRGB ? colour : pow(max(colour,vec3(.0)),vec3(2.2));
}
