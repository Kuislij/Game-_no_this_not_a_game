shader_type spatial;
render_mode cull_disabled, diffuse_burley;

uniform vec3 neck;
uniform vec3 across;
uniform vec3 back;
uniform vec3 left_lug;
uniform vec3 right_lug;
uniform vec3 down;
uniform float thickness = 1.;
varying float strap_part;

void vertex() {
	// UVs are the coordinates of a fixed tube mesh. Bend it in the vertex
	// shader to avoid a new CPU mesh allocation on every animation tick.
	float t = UV.x;
	float u = UV.y * TAU;
	strap_part = UV2.x;
	vec3 center;
	vec3 along;
	vec3 width;
	float half_width;
	float radius;
	if (strap_part < .5) {
		float phi = t * TAU;
		center = neck + across * cos(phi) + back * sin(phi);
		along = normalize(back*cos(phi) - across*sin(phi));
		width = normalize(cross(across,back));
		half_width = .0042;
		radius = .0019;
	} else {
		float side = strap_part > 1.5 ? 1. : -1.;
		vec3 lateral = across*side;
		vec3 a = neck + lateral*.938 - back*.347;
		vec3 d = side < 0. ? left_lug : right_lug;
		float span = length(a-d);
		vec3 b = a + down*(span*.34) + lateral*.081 - back*.122;
		vec3 c = mix(d,a,.248) + lateral*.067 - back*.083;
		vec3 e = mix(a,b,t);
		vec3 f = mix(b,c,t);
		vec3 g = mix(c,d,t);
		vec3 h = mix(e,f,t);
		vec3 i = mix(f,g,t);
		center = mix(h,i,t);
		along = normalize(i-h);
		width = normalize(cross(along,across));
		float sleeve = 1. - smoothstep(.074,.10,min(t,1.-t));
		radius = mix(.00213,.00259,sleeve);
		half_width = radius;
	}
	vec3 normal = normalize(cross(along,width));
	vec3 rise = width*cos(u);
	vec3 rim = normal*sin(u);
	VERTEX = center + (rise*half_width+rim*radius)*thickness;
	NORMAL = normalize(rise*radius + rim*half_width);
}

void fragment() {
	// Oiled leather at the neck, spun linen on each descending cord.
	float u = UV.y * TAU;
	float t = UV.x;
	float edge = smoothstep(.64,.99,abs(cos(u)));
	float braid = .5+.5*cos(u*3.0 - t*TAU*23.);
	float seam = smoothstep(.54,.91,cos(t*TAU*59.));
	float rivet = 0.;
	vec3 dyed;
	if (strap_part < .5) {
		dyed = mix(vec3(.18,.073,.042),vec3(.39,.162,.062),edge);
		float stitch = (1.-smoothstep(.035,.135,abs(abs(cos(u))-.67)))*seam;
		dyed += stitch*vec3(.36,.25,.13);
	} else {
		dyed = mix(vec3(.14,.058,.032),vec3(.44,.221,.093),braid);
		float end = min(t,1.-t);
		rivet = 1.-smoothstep(.067,.084,end);
		dyed = mix(dyed,vec3(.68,.419,.171)*(.86+.14*cos(end*TAU*51.)),rivet);
	}
	ALBEDO = OUTPUT_IS_SRGB ? dyed : pow(dyed,vec3(2.2));
	ROUGHNESS = mix(.71,.32,rivet);
	METALLIC = rivet*.53;
	EMISSION = ALBEDO*(.07+.10*rivet);
}
