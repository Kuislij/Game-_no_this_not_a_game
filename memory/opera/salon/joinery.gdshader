shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;
#include "res://memory/opera/salon/salon.gdshaderinc"

uniform bool veneered = false;
uniform vec3 toes[10];
uniform vec3 hips[5];
varying vec3 stage_p;

uniform sampler2D pine_rgb : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D pine_rao : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D pine_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;

varying vec3 along;
varying vec3 across;
varying vec2 plane;
varying vec2 span;
varying vec2 course;
varying float seed;
varying float deck;
varying float panel;

void vertex() {
	vec3 size = vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	vec3 center = MODEL_MATRIX[3].xyz;
	seed = fract(dot(center,vec3(.318,.649,1.75)));
	deck = float(size.x>12. && size.y<.07);
	panel = float(abs(size.y-1.05)<.001 && abs(NORMAL.z)>.99);
	// Along the grain of each face. Short end cuts take the next longest axis.
	vec3 s = size*(1.-abs(NORMAL));
	vec3 a = s.x>s.y && s.x>s.z ? vec3(1.,0.,0.) : (s.y>s.z ? vec3(0.,1.,0.) : vec3(0.,0.,1.));
	vec3 b = cross(NORMAL,a);
	along = normalize(mat3(MODEL_MATRIX)*a);
	across = normalize(mat3(MODEL_MATRIX)*b);
	vec3 m = VERTEX*size;
	plane = vec2(dot(m,a),dot(m,b));
	span = .5*vec2(dot(size,a),abs(dot(size,b)));
	// The pit has forty radial mouldings per half-turn. Continue the
	// recessed panel profile across the joints in the faceted ellipse.
	vec3 pos = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	stage_p = pos;
	course = vec2(atan(pos.x/7.34,(pos.z-.15)/3.88)*(40./PI),pos.y);
}

void fragment() {
	vec2 gap = span-abs(plane);
	vec2 bevel = 1.-smoothstep(vec2(0.),vec2(.004),gap);
	vec2 uv = vec2(plane.x/(2.+.36*seed)+seed*4.,-plane.y/max(.128,2.13*span.y));
	if (span.x<.78) {
		uv.x = .5+plane.x*.5+(seed-.5)*max(0.,.93-span.x);
	}
	// Three narrow veneer leaves sit inside each panel. Use a continuous
	// angular coordinate, independent of the segments of the pit mesh.
	float offset = seed;
	if (veneered) {
		uv = UV*vec2(.489,5.83);
		bevel = vec2(.0);
	}
	if (panel>.5) {
		offset = fract(floor(course.x)*.38197);
		uv = vec2(.5+(course.y-.562)*.5+(offset-.5)*.394,course.x*3.);
		bevel.y = .0;
	}
	vec2 gradient = vec2(.979,.125);
	vec2 dx = dFdx(uv)*gradient;
	vec2 dy = dFdy(uv)*gradient;
	if (panel>.5) {
		offset = fract(offset+floor(uv.y)*.243);
		uv.y = .96*(fract(uv.y)-.5);
	}
	float lane = floor(8.*fract(offset+floor(uv.x)*.38197));
	vec2 strip = vec2(.01+fract(uv.x)*.979,(lane+.5+uv.y)*.125);
	vec3 timber = textureGrad(pine_rgb,strip,dx,dy).rgb;
	vec3 varnish = textureGrad(pine_rao,strip,dx,dy).rgb;
	vec2 slope = textureGrad(pine_n,strip,dx,dy).rg*2.-1.;
	float stain = clamp(dot(timber-vec3(.537,.342,.179),vec3(.54,.31,.15)), -.20, .14);
	float value = 1.+stain*(1.76-.62*panel)+.51*(varnish.g-.875);
	vec3 color = (veneered ? enamel(COLOR.rgb) : COLOR.rgb) * (value+.054*(offset-.5));
	vec2 bump = slope*.73 + .33*bevel*sign(plane);
	float rough = .43+.75*(varnish.r-.5);
	if (deck>.5) {
		// Darken butt joints only while they are larger than the pixel.
		float width = max(.0016,fwidth(plane.x));
		float seam = (.0016/width)*(1.-smoothstep(0.,width,2.*abs(fract(uv.x+.5)-.5)));
		// The stage is stained and sealed, leaving less contrast than the pit.
		color = mix(color,COLOR.rgb,.39)*vec3(1.025,.995,.933)*(1.-.28*seam);
		// Occlusion concentrates at the actual pointe, then diffuses on lift.
		float occluded = .0;
		for (int i=0; i<10; i++) {
			float air = max(.0,toes[i].y-.986);
			vec2 delta = (stage_p.xz-toes[i].xz)*vec2(1.09,.874);
			float d2 = dot(delta,delta);
			float footprint = exp(-d2/(.006+air*.043))*.521;
			float ambient = exp(-d2/(.078+air*.284))*.231;
			occluded = max(occluded,(footprint+ambient)*exp(-air*6.)*step(.832,toes[i].y));
		}
		float pool = .0;
		for (int i=0; i<5; i++) {
			float air = max(.0,hips[i].y-2.);
			vec2 local = (stage_p.xz-hips[i].xz+vec2(.055,.107))*vec2(.871,1.28);
			float falloff = exp(-dot(local,local)/(.186+air*.257));
			pool = max(pool,falloff*(.212-.064*air));
		}
		float drape = smoothstep(4.5,5.25,abs(stage_p.x))*exp(-7.3*abs(stage_p.z+.642));
		color *= (1.-occluded)*(1.-pool)*(1.-.56*drape);
		color *= .737+.263*smoothstep(-7.4,-5.8,stage_p.z);
		rough += .099;
		bump *= .51;
	} else if (panel>.5) {
		// Vertical veneer, turned filet and intaglio over the orchestra pit.
		vec2 local = vec2(fract(course.x)-.5,(course.y-.562)*1.44);
		vec2 rim = vec2(.403,.43)-abs(local);
		float edge = min(rim.x,rim.y);
		float radius = length(local*vec2(1.18,.92))-.317;
		float field = smoothstep(-.042,.057,edge);
		float groove = 1.-smoothstep(.007,.036,min(abs(edge),abs(radius)));
		float grain = 1.-smoothstep(.0,.08,course.y-.219);
		grain += smoothstep(.83,.942,course.y);
		color *= vec3(1.24,1.22,1.12)*(.83+.18*field+.08*smoothstep(-.092,.008,radius))*(1.-.27*groove-.21*grain);
		vec2 lip = sign(local)*vec2(step(rim.x,rim.y),step(rim.y,rim.x));
		vec2 carving = lip*(smoothstep(-.042,0.,edge)-smoothstep(0.,.052,edge));
		carving += normalize(local+vec2(.0001))*(1.-smoothstep(0.,.051,abs(radius)));
		float filet = 1.-smoothstep(.002,.016,min(abs(edge-.041),abs(radius+.049)));
		color *= 1.+.27*filet;
		bump += .46 * vec2(carving.y,-carving.x);
		rough += .11*groove;
	}
	vec3 n = normalize(NORMAL);
	vec3 wear = mat3(VIEW_MATRIX)*(along*bump.x+across*bump.y);
	NORMAL = normalize(n+wear-n*dot(n,wear));
	ALBEDO = color;
	ROUGHNESS = clamp(rough,.32,.75);
	AO = .78+.22*varnish.g;
	SPECULAR = .32;
	if (veneered) {
		// Adjacent instruments are cut from different billets and varnished
		// more heavily than counters and rails.
		float cut = fract(seed*31.73);
		vec3 hue = mix(vec3(.773,.562,.619),vec3(1.092,1.018,.914),cut);
		ALBEDO = color*hue;
		EMISSION = ALBEDO*vec3(.119,.09,.081);
		ROUGHNESS = clamp(rough+.142*cut-.093,.214,.56);
		NORMAL_MAP = vec3(.5+.18*slope,1.);
		NORMAL = n;
	}
}
