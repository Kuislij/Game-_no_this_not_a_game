shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

// One cylindrical card per seat. Rows are gestures, columns are clothing colours.
// The 8x8 atlas is baked by Cycles from the actual near-row meshes.
uniform sampler2D terraces : source_color, repeat_disable, filter_linear_mipmap;
uniform float story_time;
uniform float cheer = -1.;
varying flat vec2 cell;
varying flat vec4 motion;
varying flat vec4 pigment;
varying flat vec4 ambient;

void vertex() {
	vec3 pos = MODEL_MATRIX[3].xyz;
	vec3 face = normalize(vec3(INV_VIEW_MATRIX[3].xz-pos.xz,.0).xzy);
	vec3 tangent = cross(vec3(0.,1.,0.),face);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(tangent,0.), vec4(0.,1.,0.,0.), vec4(face,0.), MODEL_MATRIX[3]);
	float id = INSTANCE_CUSTOM.x;
	float sector = INSTANCE_CUSTOM.y;
	float look = INSTANCE_CUSTOM.z;
	float hue = INSTANCE_CUSTOM.w;
	float t = story_time*(3.46+1.83*look)+37.*id;
	float pulse = cheer-8.51-5.74*sector-.17*id;
	float wave = smoothstep(-.97,.0,pulse)*(1.-smoothstep(.0,1.31,pulse));
	float stand = smoothstep(.0,.56,cheer-2.35-.675*id-.36*sector);
	float row = floor(8.*fract(id*29.12+look*5.31));
	float col = hue<.546 ? floor(hue*7.32) : floor(4.+(hue-.546)*8.808);
	cell = vec2(min(7.,col),row);

	// Knee bend, a delayed rise at the whistle and a Mexican wave around the bowl.
	float sit = (1.-step(1.5,row))*(1.-wave)*(1.-.94*stand);
	float lean = sin(.54*t);
	float sway = sin(.91*t+look*6.);
	float raise = sin(t);
	VERTEX.y *= .926+.125*id+.014*raise-.196*sit+.018*stand;
	if (VERTEX.y>0.) {
		VERTEX.y += wave*.209;
		VERTEX.x += .093*lean+.086*(look-.5);
	}
	VERTEX.x *= (1.041+.078*fract(look*19.))*(step(.5,id)*2.-1.);
	motion = vec4(sway,raise,sin(1.87*t),wave);

	// The same banks of lamps illuminate a run of seats. Small local differences
	// remain stable as the camera moves, avoiding a twinkle in the far tiers.
	float pool = .5+.5*cos(.245*pos.x+.153*pos.z-.041*pos.y);
	float intensity = (.64+.323*fract(17.23*look)+.176*wave)*(.77+pool*.23);
	float haze = smoothstep(31.,156.,distance(INV_VIEW_MATRIX[3].xyz,pos));
	float flash = step(.993,look)*smoothstep(.994,1.,sin(t*1.6));
	vec3 night = vec3(.022,.032,.048)+vec3(.023,.026,.032)*haze;
	ambient = vec4(mix(night,vec3(.079,.042,.024),stand*pool*.68),flash);
	pigment = vec4(intensity*vec3(1.+.117*(id-.5),1.+.191*(look-.5),.89+.232*look),haze);
}

void fragment() {
	vec2 p = UV;
	float row = cell.y;
	float top = 1.-smoothstep(.064,.446,p.y);
	float arm = smoothstep(.022,.286,abs(p.x-.5))*top;
	if (row==3. || row==7.) {
		float grip = 1.-smoothstep(.03,.13,abs(p.y-(row==3. ? .129 : .419)));
		p.y += grip*(motion.x*.046*(p.x-.5)+motion.y*.009);
	} else if (row==1. || row==5.) {
		float clap = 1.-smoothstep(.02,.13,abs(p.y-(row==1. ? .338 : .227)));
		p.x += (p.x-.5)*clap*(motion.z*.236);
	} else {
		p.x += arm*.035*motion.x;
		p.y += arm*(motion.y*.024+motion.w*.015);
	}
	p.x = (p.x-.5)*.906+.5;
	vec2 loc = clamp(p,vec2(.015,.006),vec2(.985,.994));
	vec4 figure = texture(terraces,(cell+loc)*.125,-.33);
	if (figure.a<.405) discard;
	vec3 dye = figure.rgb*pigment.rgb;
	dye *= .69+.31*smoothstep(.19,.62,1.-p.y);
	dye += ambient.rgb;
	dye += vec3(ambient.w)*(1.-smoothstep(.025,.079,length(p-vec2(.49,.301))));
	ALBEDO = OUTPUT_IS_SRGB ? dye : pow(max(dye,vec3(.0)),vec3(2.2));
}
