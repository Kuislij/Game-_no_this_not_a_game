shader_type spatial;
render_mode cull_disabled;

// All patterns use pre-skinning coordinates in metres, shared by every pose and LOD.
uniform sampler2D knit : repeat_enable, filter_linear_mipmap;
uniform sampler2D digits : repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D badge : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform bool embroidered = false;
uniform int team = 0;
uniform int number = 0;
uniform int cut = 0;
varying flat float kind;

const vec3 ORANGE = vec3(.976,.321,.061);
const vec3 BLACK = vec3(.092,.096,.112);
const vec3 WHITE = vec3(.925,.918,.884);
const vec3 GREEN = vec3(.035,.448,.264);
const vec3 BLUE = vec3(.132,.376,.559);

void vertex() {
	kind = floor(UV2.x*32.+.5);
}

float box_mask(vec2 q) {
	vec2 test = step(abs(q-.5),vec2(.5));
	return test.x*test.y;
}

// Local 68:107 patch. Resolve the transparent perimeter at mip levels too.
vec4 applique(vec2 offset, float width) {
	vec2 q = offset*vec2(1.,-68./107.)/width+.5;
	vec4 shield = texture(badge,q);
	shield.a *= box_mask(q);
	if (!OUTPUT_IS_SRGB) shield.rgb = pow(max(shield.rgb,vec3(.00001)),vec3(.4545));
	return shield;
}

float glyph(vec2 q, float value) {
	vec2 cell = vec2(mod(value,5.),floor(value*.2));
	vec2 local = q*.78125+.5;
	return texture(digits,(cell+clamp(local,.0,1.))/vec2(5.,2.)).r*box_mask(local);
}

float transfer(vec2 offset, float height) {
	if (number==0 || team==4) return 0.;
	vec2 q = offset*vec2(2.,-1.)/height;
	float n = float(number);
	if (number<10) return glyph(q,n);
	float gap = number==11 ? .443 : .545;
	float a = glyph(q+vec2(gap,0.),floor(n*.1));
	float b = glyph(q-vec2(gap,0.),mod(n,10.));
	return max(a,b);
}

// Contrast of twin flat-felled seams drops off when the thread is subpixel.
float binding(float seam, float s) {
	float spread = max(fwidth(seam),.0002);
	float edge = 1.-smoothstep(.00045,.00068+spread,abs(abs(seam)-.0018));
	float stitches = mix(.77, .83+.17*cos(s*1963.), 1.-smoothstep(.0003,.0015,fwidth(s)));
	return edge*stitches*(1.-smoothstep(.0012,.0045,spread));
}

vec3 eye(vec2 rest) {
	// Eye-local axes stay with the two eyebones. Older meshes use metric head UVs.
	vec2 xy = (rest.y>1.5 ? rest-vec2(sign(rest.x)*.03028,1.678) : rest)*1000.;
	xy.y += .94;
	float radius = length(xy);
	float aa = max(.18,.39*length(fwidth(xy)));
	float palette = mod(float(number+cut+team),6.);
	vec3 iris = vec3(.393,.249,.116);
	if (team==0 && (number==17 || number==22 || number==27)) iris = vec3(.297,.183,.111);
	else if ((team==0 && number==33) || palette==0.) iris = vec3(.226,.353,.408);
	else if (palette==1.) iris = vec3(.356,.309,.139);
	else if (palette==2.) iris = vec3(.252,.145,.081);
	else if (palette==4.) iris = vec3(.212,.324,.256);
	else if (palette==5.) iris = vec3(.25,.291,.283);
	vec2 spoke = xy/max(.001,radius);
	float fine = 1.-smoothstep(.19,1.63,aa);
	float rays = .14*cos(37.*spoke.x+24.*spoke.y)+.11*sin(53.*spoke.y-2.*radius);
	iris *= (.956-.222*spoke.y+fine*rays);
	float pupil = 1.-smoothstep(2.44-aa,2.50+aa,radius);
	iris = mix(iris,vec3(.029,.031,.038),pupil);
	iris = mix(iris,vec3(.056,.05,.054),smoothstep(5.12-aa,5.61+aa,radius));
	vec3 sclera = vec3(.907,.892,.873)-.131*smoothstep(7.,13.,radius);
	vec3 dye = mix(iris,sclera,smoothstep(5.97-aa,6.08+aa,radius));
	dye *= 1.-.233*smoothstep(.71,4.36,xy.y);
	// A soft bank and its fainter neighbour. Fade both into the eye at midfield.
	float glint = 1.-smoothstep(.43,1.386+aa,length(xy-vec2(-2.21,.416)));
	float spot = 1.-smoothstep(.12,.72+aa,length(xy-vec2(2.84,.36)));
	float coverage = min(1.,1.61/aa);
	return mix(dye,vec3(.968,.979,1.),coverage*(.86*glint+.51*fine*spot));
}

void fragment() {
	vec3 p = vec3(UV,UV2.y-.5);
	vec3 pigment = pow(max(COLOR.rgb,vec3(.00004)),vec3(.4545));
	vec3 dye = pigment;
	bool keeper = team==2 || team==3;
	vec3 shirt = team==0 ? ORANGE : (team==1 ? WHITE : (team==3 ? BLUE : BLACK));
	vec3 shorts = team==1 ? GREEN : vec3(.132,.137,.157);
	vec3 socks = team==0 ? ORANGE : (team==1 ? WHITE : (team==3 ? BLUE : BLACK));
	float rough = .694;
	float fibre = .0;
	float contrast = .0;
	float cc = float(cut%3)-1.;
	float print_mask = .0;
	float seam = .0;
	vec4 crest = vec4(.0);
	vec2 fabric_uv = p.xy;
	float facing = step(.034,p.z);
	if (kind==0.) {
		// Skin, eyebrows, eyes, hair, mouth and boots have painted pigments.
		dye *= mix(vec3(1.148,1.154,1.177),vec3(1.),smoothstep(.38,.754,dye.r));
		rough = .645;
		contrast = .022;
		fibre = .024;
	} else if (kind==1.) {
		rough = .71;
		fibre = .18;
		contrast = .26;
		fabric_uv.x *= 1.8;
	} else if (kind==2. || kind==3.) {
		rough = kind==2. ? .179 : .485;
		if (kind==2.) {
			dye = eye(p.xy);
		} else {
			float enamel = smoothstep(.267,.586,dye.g);
			dye = mix(dye,vec3(.937,.914,.855),.63*enamel);
		}
	} else if (kind==4. || kind==5. || kind==11. || kind==19.) {
		dye *= shirt*(1.+.017*cc);
		rough = .773;
		fibre = .466;
		contrast = .247;
		if (kind==4.) {
			// Turn the baseline around when printing on the back of the torso.
			print_mask = transfer(vec2(-p.x,p.y-1.232),.268)*step(p.z,-.025);
			if (team==1) {
				float line = abs(p.y-1.352-.058*abs(p.x));
				float breadth = .191-.493*max(.0,p.y-1.318);
				float insert = .151+.044*smoothstep(1.134,1.336,p.y);
				float band = (1.-smoothstep(.046,.049,line))*facing*step(abs(p.x),breadth);
				dye = mix(dye,mix(GREEN,ORANGE,smoothstep(.041,.044,line)),band);
				float yoke = min(insert,breadth);
				float piping = 1.-smoothstep(.0012,.0038,abs(abs(p.x)-yoke));
				dye = mix(dye,vec3(.967,.507,.141),piping*facing);
				dye = mix(dye,GREEN,1.-smoothstep(.948,.953,p.y));
			}
			if (embroidered) {
				// The badge lies on the upper thoracic panel, clear of the sleeve weights.
				vec2 local = vec2(.981*(p.x-.088),1.024*(p.y-1.376));
				crest = applique(local,.062);
				crest.a *= facing;
			}
			// Raglan seams, a narrow vented insert under the arm and the hem.
			float side = .142+.138*(p.y-1.23)-abs(p.x);
			float side_end = 1.-smoothstep(1.32,1.386,p.y);
			float vent = smoothstep(-.003,.003,-side)*side_end*(1.-smoothstep(.19,.217,abs(p.x)));
			float sleeve = abs(p.x)-.123-(1.524-p.y)*.483;
			float cap = smoothstep(1.30,1.371,p.y);
			seam = binding(side,p.y)*side_end+binding(sleeve,p.y)*cap;
			seam += binding(p.y-.963,p.x);
			dye *= 1.-.076*vent-.041*cap*smoothstep(-.002,.002,sleeve);
			fabric_uv *= 1.-.27*vent;
		} else if (kind==19.) {
			dye = keeper ? BLACK : pigment*WHITE;
			if (team==1) dye = mix(dye,GREEN,smoothstep(1.487,1.492,p.y));
			fibre = .28;
		} else {
			if (team==1) dye = pigment*GREEN;
			dye *= kind==5. ? .951 : .963;
			rough = .73;
			fabric_uv *= vec2(.64,1.43);
		}
		if (team==2 && kind!=19.) {
			// A narrow silver insert drops from the right collar and arcs above the badge.
			float t = clamp((p.x+.067)/.262,.0,1.);
			float stripe = 1.461+.087*pow(1.-t,4.)-.071*pow(t,5.);
			float edge = max(.0008,.61*fwidth(p.y-stripe));
			float weight = 1.-smoothstep(.007-edge,.007+edge,abs(p.y-stripe));
			weight *= smoothstep(.0,.043,t)*(1.-smoothstep(.96,1.,t));
			dye = mix(dye,vec3(.719,.748,.78),weight*facing);
		}
	} else if (kind==6. || kind==12.) {
		dye *= shorts;
		rough = .742;
		contrast = .252;
		fibre = .395;
		if (kind==12.) {
			dye = team==1 ? mix(GREEN,ORANGE,.893) : mix(dye,WHITE,.365);
		} else {
			print_mask = transfer(vec2(p.x+(team==2 ? .13 : -.13),p.y-.724),.101)*facing;
			if (embroidered && team==0) {
				crest = applique(p.xy-vec2(-.13,.710),.047);
				crest.a *= facing;
			}
			seam = binding(p.y-.648,p.x);
		}
	} else if (kind==7. || kind==13.) {
		dye *= kind==13. && team==1 ? GREEN : socks;
		if (team==1) {
			dye = mix(dye,GREEN*.812,smoothstep(.411,.415,p.y));
			dye = mix(dye,ORANGE,1.-smoothstep(.003,.005,abs(p.y-.346)));
		}
		float visible = 1.-smoothstep(.0007,.0025,fwidth(p.x));
		dye *= 1.+visible*.045*cos(1885.*p.x);
		if (kind==13.) dye *= .93;
		fabric_uv *= vec2(.36,.65);
		rough = .821;
		contrast = .24;
		fibre = .695;
	} else if (kind==14. || kind==15.) {
		dye *= kind==14. ? BLACK : WHITE;
		fibre = .147;
		rough = kind==14. ? .44 : .63;
	} else if (kind==16.) {
		dye *= vec3(.881,.954,.132);
		rough = .78;
		fibre = .442;
		contrast = .186;
	} else if (kind==18.) {
		float rim = max(abs(UV.x-.5),abs(UV.y-.5));
		dye *= mix(vec3(.067,.093,.173),WHITE,smoothstep(.44,.48,rim));
		rough = .76;
		fibre = .38;
		fabric_uv *= .069;
	} else {
		rough = kind==8. ? .367 : (kind==10. ? .75 : .295);
		fibre = kind==10. ? .418 : .058;
		contrast = .072;
		if (kind==17. && cut%3==2) dye *= vec3(1.,.693,.22);
	}
	vec4 swatch = texture(knit,fabric_uv/.128)-vec4(.50,.50,.40,.34);
	vec3 ink = team==0 ? (kind==4. ? BLACK : vec3(.983,.447,.113)) : (team==1 && kind==4. ? GREEN : WHITE);
	if (team==2 && kind==6.) ink = vec3(.983,.447,.113);
	dye = mix(dye,ink,print_mask);
	dye = mix(dye,crest.rgb,crest.a);
	fibre *= 1.-.78*print_mask;
	rough = mix(mix(rough,.425,print_mask),.721,crest.a);
	dye *= 1.+swatch.a*contrast-.139*seam;
	NORMAL_MAP = vec3(.5+swatch.rg*fibre,1.);
	ALBEDO = OUTPUT_IS_SRGB ? dye : pow(max(dye,vec3(0.)),vec3(2.2));
	ROUGHNESS = clamp(rough+swatch.b*fibre*.45,.14,.95);
	SPECULAR = .215;
}

void light() {
	vec3 irradiance = ATTENUATION*LIGHT_COLOR/PI;
	float incidence = dot(NORMAL,LIGHT);
	float facing = max(incidence,.0);
	float half_angle = max(.0,dot(NORMAL,normalize(LIGHT+VIEW)));
	float response = .911*facing;
	float highlight = mix(.097,.021,ROUGHNESS);
	if (kind==0.) {
		// Broad terminator for skin with a small warm contribution from the far side.
		response = .388*(incidence+sqrt(incidence*incidence+.154));
		irradiance *= mix(vec3(1.17,.922,.884),vec3(1.),smoothstep(-.4,.51,incidence));
		highlight = .041;
	} else if (kind==2.) {
		highlight = .184;
		response = .44*(incidence+sqrt(incidence*incidence+.092));
	} else if (kind==3.) {
		response = .39*(incidence+sqrt(incidence*incidence+.229));
		highlight = .079;
	} else if (kind==1.) {
		highlight = .037;
	} else if (kind>=4. && !(kind>=8. && kind<=10.) && kind!=17.) {
		response = .802*facing+.055*abs(incidence)+.009;
		highlight *= (kind==6. || kind==12.) ? .091 : .244;
	}
	DIFFUSE_LIGHT += irradiance*response;
	float gloss = mix(175.,5.,sqrt(ROUGHNESS));
	SPECULAR_LIGHT += irradiance*highlight*pow(half_angle,gloss)*facing;
}
