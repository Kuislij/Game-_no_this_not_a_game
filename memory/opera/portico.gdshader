shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx,cull_disabled;
uniform sampler2D plaster : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D detail : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 tint : source_color;
uniform bool copper=false;
uniform bool facade_lamps=true;
varying vec3 p;
varying vec3 normal_world;
void vertex() {
	p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	normal_world=MODEL_NORMAL_MATRIX*NORMAL;
}
// The sconces are stationary. Their attenuation belongs to the stone,
// so every vault stays lit even when the view changes from the square to a jump.
float pool(vec3 point, vec3 norm, float reach){
	vec3 delta=point-p;
	float r=length(delta);
	float mask=1.-smoothstep(.2,reach,r);
	return mask*mask*(.27+.73*max(0.,dot(norm,delta/max(.021,r))))/(.5+.64*r);
}
void fragment() {
	vec3 n=normalize(normal_world);
	vec3 w=pow(abs(n),vec3(3.));
	w/=max(dot(w,vec3(1.)),.002);
	vec2 uv=vec2(p.x-p.z,-p.y)*.32;
	vec2 h=p.xz*.38;
	vec3 tex=mix(texture(plaster,uv).rgb,texture(plaster,h).rgb,w.y);
	vec2 a=texture(detail,uv).xy*2.-1.;
	vec2 b=texture(detail,h).xy*2.-1.;
	vec3 d=vec3(a.x*w.z,a.y,-a.x*w.x)*(1.-w.y)+vec3(b.x,0.,b.y)*w.y;
	NORMAL=normalize((VIEW_MATRIX*vec4(normalize(n+d*.32),0.)).xyz);
	float broad=texture(plaster,uv*.25+.16).r;
	float streak=texture(plaster,uv*vec2(.86,.06)).r;
	// Grime below drip edges and physical facing of the arch soffits.
	float roof=(1.-smoothstep(.0,.84,abs(p.y-17.986)));
	float sill=1.-smoothstep(.0,.32,abs(p.y-4.19));
	float falloff=1.-(.22*roof+.15*sill)*clamp(2.-2.4*streak,.21,1.);
	float amb=mix(.72,1.,smoothstep(.62,2.38,p.y));
	float recess=mix(.71,1.,smoothstep(-2.87,.17,p.z));
	ALBEDO=mix(tint,vec3(.895,.9,.946),.066)*(.536+tex*.656+broad*.27)*amb*falloff*recess;
	float x=clamp(round(p.x/4.8),-2.,2.)*4.8;
	float post=clamp(round(p.x/4.8-.5),-3.,2.)*4.8+2.4;
	float bounce=pool(vec3(x,14.39,-1.36),n,5.9)*1.87;
	bounce+=pool(vec3(x,7.36,-1.03),n,5.4)*1.08;
	float lamp=pool(vec3(sign(p.x)*18.,5.42,1.35),n,6.43)*1.47;
	float rail=pool(vec3(post,6.55,1.08),n,6.62)*.69;
	float door=pool(vec3(clamp(x,-4.8,4.8),3.88,.97),n,3.8)*1.04;
	EMISSION=facade_lamps ? ALBEDO*(vec3(1.18,.66,.285)*(bounce+lamp)+vec3(1.31,1.,.63)*rail+vec3(1.,.928,.81)*door) : vec3(0.);
	ROUGHNESS=.86;
	SPECULAR=.26;
	if(copper){
		ROUGHNESS=.24+tex.r*.17;
		METALLIC=.49;
		SPECULAR=.55;
	}
}
