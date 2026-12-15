shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

uniform sampler2D sward : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec2 field;
void vertex() {
	field = VERTEX.xz;
}

float rectangle(vec2 p, vec2 half_size) {
	vec2 d = abs(p) - half_size;
	return abs(max(d.x, d.y));
}

float hash(vec2 p) {
	vec3 v = fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
	v += dot(v,v.yzx+33.33);
	return fract((v.x+v.y)*v.z);
}
float soil(vec2 q){
	vec2 i=floor(q), f=fract(q);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
}
void fragment() {
	vec2 p = abs(field);
	vec2 penalty = vec2(p.x, 52.5 - p.y);
	float line = min(p.y, rectangle(p, vec2(34.0,52.5)));
	line = min(line, abs(length(p) - 9.15));
	line = min(line, length(p) - 0.082);
	line = min(line, rectangle(penalty - vec2(0.,8.25), vec2(20.16,8.25)));
	line = min(line, rectangle(penalty - vec2(0.,2.75), vec2(9.16,2.75)));
	line = min(line, length(penalty - vec2(0.,11.0)) - 0.082);
	if (penalty.y > 16.5) {
		line = min(line, abs(length(penalty - vec2(0.,11.0)) - 9.15));
	}
	if (p.x < 34.0 && p.y < 52.5) {
		line = min(line, abs(length(p-vec2(34.0,52.5))-1.0));
	}
	// Directional ryegrass packed at roughly 3 mm per texel. The same
	// physical patch is sampled obliquely for the rolled and worn portions.
	vec4 grass=texture(sward,field/3.05);
	vec4 hummock=texture(sward,(mat2(vec2(.8,.6),vec2(-.6,.8))*field+3.1)/11.64);
	vec4 sod=texture(sward,(field.yx+.033*hummock.ba)/41.8);
	float cut_y=field.y+.017*(grass.g-.5)+.07*(hummock.r-.5);
	float roll=sin((cut_y+52.5)*.53855874);
	float aa=clamp(fwidth(roll),.016,.86);
	float cut=smoothstep(-aa,aa,roll);
	float shear=cos((field.x-34.)*1.4784+.16*(hummock.r-.5));
	vec2 facing=normalize(CAMERA_POSITION_WORLD.xz-vec2(field.x,field.y-87.5)+vec2(.0001));
	vec2 fold=(grass.ba-.5)*.74+(hummock.ba-.5)*.31;
	float blade=dot(fold,facing);
	float density=(grass.r-.5)*.59+(hummock.r-.5)*.285+(sod.r-.5)*.23;
	float patch=(sod.g-.5)*.27+(hummock.g-.5)*.19+(grass.g-.5)*.16;
	float brushed=.5+(cut-.5)*(.55+.42*facing.y)+.076*shear;
	vec3 turf=mix(vec3(.189,.387,.199),vec3(.302,.501,.244),brushed);
	turf+=vec3(.082,.043,-.021)*patch;
	turf*=1.+density+.16*blade+.08*patch+.043*(soil(field*.224)-.5);
	turf+=vec3(.047,.06,.085)*pow(max(.0,.44+blade),3.);
	float penalty_wear=1.-smoothstep(.38,1.96,length(penalty-vec2(0.,11.0)));
	float wear=1.-smoothstep(.54,5.87,length(vec2(p.x*.84,penalty.y*1.62)));
	wear+=.59*penalty_wear+.39*(1.-smoothstep(.4,2.,length(p)));
	float studs=smoothstep(.57,.866,hummock.g*.73+grass.g*.27);
	wear=clamp(wear*(.45+.53*studs-.77*patch)+.07*studs,.0,.87);
	turf=mix(turf,vec3(.491,.404,.239)*(1.+density),wear);
	// Cross-light from the four towers falls off into the run-off strip.
	turf*=1.108-.241*smoothstep(23.,62.,length(p*vec2(1.13,.91)));
	float edge=max(p.x-34.,p.y-52.5);
	turf=mix(turf,vec3(.09,.225,.161)*(1.+density+patch),smoothstep(.5,3.8,edge));
	float fringe=clamp(fwidth(line)*.55,.006,.42);
	float chalk=(1.-smoothstep(.057-fringe,.057+fringe,line+.018*(grass.g-.5)))*min(1.,.165/fringe);
	turf=mix(turf,vec3(.82,.846,.763)*(.956+.41*density+.14*patch),chalk*(1.-.24*wear));
	ALBEDO=OUTPUT_IS_SRGB?turf:pow(turf,vec3(2.2));
}
