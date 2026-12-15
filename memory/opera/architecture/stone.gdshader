shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Baked open-hemisphere fraction at the vertices of each moulding.
// World projections keep the grain in scale on reveals and soffits.
uniform sampler2D lime_cra : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D lime_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D plaster : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 tint : source_color;
uniform bool facade_lamps = true;
uniform bool wing = false;
uniform bool trim = false;
varying vec3 p;
varying vec3 outward;

void vertex() {
	p = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	outward = normalize(MODEL_NORMAL_MATRIX*NORMAL);
}

float pool(vec3 point, vec3 norm, float reach) {
	vec3 v = point-p;
	float r = length(v);
	float mask = 1.-smoothstep(.2,reach,r);
	return mask*mask*(.214+.786*max(0.,dot(norm,v/max(.021,r))))/(.57+.56*r);
}

vec3 bounce(vec3 n) {
	// Fixed sources from the original entrance, sampled at the nearest bay.
	// Below the string course the wing receives the actual local point lights.
	if(wing){
		float s = exp(-1.6*abs(p.z+6.84)-1.78*abs(p.y-4.021));
		return vec3(.34,.155,.05)*s*(.45+.55*abs(n.y));
	}
	float x = clamp(round(p.x/4.8),-2.,2.)*4.8;
	float post = clamp(round(p.x/4.8-.5),-3.,2.)*4.8+2.4;
	float high = pool(vec3(x,14.39,-1.36),n,6.42)*2.07;
	float low = pool(vec3(x,7.36,-1.03),n,5.91)*1.79;
	float light = pool(vec3(sign(p.x)*18.,5.42,1.35),n,10.6)*2.14;
	float shaft = pool(vec3(post,6.55,1.08),n,8.44)*.87;
	float door = pool(vec3(clamp(x,-4.8,4.8),3.88,.97),n,4.43)*1.62;
	float spill = smoothstep(4.33,5.51,p.y)*(1.-smoothstep(14.9,16.3,p.y));
	float portico = 1.-smoothstep(12.94,14.13,abs(p.x));
	float arc = exp(-.266*abs(p.y-11.84));
	float reveal = max(.0,dot(n,normalize(vec3(.58,-.54,.5))));
	float amber = .22+reveal*.78;
	float rake = (portico*(.8+.74*arc)+(1.-portico)*.71)*spill*amber;
	float eaves = smoothstep(17.62,18.55,p.y)*(1.-smoothstep(19.09,19.81,p.y));
	float cove = eaves*(.29+.79*max(.0,-n.y)+.24*max(.0,n.x));
	float soffit = smoothstep(12.61,14.,p.y)*(1.-smoothstep(15.85,17.92,p.y));
	soffit *= portico*(.26+.54*reveal)*(.67+.33*smoothstep(-2.,-.3,p.z));
	float parapet = smoothstep(14.51,16.38,p.y)*(1.-smoothstep(18.64,20.33,p.y));
	float edging = .43+.57*max(.0,dot(n,normalize(vec3(.544,-.439,.496))));
	float edge_lamp = exp(-.22*abs(abs(p.x)-18.))*smoothstep(6.3,11.3,p.y);
	float lobby = (1.-smoothstep(3.21,4.561,p.y))*(1.-smoothstep(5.43,9.11,abs(p.x)));
	float key = (1.-smoothstep(3.67,4.71,p.y))*smoothstep(.0,.68,n.z);
	return vec3(1.07,.708,.422)*(high+light+low) + vec3(1.17,.943,.686)*shaft
			+ vec3(1.05,.924,.782)*door + vec3(.336,.25,.16)*rake
			+ vec3(.742,.515,.341)*cove + vec3(.395,.294,.209)*soffit
			+ vec3(.323,.247,.192)*edging*parapet + vec3(.281,.161,.087)*edging*edge_lamp
			+ vec3(.131,.106,.083)*lobby + vec3(.104,.095,.086)*key;
}

void fragment() {
	vec3 n = normalize(outward);
	vec3 w = pow(abs(n),vec3(3.));
	w /= max(.001,w.x+w.y+w.z);
	vec2 wall = vec2(p.x-p.z,-p.y);
	vec2 flat_uv = p.xz;
	vec2 uv = mix(wall,flat_uv,step(.58,w.y));
	vec3 grain = texture(lime_cra,uv*.934).rgb;
	vec3 broad = texture(plaster,uv*.233+.249).rgb;
	float humidity = texture(lime_cra,wall*vec2(.73,.081)+.14).r;
	vec2 s = texture(lime_n,uv*.934).rg*2.-1.;
	vec3 micro = mix(vec3(s.x*w.z,s.y,-s.x*w.x),vec3(s.x,0.,-s.y),w.y);
	vec3 face = normalize(n+.47*(micro-n*dot(n,micro)));
	NORMAL = mat3(VIEW_MATRIX)*face;
	float shelter = 1.-smoothstep(.0,.48,abs(p.y-(wing ? 3.12 : 4.28)));
	float gutter = 1.-smoothstep(.0,.83,abs(p.y-17.956));
	float ledge = wing ? 1.-smoothstep(.021,.312,abs(p.y-3.385)) : 0.;
	float chalk = 1.-smoothstep(.12,1.64,p.y) + ledge*.87;
	float drip = clamp(1.28-1.42*humidity,.0,1.)*(.22*shelter+.261*gutter+.274*chalk);
	float dry = clamp(.781+.302*broad.r+.366*(grain.r-.527),.6,1.153);
	float cavity = clamp(COLOR.r,trim ? .49 : .846,1.);
	float wear = (1.-cavity)*.09;
	// The remaining channels identify individually quarried blocks. Wet
	// salts around the cornice vary independently of the face's albedo.
	float tone = (1.-step(.25,COLOR.b))*(COLOR.g-.5);
	vec3 finish = mix(tint,vec3(.474,.386,.283),drip+wear);
	finish *= 1.+tone*vec3(.207,.18,.157);
	float salt = ledge*smoothstep(.552,.786,grain.r)*max(.0,n.y+.21);
	finish = mix(finish,vec3(.778,.863,.933),salt*.53);
	float recess = wing ? 1. : mix(.84,1.,smoothstep(-2.87,.17,p.z));
	ALBEDO = finish*dry*recess*(.478+.522*cavity)*(trim ? 1.056 : .933);
	ROUGHNESS = clamp(.791+.318*(grain.g-.51)-.134*drip,.64,.965);
	SPECULAR = .241;
	AO = (.88+.12*grain.b)*(.21+.79*cavity);
	AO_LIGHT_AFFECT = .34;
	if(facade_lamps) EMISSION = ALBEDO*bounce(face)*(.25+.75*cavity);
}
