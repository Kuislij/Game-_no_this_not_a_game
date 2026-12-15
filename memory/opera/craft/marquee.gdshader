shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D ink : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D frost : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D frost_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec2 panel;
varying vec3 world;
varying vec3 normal_world;
void vertex() {
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	normal_world=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}

void fragment() {
	vec3 v=normalize(CAMERA_POSITION_WORLD-world);
	vec3 n=normalize(normal_world);
	vec2 edge=min(UV,1.-UV)*vec2(1.,1.75);
	vec2 m=UV*vec2(1.,1.75);
	vec3 q=texture(frost,m*1.52).rgb;
	vec3 f=texture(frost,m*4.82+vec2(.13,.41)).rgb;
	float frame=min(edge.x,edge.y);
	float glass=smoothstep(.0,.018,frame);
	// A trace of condensation below the frame, water which has run down
	// the inside, and a crystal fringe where the metal holds the cold.
	float iceline=.022+.048*(q.b-.39)+.039*(f.r-.41)+.021*(f.b-.51);
	iceline+=smoothstep(.85,1.,UV.y)*(.093*q.g+.023*q.b);
	float rim=1.-smoothstep(iceline-.01,iceline+.011,frame);
	float vertical=texture(frost,vec2(UV.x*2.7+.13,.116*UV.y+.32)).r;
	float streak=smoothstep(.62,.86,vertical)*smoothstep(.41,.78,q.b);
	vec2 crystal=texture(frost_n,m*3.4).rg-vec2(.579,.581);
	vec2 u=panel+clamp(UV+.0027*crystal*rim,.0,1.)*vec2(.3313,.498);
	vec3 paper=texture(ink,u).rgb*vec3(.984,.956,.892);
	float veil=.32*rim+.095*streak+.08*(1.-smoothstep(.015,.102,frame));
	vec3 glaze=mix(paper,vec3(.69,.78,.85)*(.54+.79*f.r),veil);
	ALBEDO=glaze*(.61+.39*glass)*(.88+.17*f.r);
	n=normalize(n+vec3(crystal,.0)*(.014+.79*rim+.031*streak));
	NORMAL=mat3(VIEW_MATRIX)*n;
	float incidence=clamp(dot(n,v),.0,1.);
	float fresnel=.032+.61*pow(1.-incidence,4.);
	vec3 r=reflect(-v,n);
	vec3 street=vec3(.11,.18,.28)*(.67+.41*r.y);
	vec3 target=vec3(25.47,3.98,4.1)-world;
	vec3 opposite=normalize(target);
	float lamp=pow(max(0.,dot(opposite,r)),86.)+.19*pow(max(0.,dot(opposite,r)),12.);
	float ground=smoothstep(-.43,-.09,-r.y);
	vec2 rows=vec2(atan(r.x,r.z)*8.,r.y*8.);
	float rail=1.-smoothstep(.017,.026,abs(fract(rows.x)-.5));
	float print_light=.59*exp(-4.14*UV.y)*(.56+.44*sin(3.14159*UV.x));
	street+=ground*vec3(.21,.245,.31)*(1.-.52*rail);
	EMISSION=glaze*(.24+print_light)*vec3(1.,.876,.689)*glass;
	EMISSION+=(street*fresnel+vec3(1.,.683,.381)*lamp*.12)*glass;
	ROUGHNESS=.21+.38*rim+.11*streak;
	SPECULAR=.38;
}
