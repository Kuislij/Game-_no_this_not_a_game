shader_type spatial;
render_mode specular_schlick_ggx;
uniform int surface=0;
varying vec3 local;
void vertex(){local=VERTEX;}
float hash(vec2 p){
	vec3 q=fract(p.xyx*vec3(.1031,.103,.0973));
	q+=dot(q,q.yzx+19.19);
	return fract((q.x+q.y)*q.z);
}
float noise(vec2 p){
	vec2 i=floor(p),u=fract(p);
	u=u*u*(3.-2.*u);
	return mix(mix(hash(i),hash(i+vec2(1,0)),u.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1)),u.x),u.y);
}
void fragment(){
	vec2 p=vec2(atan(local.x,local.z)*max(length(local.xz),.086),local.y);
	float hammer=noise(p*214.);
	float speck=noise(p*480.);
	vec3 n=normalize(NORMAL+.022*vec3(hammer-.5,noise(p*189.)-.5,speck-.5));
	if(surface==1){
		float vein=sin(p.x*161.+p.y*72.+noise(p*48.)*5.7);
		ALBEDO=mix(vec3(.48,.33,.2),vec3(.96,.82,.59),.28+.57*hammer+.13*vein);
		METALLIC=.07;
		ROUGHNESS=.34;
	}else{
		vec3 r=normalize((INV_VIEW_MATRIX*vec4(reflect(-VIEW,n),0.)).xyz);
		float az=atan(r.x,r.z);
		float key=pow(max(0.,cos(az*5.+.87)),8.);
		float soft=pow(max(0.,cos(az*3.-.32)),2.);
		float stripe=pow(abs(sin(az*9.-.47)),18.);
		float top=smoothstep(-.4,.74,r.y);
		float banks=exp(-pow(abs(r.y-.186)*10.,2.))*(.15+.85*step(.14,fract(az*9.)));
		vec3 hall=mix(vec3(.316,.316,.311),vec3(.56,.64,.76),top);
		hall*=.68+.54*soft+.35*stripe;
		float sweep=sin(az*3.4+.68+local.y*.91);
		hall+=vec3(.37,.389,.405)*smoothstep(.0,.76,sweep);
		hall+=vec3(.309,.321,.341)*exp(-pow(abs(az+.1)*9.,2.));
		hall+=vec3(.76,.71,.62)*(.23+.65*top)*key+vec3(.32,.44,.49)*banks;
		hall+=vec3(.145,.065,.021)*(1.-top)*smoothstep(.0,.68,sin(az*7.));
		hall+=vec3(.43,.456,.47)*smoothstep(.38,.84,r.y);
		NORMAL=n;
		ALBEDO=vec3(.74,.772,.794)*(.916+.147*speck);
		METALLIC=.91;
		ROUGHNESS=.21+.15*hammer;
		EMISSION=min(hall,vec3(1.192))*(.676+.102*hammer)*(surface==2?.42:1.);
	}
}
