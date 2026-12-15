shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, fog_disabled;

uniform float cheer = -1.;
varying vec3 tint;

// Long-distance illumination is evaluated on actual profile normals. UV.x
// separates zinc, paint, projector lenses, roof skin, glazing and the blue strip.
void vertex(){
	vec3 p = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	vec3 normal = normalize(MODEL_NORMAL_MATRIX*NORMAL);
	vec3 view = normalize(CAMERA_POSITION_WORLD-p);
	vec3 base = pow(max(COLOR.rgb,vec3(.00012)),vec3(.463));
	float group = round(UV.x*8.);
	vec2 away = vec2(p.x,p.z+87.5);
	vec2 radial = normalize(away);
	float c = radial.x*(3.-4.*radial.x*radial.x);
	float radius = length(away/vec2(57.,77.));
	float bay = .5+.5*cos(p.x*.299+p.z*.207);
	float sweep = smoothstep(5.8,11.8,cheer+1.23*c);
	float amber = (.185+.815*sweep)*(.65+.35*bay);
	float front = 1.-smoothstep(1.0,1.79,radius);
	float blue = (1.-smoothstep(20.8,26.8,p.y))*(1.-front)*(.78+.22*bay);
	vec2 toward = -radial;
	vec3 aim = normalize(vec3(toward.x,-.77,toward.y));
	vec3 beam = normalize(vec3(.39,-.74,.56));
	float bounce = max(.0,dot(normal,aim));
	float direct = max(.0,dot(normal,beam));
	float glints = pow(max(.0,dot(normal,normalize(view+beam))),14.);
	float cold = .36+.29*front+.16*bay;
	vec3 white = vec3(.75,.85,1.);
	vec3 gold = vec3(1.,.538,.112);
	vec3 wash = mix(white,gold,amber*.98);
	vec3 result = base;
	if (group==3.) {
		// The lamp aperture has a hot centre and a cooler reflector.
		float glass = smoothstep(.44,.91,base.r);
		result = base*(.81+.38*glass);
	} else if (group==4.) {
		float seam = smoothstep(1.18,1.24,radius);
		result *= mix(vec3(.29,.38,.54),vec3(.29,.34,.45),seam);
		result += gold*amber*(.051+.127*front)*(.74+.26*bay);
	} else if (group==5.) {
		float spill = 1.-smoothstep(.0,3.8,abs(p.y-21.17));
		result *= .52+.21*bay;
		result += vec3(.024,.135,.436)*spill*(.69+.31*bay);
		result += vec3(.037,.045,.086)*(1.-spill);
	} else if (group==6.) {
		result *= .9+.163*bay;
	} else {
		vec3 diffuse = white*(.149+.184*front);
		diffuse += wash*cold*(.39+.479*bounce+.213*direct);
		float edge = .27+.73*abs(dot(normal,view));
		result *= diffuse*(.72+.28*edge);
		result += white*glints*(.34-.18*amber)*base.r;
		result += vec3(.012,.093,.29)*blue*(.65+.78*base.r);
		result += gold*amber*.171*front;
	}
	result *= .21+.79*UV.y;
	tint = OUTPUT_IS_SRGB ? result : pow(result,vec3(2.2));
}
void fragment(){
	ALBEDO = tint;
}
