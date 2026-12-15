shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

// Keep the snowcoat interface for blinking, dissolving around the lens and weather.
uniform float coverage : hint_range(0.,1.) = 1.;
uniform float blink = 0.;
uniform vec3 tint = vec3(1.);
uniform float dye = 0.;
uniform float flurries = 1.;
uniform float wind : hint_range(0.,1.) = 0.;

// Never sample these as sRGB. RG = tangent normal XY, B = relative yarn value,
// A = roughness. The dye is always the artist's original vertex pigment.
uniform sampler2D outer_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D knit_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D jeans_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D hide_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rime_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform int cut = 0;
uniform bool green_hat = false;
uniform float scale_weave = 1.;
uniform float scale_knit = 1.8;
uniform float wash = .3;
uniform float polish = .6;
uniform float retention = .7;
uniform vec2 swatch = vec2(0.);

varying vec3 rest;
varying float up;

void vertex() {
	int group=int(UV.x*8.+.5);
	if(group==0)VERTEX.y+=.0125*(UV.y-.5)*blink;
	if(group==7)VERTEX.z+=.022*blink;
	float depth=UV.y-.5;
	rest=vec3(UV2-vec2(.462,.294)*depth,depth);
	up=normalize(MODEL_NORMAL_MATRIX*NORMAL).y;
}

// Use a smooth blend on sleeves. The three pairs are in metres and fixed to
// the bind pose, so neither the orientation nor the phase follows the camera.
vec4 sample_cloth(sampler2D cloth, vec3 p, vec3 w, out vec3 relief) {
	vec4 a=texture(cloth,vec2(p.x,-p.y)+swatch,.29);
	vec4 b=texture(cloth,vec2(p.z,-p.y)+swatch,.29);
	vec4 c=texture(cloth,vec2(p.x,-p.z)+swatch,.29);
	vec2 na=a.rg*2.-1., nb=b.rg*2.-1., nc=c.rg*2.-1.;
	relief=vec3(w.z*na.x+w.y*nc.x, w.z*na.y+w.x*nb.y, w.x*nb.x+w.y*nc.y);
	return w.z*a+w.x*b+w.y*c;
}

// Reconstruct the tangent from derivatives of rest coordinates and the skinned
// view position. No dependency on tangents of UV0 (a near-constant group ID).
vec3 bent_normal(vec3 n,vec3 p,vec3 delta) {
	vec3 dx=dFdx(p),dy=dFdy(p);
	vec3 rx=cross(dy,n),ry=cross(n,dx);
	float area=dot(dx,rx);
	vec3 change=rx*dot(dFdx(rest),delta)+ry*dot(dFdy(rest),delta);
	change*=sign(area)/max(abs(area),1e-10);
	change*=min(1.,.51*inversesqrt(max(dot(change,change),1e-8)));
	return normalize(n+change);
}

float thread(float cycle,float width) {
	float px=max(.001,fwidth(cycle));
	float edge=abs(fract(cycle+.5)-.5);
	return (1.-smoothstep(max(.0,width-px*.5),width+px*.5,edge))*(1.-smoothstep(.19,.62,px));
}

void fragment() {
	if(coverage<.997) {
		float threshold=fract(52.982*.999*fract(dot(floor(FRAGCOORD.xy),vec2(.06711056,.00583715))));
		if(threshold>coverage)discard;
	}
	if(!FRONT_FACING) NORMAL=-NORMAL;
	int group=int(UV.x*8.+.5);
	vec3 p=rest;
	vec3 color=pow(max(COLOR.rgb,vec3(.00016)),vec3(.46));
	float rough=.82, spec=.196, rim=.062;
	vec3 bump=vec3(0.);
	vec4 snow=vec4(.5,.0,.0,.5);
	float slope=smoothstep(.22,.91,up);
	float flecks=0.;
	if(group==0) {
		color*=vec3(.964,.924,.907);
		spec=.12;
		rough=.706;
		rim=.18;
	} else if(group==1) {
		snow=texture(rime_map,UV2/.32+swatch);
		float strand=124.*(UV2.x+.321*UV2.y)+.16*sin(71.*UV2.y);
		color*=.953+.08*(snow.r-.5)-.137*thread(strand,.2);
		spec=.32;
		rim=.21;
		rough=.66;
		flecks=.59;
	} else if((group>=2&&group<=5)||group==8) {
		// Blend normals in bind-space. Minimise abrupt changes across low-poly
		// edges while keeping the projected fibres fixed through a long stride.
		vec3 raw=cross(dFdx(p),dFdy(p));
		vec3 weights=abs(raw)*inversesqrt(max(dot(raw,raw),1e-24));
		vec3 facing=abs(normalize(transpose(mat3(VIEW_MATRIX*MODEL_MATRIX))*NORMAL));
		weights=mix(weights,facing,.65);
		weights=weights*weights;
		weights/=max(.0001,dot(weights,vec3(1.)));
		// Prevent the flakes and salt from streaking across horizontal toes,
		// wool cuffs or the crown of the hat. Crossfade between projections.
		snow=weights.z*texture(rime_map,vec2(p.x,-p.y)/.32+swatch)
			+weights.x*texture(rime_map,vec2(p.z,-p.y)/.32+swatch)
			+weights.y*texture(rime_map,vec2(p.x,-p.z)/.32+swatch);
		vec4 tex;
		float grain;
		if(group==2) {
			float knit_scale=scale_knit;
			tex=sample_cloth(knit_map,p/(vec3(.2664,.2704,.2664)*knit_scale),weights,bump);
			grain=tex.b-.5;
			float band=thread((p.x+.15*p.z)/.013,.115);
			float rib=smoothstep(1.54,1.63,p.y);
			color*=tint*(1.+grain*.84+.084*(snow.r-.5)+rib*(.017-.073*band));
			if(green_hat) {
				float cap=smoothstep(1.555,1.61,p.y);
				float row=p.y-.25*p.z+.013*p.x;
				float stripe=1.-smoothstep(.002,.0035,abs(row-1.687));
				stripe+=1.-smoothstep(.0012,.0023,abs(row-1.696));
				color=mix(color,vec3(.73,.65,.52)*(1.+grain*.77),.63*cap*stripe);
			}
			bump*=.83;
			rough=.915+.18*(tex.a-.67);
			spec=.21;
			rim=.21;
			flecks=.94;
		} else if(group==3) {
			vec3 repeat_size=(cut<2?vec3(.2701,.2757,.2701):vec3(.2707,.2713,.2707))*scale_weave;
			tex=sample_cloth(outer_map,p/repeat_size,weights,bump);
			grain=tex.b-.5;
			color*=tint;
			color=mix(color,mix(color.gbr,color.brg,step(0.,dye)),abs(dye)*.78);
			float wet=snow.r-.5;
			if(cut<2) {
				// Soft, a little fuzzy at the silhouette, darker in the nap.
				float brush=cut==0?1.:.64;
				color*=1.005+grain*.62*brush+wet*.116;
				bump*=.79*brush;
				rough=.866+.31*(tex.a-.84)-.14*wet;
				spec=.196;
				rim=.183;
			} else {
				color*=.99+grain*.353+.116*wet;
				rough=.616+.45*(tex.a-.74)-.19*wet;
				bump*=.53;
				spec=.32;
				rim=.099;
				if(cut==2) {
					// The panel geometry already forms the baffles and dark
					// seams. Only change the face fabric and wet highlights.
					color*=1.+.037*(snow.a-.5);
					rough-=.089+.066*(snow.a-.5);
					spec=.364;
				} else if(cut==4) {
					float grid=thread((p.x+.39*p.z)/.009,.057)+thread(p.y/.009,.057);
					color*=.991+.055*grid;
					rough-=.068;
				}
			}
			flecks=.96;
		} else if(group==4) {
			tex=sample_cloth(jeans_map,p/.254,weights,bump);
			grain=tex.b-.5;
			float fade=exp(-88.*(p.y-.483)*(p.y-.483));
			float cuff=1.-smoothstep(.097,.205,p.y+.043*(snow.r-.5));
			color*=tint*(1.013+(.52+.28*wash)*grain+.157*(snow.r-.5)
				+wash*.177*fade-.17*cuff);
			rough=.799+.29*(tex.a-.81)-.117*cuff;
			spec=.193;
			rim=.109;
			bump*=.69;
			flecks=.51;
		} else {
			tex=sample_cloth(hide_map,p/.238,weights,bump);
			grain=tex.b-.5;
			// A broken salt line where leather meets the welt. Height is
			// measured on the original boot, so damp patches lift with it.
			float wet=1.-smoothstep(.037,.101,p.y+.037*(snow.r-.5)+.011*(snow.a-.5));
			float salt=1.-smoothstep(.0008,.006,abs(p.y-.047+.023*(snow.r-.5)+.009*(snow.a-.5)));
			bool sole=group==8;
			color*=1.042+(sole?.153:.359-.093*polish)*grain-.149*wet+.079*(snow.a-.5);
			color+=vec3(.068,.073,.078)*salt*smoothstep(.21,.56,snow.a);
			rough=(sole?.735:.584-.127*polish)+.37*(tex.a-.667)-.139*wet;
			spec=sole?.198:.317+.137*polish;
			bump*=sole?.32:.93-.31*wet;
			rim=sole?.023:.072;
			flecks=sole?.52:.716;
		}
		NORMAL=bent_normal(NORMAL,VERTEX,bump);
	} else {
		rough=.31;
		spec=.445;
	}

	if(flecks>.0) {
		float dust=.037+.521*snow.g+.413*snow.b;
		float top=1.-.227*wind;
		float exposure=.39+.61*smoothstep(.46,1.31,p.y);
		if(group==5||group==8)exposure=1.;
		float layer=retention*flecks*slope*exposure*dust*top;
		if(group==5||group==8) {
			layer+=.247*(1.-smoothstep(.011,.041,p.y+.018*(snow.r-.5)))*(.115+snow.g+.52*snow.a);
		}
		layer=clamp(layer*flurries,.0,.76);
		color=mix(color,vec3(.906,.937,.984),layer);
		rough=mix(rough,.916,layer);
	}
	ALBEDO=OUTPUT_IS_SRGB?color:pow(color,vec3(2.2));
	float bounce=(1.-smoothstep(-.26,.84,up))*.48+.52;
	float strength=group==0?.104:((group==5||group==8)?.114:(group==4?.151:.065));
	vec3 fill=(color+.072)*vec3(.86,.913,1.)*bounce*strength;
	EMISSION=OUTPUT_IS_SRGB?fill:pow(fill,vec3(2.2));
	RIM=rim;
	RIM_TINT=.88;
	ROUGHNESS=clamp(rough,.218,.976);
	SPECULAR=spec;
}
