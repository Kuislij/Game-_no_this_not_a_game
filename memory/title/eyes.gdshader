shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;
// Coordinates refer to the unposed portrait. Sample fur above and below each lid.
uniform sampler2D tabby : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform mat4 nod;
uniform mat4 ear;
uniform float breath;
uniform float blink;
uniform float clock;
const vec2 size=vec2(1024.,1536.);
void vertex(){
	vec2 p=UV*size;
	float head=1.-smoothstep(508.,697.,p.y);
	float tip=smoothstep(613.,718.,p.x)*(1.-smoothstep(145.,250.,p.y));
	vec4 position=vec4(VERTEX,1.);
	position=mix(position,ear*position,tip);
	position=mix(position,nod*position,head);
	float rib=1.-smoothstep(875.,1260.,p.y);
	position.xyz+=rib*breath*vec3(-.00016,.00145,.00105);
	VERTEX=position.xyz;
}
float spot(vec2 p,float width){
	return exp(-dot(p,p)/(width*width));
}
vec3 eyelids(vec2 p,vec3 color){
	float side=p.x<530.?-1.:1.;
	vec2 center=side<0.?vec2(432.,323.):vec2(639.,306.);
	vec2 q=(p-center)*vec2(side,1.);
	float x=q.x/46.;
	float y=q.y+.101*q.x;
	float arch=sqrt(max(0.,1.-x*x));
	float line=.7+12.*arch;
	float mask=1.-smoothstep(1.01,1.29,length(vec2(x,y/38.)));
	vec3 upper=texture(tabby,vec2(p.x,center.y-63.+q.y*.63)/size).rgb;
	vec3 lower=texture(tabby,vec2(p.x,center.y+44.+q.y*.30)/size).rgb;
	lower=mix(lower,vec3(.98,.77,.53),.49);
	float top=mix(-42.*arch-7.,line,blink);
	float low=mix(43.*arch+6.,line,blink);
	vec3 lid=mix(upper*vec3(.98,.90,.86),lower,smoothstep(top-1.,top+1.,y));
	float dist=min(y-top,low-y);
	lid=mix(lid,vec3(.044,.018,.014),.98*exp(-abs(dist)*.26));
	return mix(color,lid,(1.-smoothstep(.0,2.4,dist))*mask*smoothstep(0.,.22,blink));
}
void fragment(){
	vec4 ink=texture(tabby,UV,-.61);
	vec2 p=UV*size;
	if(ink.a<.01) discard;
	vec3 fur=ink.rgb;
	float eye=spot((p-vec2(433.,323.))*vec2(.87,1.),31.)+spot(p-vec2(640.,307.),32.);
	fur.g+=eye*fur.g*.26;
	fur.b+=eye*.016;
	if(blink>0.) fur=eyelids(p,fur);
	float bounce=smoothstep(818.,1486.,p.y);
	fur*=mix(vec3(.924,.975,1.08),vec3(.81,.878,.999),bounce);
	vec2 lens=p-vec2(543.,818.);
	fur+=vec3(.29,.446,.66)*spot(lens+vec2(9.+sin(clock*.76)*6.,13.),5.)*.46;
	ALBEDO=fur;
	ALPHA=smoothstep(.018,.977,ink.a);
}
