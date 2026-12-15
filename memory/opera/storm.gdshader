shader_type spatial;
// Depth in metres along the camera ray, OpenGL Compatibility. Stop all scattering
// at the first opaque surface. Never read or blur the colour buffer.
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, fog_disabled, shadows_disabled;
uniform sampler2D depth_map : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D field : repeat_enable, filter_linear_mipmap;
uniform float wind;
uniform float gust;
uniform float reveal;
uniform float entry;

void vertex() { POSITION=vec4(VERTEX.xy,1.,1.); }

// Light scattered towards the viewer by the visible chord of a lantern's halo.
// Extinction applies along that chord rather than at the far wall behind it.
float lantern(vec3 light, vec3 ray, float wall, float radius, float extinction) {
	float t=dot(light,ray);
	float s=clamp(t,0.,wall);
	vec3 offset=(light-ray*s)/radius;
	float ds=dot(offset,offset);
	float clip=smoothstep(-.4,.74,t)*(1.-smoothstep(wall,wall+radius*.59,t));
	float falloff=exp(-1.75*ds)/(1.+ds*6.4);
	return clip*falloff*exp(-extinction*max(0.,s-3.));
}

// The wind crosses the courtyard from left to right. The long axis of the
// billows is horizontal. Density and eddy age are fixed in the world.
vec2 pocket(vec3 p) {
	vec2 advect=vec2(p.x-.327*p.z-wind*.76,p.z+.327*p.x);
	vec2 uv=advect*vec2(.042,.087)+p.y*vec2(.026,.145);
	float macro=textureLod(field,uv*.72,1.3).r;
	float fine=textureLod(field,uv*1.77+vec2(-.021*wind,.22*macro+.049*p.y),.7).r;
	float fold=smoothstep(.22,.82,.59*macro+.49*fine);
	float low=1.-smoothstep(.0,.48+1.32*macro,p.y);
	// The colonnade, poster cases and the return of the north wall are sheltered.
	float open=max(smoothstep(21.86,25.25,p.x),smoothstep(.72,4.52,p.z));
	float air=mix(.28,1.,open);
	return vec2(air*fold,air*low*fold);
}
// Integrate blowing snow between the eye and the first visible surface.
// A finite interval replaces intersecting translucent planes at the shoes.
// Each sample represents an oblique segment of a plume, fading at both ends.
vec4 ground(vec3 cam,vec3 ray,float distance_m) {
	if(ray.y>=-.008 || cam.y>4.1 || distance_m<1.38)return vec4(0.);
	vec4 result=vec4(0.);
	for(int i=0;i<3;i++) {
		float layer=float(i)*.5;
		float y=.028+.054*layer+.131*layer*layer;
		float at=(cam.y-y)/(-ray.y);
		float edge=smoothstep(.017,.218+.194*layer,distance_m-at);
		float fade=smoothstep(1.37,3.33,at)*(1.-smoothstep(10.,17.,at));
		if(edge*fade<.001)continue;
		vec2 p=cam.xz+ray.xz*at;
		vec2 axes=vec2(dot(p,vec2(.951,-.309)),dot(p,vec2(.309,.951)));
		float lee=max(smoothstep(21.86,24.3,p.x),smoothstep(.72,4.52,p.y));
		vec2 uv=(axes-vec2(wind*.968,0.))*vec2(.073,.317);
		float curl=textureLod(field,uv*.69+vec2(.016*wind,.021*wind),1.2).r;
		uv.y+=.21*(curl-.5)+.028*layer;
		float roll=textureLod(field,uv+vec2(.066*layer,.0),.7).r;
		float grit=textureLod(field,uv*vec2(2.84,3.8)-vec2(.026*wind,.035*wind),.7).r;
		float powder=smoothstep(.384+.082*layer,.76,.26*curl+.57*roll+.24*grit);
		float band=exp(-layer*1.35)*mix(.36,1.22,smoothstep(.25,.68,grit));
		float mist=powder*band*edge*fade*(.22+.78*lee);
		float under=min(distance(p,vec2(21.22,4.726)),distance(p,vec2(18.91,11.44)));
		under=min(under,distance(p,vec2(25.47,4.1)));
		vec3 ice=mix(vec3(.348,.463,.651),vec3(.686,.783,.887),curl);
		ice=mix(ice,vec3(.91,.721,.52),.68*(1.-smoothstep(1.,4.67,under)));
		result+=vec4(ice,1.)*mist;
	}
	return result*(.054+.568*gust*gust);
}

void fragment() {
	float depth=textureLod(depth_map,SCREEN_UV,0.).x;
	vec4 look=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,depth*2.-1.,1.);
	vec3 cam=INV_VIEW_MATRIX[3].xyz;
	vec3 delta=mat3(INV_VIEW_MATRIX)*(look.xyz/look.w);
	float d=length(delta);
	vec3 ray=delta/d;
	float span=1.+1.78*reveal;
	float g=gust*(1.-.23*reveal);
	float range=d/span;
	vec2 air=vec2(0.);
	for(int i=0;i<4;i++) {
		float at=2.3+float(i)*(1.77+.52*float(i));
		vec3 p=cam+ray*(at*span);
		float chord=smoothstep(at*.68,at*1.13,range);
		air+=chord*pocket(p);
	}
	float height=1.-smoothstep(4.,15.,cam.y+ray.y*min(11.,d));
	float path=max(0.,min(17.,range)-3.);
	float volume=(.17+.83*height)*smoothstep(1.7,10.,range);
	float density=volume*path*(.005+.117*g*g);
	// The cold horizon continues beyond the playable pavement. Mix the last
	// metres of the sight line into the same air as the night sky.
	float horizon=smoothstep(15.,29.,range)*(1.-smoothstep(.0,.195,abs(ray.y)));
	density+=horizon*.97;
	// Snow thrown across the square as the white park dissolves. Keep the
	// warm openings visible first. The moving front clears before the tilt.
	float squall=entry*smoothstep(1.7,8.,range)*(.55+air.x*.35);
	float tau=density+squall+(.033+.31*g)*air.x+(.086+.24*g)*air.y;
	float absorbed=1.-exp(-tau);
	float ext=(.013+.23*g*g)/span;
	float lamp=lantern(vec3(18.91,3.8,11.44)-cam,ray,d,4.17,ext)
		+lantern(vec3(25.47,3.8,4.1)-cam,ray,d,4.31,ext)
		+lantern(vec3(26.63,3.8,-7.33)-cam,ray,d,4.38,ext)
		+lantern(vec3(21.22,2.4,4.726)-cam,ray,d,2.45,ext)*.47
		+lantern(vec3(22.11,4.9,-6.76)-cam,ray,d,2.38,ext)*.56;
	for(int i=0;i<4;i++){
		float lx=(i<2?-1.:1.)*((i%2)==0?9.04:16.86);
		lamp+=lantern(vec3(lx,4.68,4.37)-cam,ray,d,4.07,ext);
	}
	float powder=clamp(.19*air.x+.31*air.y,0.,1.);
	vec3 ice=mix(vec3(.18,.265,.393),vec3(.39,.515,.662),powder);
	ice=mix(ice,vec3(.24,.275,.354),smoothstep(.26,.9,ray.y));
	// The last two street lights must not stay bright after the trees disappear.
	lamp+=.58*lantern(vec3(26.76,3.81,-18.48)-cam,ray,d,2.77,ext);
	lamp+=.49*lantern(vec3(26.75,3.81,-29.65)-cam,ray,d,2.37,ext);
	float halo=min(.62,lamp*(.75+.47*g+.48*powder));
	vec3 amber=mix(vec3(1.,.51,.18),vec3(1.,.69,.353),powder);
	vec4 spindrift=ground(cam,ray,d);
	float low=1.-exp(-spindrift.a);
	vec3 fog=ice*absorbed*(1.-halo)+amber*halo;
	ALPHA=mix(absorbed+halo*(1.-absorbed),1.,low);
	ALBEDO=mix(fog,spindrift.rgb/max(.001,spindrift.a),low)/max(ALPHA,.001);
}
