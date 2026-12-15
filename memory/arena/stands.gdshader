shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

uniform float story_time;
uniform float cheer = -1.;
varying vec4 person;
varying vec4 gestures;
varying vec3 coat;
varying vec3 skin;
varying vec3 ambient;
varying float haze;

void vertex() {
	// Цилиндрические спрайты сохраняют ширину фигур в углах чаши.
	vec3 face = normalize(vec3(INV_VIEW_MATRIX[3].xz - MODEL_MATRIX[3].xz, 0.).xzy);
	vec3 tangent = cross(vec3(0.,1.,0.), face);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(tangent,0.), vec4(0.,1.,0.,0.), vec4(face,0.), MODEL_MATRIX[3]);
	float id = INSTANCE_CUSTOM.x;
	float look = INSTANCE_CUSTOM.z;
	float t = story_time * (3.45+1.91*look) + 37. * id;
	float pulse = cheer - 4.9 - 6.*INSTANCE_CUSTOM.y - id*.18;
	float wave = smoothstep(-1.,0.,pulse) * (1.-smoothstep(.0,1.3,pulse));
	float raise = .5 * sin(t) + .5;
	// Общая волна, частные движения рук и головы, сидящие зрители.
	float body = clamp(VERTEX.y,0.,1.);
	float sit = step(.87,look) * (1.-wave);
	VERTEX.y *= .91 + .14 * id + .045*raise + wave*.14;
	VERTEX.y -= .39 * sit * body;
	VERTEX.x += body * (.065*sin(.57*t) + .11*(look-.5));
	float style = fract(id*29.12 + look*5.31);
	float scarf = step(.79,style);
	float lift = clamp(.13*raise + .82*scarf + wave + .82*step(.61,style),0.,1.);
	float flash = step(.986, look) * smoothstep(.994,1.,sin(t*1.6));
	person = vec4(id,look,style,flash);
	gestures = vec4(lift, sin(t*.63), sin(t*.85+3.*id), scarf);
	float hue = INSTANCE_CUSTOM.w;
	vec3 ink = vec3(.115,.13,.155);
	vec3 orange = vec3(.95,.34,.075);
	vec3 top = hue>.915 ? vec3(.91,.889,.85) : hue>.54 ? orange : hue>.42 ? vec3(.44,.16,.075) : hue>.31 ? vec3(.24,.265,.29) : ink;
	float lit = .41 + .326*fract(17.23*look) + .132*wave;
	vec3 loc = MODEL_MATRIX[3].xyz;
	float pool = .5+.5*cos(.245*loc.x+.153*loc.z-.041*loc.y);
	lit *= .82 + pool*.18;
	vec3 night = vec3(.034,.046,.069);
	float just_rose = smoothstep(-1.,1.,pulse);
	ambient = mix(night,vec3(.115,.058,.031), just_rose*pool*.81);
	haze = smoothstep(31.,156.,distance(INV_VIEW_MATRIX[3].xyz,loc));
	coat = lit * top;
	skin = lit * mix(vec3(.54,.36,.25), vec3(.985,.81,.65), fract(look*6.28));
}

float line(vec2 p, vec2 a, vec2 b){
	vec2 ab = b-a;
	return length(p-a-ab*clamp(dot(p-a,ab)/dot(ab,ab),0.,1.));
}
void fragment() {
	vec2 p = vec2((UV.x-.5)*.92, (1.-UV.y)*2.24);
	float x = abs(p.x);
	float s = sign(p.x);
	float style = person.z;
	float lift = gestures.x;
	float hand = p.x<0. ? gestures.z : gestures.y;
	float scarf = gestures.w;
	vec3 tint = vec3(0.);
	vec3 deep = vec3(.044,.045,.055);
	vec3 orange = vec3(.658,.247,.065);
	vec3 dark = vec3(.091,.10,.118);
	bool fill = false;
	float w = .158+.039*person.y;
	// Плечи, складки, борта курток, воротники.
	if (p.y<.85 && abs(x-.094) < .079) { tint = dark*.74; fill = true; }
	float shoulder = length(vec2(max(0.,x-w+.081),max(0.,p.y-1.304)));
	if (x<w && shoulder<.09 && p.y>.738) {
		tint = coat*(.42+.69*smoothstep(.72,1.33,p.y))*(1.-.39*pow(x/w,3.));
		if (x<.009 || abs(p.y-1.32+.56*x)<.014) tint *= .69;
		if (person.x>.76 && x>.083 && x<.126) tint = dark;
		if (person.x<.18 && p.y>1.04 && p.y<1.12) tint = dark;
		fill = true;
	}
	if ((p.y>1.24 && p.y<1.37 && x<.15 || x>.07 && x<.12 && p.y>.95 && p.y<1.28) && style<.43) {
		tint = fract(p.y*9.)>.46 ? orange*.84 : dark;
		fill = true;
	}
	vec2 h = (p-vec2(.043*gestures.y,1.495)) / vec2(.096,.134);
	if (dot(h,h)<1.) {
		tint = skin*(.91-.31*h.x*h.x+.11*h.y);
		if (abs(h.y-.05)<.12 && abs(h.x)>.17) tint *= .44;
		if (abs(h.y+.52)<.079 && abs(h.x)<.38) tint *= .42;
		if (h.y>.56-.41*h.x*h.x) tint = person.x>.69 ? orange : person.x<.16 ? skin*.68 : deep;
		if (h.y>.46-.21*h.x*h.x && h.y<.57) tint = dark;
		fill = true;
	}
	// Половина рук опущена либо аплодирует, у соседей различаются фазы.
	vec2 q = vec2(x,p.y);
	vec2 wrist = mix(vec2(style<.36 ? .24 : .095+.069*hand,style<.36 ? .80 : 1.15+.09*hand), vec2(.28+.081*hand,1.829+.066*hand), lift);
	wrist = mix(wrist,vec2(.31,1.73+.16*lift+.052*gestures.y*s),scarf);
	vec2 elbow = mix(vec2(.26,.996),vec2(.294+.045*hand,1.524),lift);
	float upper = line(q,vec2(.14,1.283),elbow);
	float lower = line(q,elbow,wrist);
	if (upper<.069 || lower<.048) {
		tint = upper<.069 ? coat*(1.-6.0*upper) : (person.y>.61 ? skin : coat)*(1.-6.5*lower);
		fill = true;
	}
	if (scarf>.5 && x<.445 && abs(p.y-(1.73+.16*lift+.17*gestures.y*p.x)-.24*(x*x-.1)) < .046){
		tint = x<.269 || x>.36 && x<.39 ? orange*.82 : dark;
		if (x<.175 && fract(x*35.)>.48) tint = vec3(.616,.511,.372);
		fill = true;
	}
	if (length(q-wrist)<.048) { tint = skin; fill = true; }
	if (!fill) discard;
	vec3 base = mix(tint,coat,haze*.205)+ambient+vec3(person.w)*step(1.33,p.y);
	ALBEDO = OUTPUT_IS_SRGB ? base : pow(max(base,vec3(0.)),vec3(2.2));
}
