shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;

// Poly Haven CC0, Amal Kumar. art/patina/castings.py packs these two scans.
// https://polyhaven.com/a/cast_iron_sheet   https://polyhaven.com/a/rusty_iron
uniform sampler2D relief : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grain : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 tint : source_color;
uniform float metal;
uniform float gilt;
uniform float roof;

varying vec3 world;
varying vec3 axis;
varying vec2 cast_info;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	axis = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	// Artist data in Foundry.rg is hemisphere access and convexity.
	// An unbaked object defaults to an open, gently curved surface.
	cast_info = COLOR.b < .82 ? COLOR.rg : vec2(.82,.43);
}

float glint(vec3 r, vec3 delta, float exponent) {
	float d = max(.08,dot(delta,delta));
	return pow(max(0.,dot(r,delta*inversesqrt(d))),exponent)/(1.+.167*d);
}

void fragment() {
	vec3 n=normalize(axis);
	vec3 w=abs(n);
	w=w*w*w*w;
	w/=max(.001,w.x+w.y+w.z);
	// Horizontal faces hold meltwater. On upright pieces the vertical scan
	// axis follows gravity, including around the four sides of the kiosk.
	vec2 side=vec2(-world.z,-world.y)*1.48;
	vec2 top_uv=world.xz*1.48+vec2(.129,.701);
	vec2 front=vec2(world.x,-world.y)*1.48;
	vec4 scan=texture(relief,side)*w.x+texture(relief,top_uv)*w.y+texture(relief,front)*w.z;
	vec2 sx=texture(grain,side).rg*2.-1.;
	vec2 sy=texture(grain,top_uv).rg*2.-1.;
	vec2 sz=texture(grain,front).rg*2.-1.;
	vec3 d=w.x*vec3(0.,sx.y,-sx.x)+w.y*vec3(sy.x,0.,-sy.y)+w.z*vec3(sz.x,sz.y,0.);
	float access=cast_info.x;
	float shelter=1.-access;
	float rim=smoothstep(.22,.91,cast_info.y)*smoothstep(.17,.88,access);
	float splash=1.-smoothstep(.012,.316,world.y-.11*(scan.a-.43));
	float stain=smoothstep(.39,.89,scan.a);
	float acid=scan.g+.23*shelter+.148*stain+.155*splash-.22*rim+.17*roof;
	float oxide=smoothstep(.48,1.,acid);
	float wear=rim*(1.-oxide)*(.47+.53*smoothstep(.27,.65,scan.r));
	float wet=clamp(.24*splash+.36*stain+.49*max(0.,n.y)+.11*roof,0.,1.);
	float pits=(.43+.46*oxide+.12*metal)*(1.-.49*wear-.18*wet);
	n=normalize(n+pits*(d-n*dot(n,d)));
	NORMAL=mat3(VIEW_MATRIX)*n;

	vec3 rust=vec3(.316,.184,.107);
	vec3 verdigris=mix(vec3(.149,.278,.244),vec3(.344,.492,.417),scan.a);
	vec3 exposed=mix(vec3(.439,.452,.435),vec3(.878,.664,.415),metal);
	vec3 base=mix(tint,exposed,wear*(.33+.13*roof));
	vec3 oxide_colour=mix(rust,verdigris,metal);
	base=mix(base,oxide_colour,oxide*(.68-.24*gilt));
	base*=(.73+.54*scan.r)*(1.-.18*wet-.096*splash);
	float shadow=.57+.43*access;
	float conductor=mix(.055+.48*wear,.859+.094*wear,metal)*(1.-oxide*.91);
	float rough=clamp(.476+.34*(scan.b-.5)+.195*oxide+.073*shelter-.103*metal-.046*gilt-.113*wet-.094*wear,.225,.83);
	ALBEDO=base*(.81+.19*access);
	AO=shadow;
	AO_LIGHT_AFFECT=.38;
	ROUGHNESS=rough;
	METALLIC=conductor;
	SPECULAR=.405;

	// Compatibility reflection approximation. A snowy horizon, dark tree
	// line and two real local sources, all evaluated in the reflection ray.
	vec3 view=normalize(CAMERA_POSITION_WORLD-world);
	vec3 r=reflect(-view,n);
	float grazing=pow(1.-clamp(dot(view,n),0.,1.),4.);
	float sky=smoothstep(.031,.37,r.y);
	float snow=1.-smoothstep(-.59,-.106,r.y);
	float window=smoothstep(-.14,.91,-r.x)*smoothstep(-.12,.14,r.y)*(1.-smoothstep(.54,.91,r.y));
	float sharp=mix(84.,7.,rough);
	float light=.62*glint(r,vec3(21.28,2.284,4.76)-world,sharp);
	light+=.74*glint(r,vec3(25.47,3.8,4.1)-world,sharp);
	vec3 env=vec3(.064,.082,.107)+vec3(.125,.184,.259)*sky+vec3(.225,.278,.325)*snow;
	env+=vec3(.282,.164,.063)*window+vec3(1.,.693,.368)*light;
	vec3 f0=mix(vec3(.064),base,conductor);
	vec3 reflection=mix(f0,vec3(.84),grazing)*env;
	// Indirect light from the snow below the canopy and the opal strip
	// recessed in each fascia. The latter cuts off at the end brackets.
	float below=.48+.37*max(-n.y,0.)+.24*(1.-abs(n.y));
	vec3 bounce=vec3(.173,.243,.326)*below*(1.-.84*conductor);
	float first=abs(world.y-1.761)+abs(world.z+1.50)*.024;
	float second=abs(world.y-2.531)+abs(world.z+2.90)*.024;
	float on_case=step(-3.408,world.z)*step(world.z,-.995)*step(abs(world.x-22.65),.736);
	float wash=on_case*(1.-smoothstep(.0,.114,min(first,second)));
	bounce+=vec3(.343,.194,.073)*wash*(.64+.36*abs(n.z));
	EMISSION=shadow*(reflection*(1.17-.7*rough)+base*(bounce+vec3(.103+.136*metal+.059*gilt+.079*wear)));
}
