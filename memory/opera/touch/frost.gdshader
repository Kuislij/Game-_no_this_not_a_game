shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D loose_crh : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D loose_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform bool bench = false;
varying vec3 p;
varying vec3 n;
varying vec2 seat;
varying vec2 dim;
varying float blanket;

float hollow(vec2 pos, vec2 scale) {
	vec2 gap = pos/scale;
	return exp(-dot(gap,gap));
}

void vertex() {
	n = normalize(MODEL_NORMAL_MATRIX*NORMAL);
	dim = vec2(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[2].xyz));
	seat = VERTEX.xz*dim;
	blanket = 1.;
	if (bench) {
		// 16 mm of snow over the seat. The sheet tapers to zero at the wiped
		// patches and at the lip. The central support at paw height stays intact.
		dim = vec2(1.86,.652);
		seat = VERTEX.xz;
		float h = textureLod(loose_crh,seat*1.41,.7).b-.55;
		float m = textureLod(loose_crh,vec2(-seat.y,seat.x)*3.57,1.2).b-.54;
		vec2 margin = .5*dim-abs(seat);
		float mark = 1.24*hollow(seat-vec2(.41,.148),vec2(.299,.276));
		mark += 1.16*hollow(seat+vec2(.38,-.146),vec2(.258,.279));
		mark *= smoothstep(.035,.217,abs(seat.x));
		float edge = smoothstep(.0,.033,min(margin.x,margin.y));
		float groove = abs(fract((seat.y+.33)/.11)-.5);
		float gap = smoothstep(.21,.5,groove);
		blanket = smoothstep(.13,.75,.93-mark+.91*h+.63*m);
		float thickness = mix(-.0029,.0152,blanket) - .0028*gap + .005*h;
		float landing = 1.-smoothstep(.15,.256,abs(seat.x));
		blanket = mix(blanket,1.,landing);
		VERTEX.y = mix(-.016 + mix(-.0024, thickness,edge),.0,landing*edge);
	}
	p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

void fragment() {
	vec3 axis = normalize(n);
	vec2 surface = abs(axis.y)>.71 ? p.xz : vec2(p.x-p.z,-p.y);
	vec2 uv = surface*.87+vec2(.19,.317);
	vec3 cover = texture(loose_crh,uv).rgb;
	vec2 grain = 2.*(texture(loose_n,uv).rg-vec2(.579,.581));
	vec3 grit = texture(loose_crh,vec2(-surface.y,surface.x)*1.72).rgb;
	vec2 fine = 2.*(texture(loose_n,vec2(-surface.y,surface.x)*1.72).rg-vec2(.579,.581));
	float drift = (cover.b-.58) + .43*(grit.b-.51) + .33*(grit.r-.54);
	vec2 margin = .5*dim-abs(seat);
	float lip = 1.-smoothstep(.0,.046,min(margin.x,margin.y));
	float pressure = .0;
	float hard = .0;
	if (bench) {
		vec3 plane = normalize(cross(dFdx(p),dFdy(p)));
		axis = mix(axis,plane*sign(plane.y),.69);
		float gap = smoothstep(.32,.5,abs(fract((seat.y+.33)/.11)-.5));
		hard = 1.-smoothstep(.14,.73,blanket);
		pressure = clamp(.13+hard*.64+.37*gap+.22*lip-.53*drift,.0,1.);
	} else {
		pressure = clamp(.41 + .16*sin(p.x*7.36+p.z*.85) - .59*drift,.0,.73);
	}
	vec2 slope = grain*.63 + vec2(-fine.y,fine.x)*.33;
	slope += hard*.6*grain;
	vec3 edge = vec3(sign(seat.x)*(1.-smoothstep(.0,.014,margin.x)),0.,sign(seat.y)*(1.-smoothstep(.0,.012,margin.y)));
	vec3 normal = normalize(axis+vec3(slope.x,0.,-slope.y)+axis.y*edge*.49);
	NORMAL = mat3(VIEW_MATRIX)*normal;
	float powder = .70+.245*cover.r+.149*grit.r+.11*drift;
	ALBEDO = mix(vec3(.91,.947,.985),vec3(.746,.793,.858),pressure)*powder*(1.-.17*hard);
	ROUGHNESS = clamp(.82+.21*(cover.g-.5)-.19*pressure,.48,.96);
	SPECULAR = .26;
}
