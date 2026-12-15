shader_type spatial;
render_mode unshaded;
varying vec3 pos;
varying vec3 face;

void vertex() {
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	face=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment() {
	vec3 v=normalize(CAMERA_POSITION_WORLD-pos);
	bool facing_x=abs(face.x)>.7;
	float axis=facing_x? pos.z : pos.x;
	float shifted=axis+(facing_x?v.z:v.x)*.83;
	vec2 box=vec2(fract(shifted/3.13),fract((pos.y-.67-v.y*.59)/3.14));
	float curtain=smoothstep(.65,.978,sin(axis*4.12+.26))* (.75+.25*cos(axis*19.4));
	float ceiling=smoothstep(.31,.77,box.y);
	float lamp=exp(-19.*length((box-vec2(.56,.64))*vec2(.74,1.3)));
	float falloff=.29+.58*ceiling+.24*smoothstep(.33,.56,box.y)+lamp*.41;
	float shade=1.-.18*curtain;
	float tint=.9+.1*sin(floor(pos.y/3.14)*3.175+floor(axis/3.13)*2.34);
	vec3 panes=pow(max(COLOR.rgb,vec3(.0001)),vec3(.74))*falloff*shade*tint;
	ALBEDO=mix(panes,vec3(.083,.136,.196),.19+.23*pow(1.-abs(dot(v,normalize(face))),2.));
}
