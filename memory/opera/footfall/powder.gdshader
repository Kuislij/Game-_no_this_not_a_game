shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, skip_vertex_transform;

varying float intensity;
varying float mist;
varying float twist;

float hash(float n) {
	return fract(sin(n*109.17+17.1)*4358.311);
}

void vertex() {
	float age = 2.*INSTANCE_CUSTOM.x;
	float seed = UV2.x+INSTANCE_CUSTOM.z*53.;
	float a = hash(seed);
	float b = hash(seed+16.3);
	float c = hash(seed+39.2);
	float scale = length(MODEL_MATRIX[0].xyz);
	mist = UV2.y;
	float phase = a*TAU;
	float lifetime = mix(.16+.27*b,1.18+.82*b,mist);
	float s = clamp((age-c*.056)/lifetime,0.,1.);
	float slow = 1.-exp(-3.2*s);
	vec2 dir = vec2(cos(phase),sin(phase));
	vec2 locus = dir*vec2(.048,.116);
	vec2 lateral = dir*mix(.048+.133*c,.055+.126*b,mist)*slow;
	float apex = mix(1.02*lifetime*lifetime,.032+.063*c,mist);
	float loft = mix(4.*s*(1.-s),slow*(1.-.57*s),mist);
	float lift = .004+apex*loft;
	float width = mix(.0022+.0042*c,(.051+.068*a)*(.51+slow),mist);
	vec3 point = vec3(locus.x+lateral.x,lift,locus.y+lateral.y+.018*s);
	vec3 center = (MODELVIEW_MATRIX*vec4(point,1.)).xyz;
	// A light drift across the square in world space, even around turns.
	center += mat3(VIEW_MATRIX)*vec3(.088,.012,-.015)*s*s*mist*scale;
	float d = length(center);
	float fade = (1.-smoothstep(3.,7.,d))*smoothstep(.09,.32,d);
	float pixels = width*scale*abs(PROJECTION_MATRIX[1][1])*VIEWPORT_SIZE.y/max(.1,2.*d);
	float bloom = clamp(1.35/max(pixels,.01),1.,2.8);
	VERTEX = center+vec3((UV-.5)*width*scale*bloom,0.);
	twist = c*TAU+1.6*s;
	float transient = mix(.70,.151,mist)*smoothstep(0.,.08,s)*(1.-smoothstep(.12,1.,s));
	intensity = INSTANCE_CUSTOM.y*transient*fade/(bloom*bloom);
	if (s>=1. || d>7.) VERTEX = center;
}

void fragment() {
	vec2 p = 2.*UV-1.;
	float r = dot(p,p);
	float crystal = 1.-smoothstep(.11,.88,r);
	float billow = exp(-3.9*r)*(1.-smoothstep(.52,1.,r));
	billow *= .81+.13*sin(8.*p.y+twist)*cos(10.*p.x-twist)+.06*sin(21.*p.x+13.*p.y);
	ALBEDO = vec3(.93,.964,1.);
	ALPHA = intensity*mix(crystal,billow,mist);
}
