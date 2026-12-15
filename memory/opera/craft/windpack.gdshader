shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D loose_crh : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D loose_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D press_crh : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 world;
varying vec3 normal_world;
void vertex() {
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	normal_world=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment() {
	vec3 v=normalize(CAMERA_POSITION_WORLD-world);
	vec3 n=normalize(normal_world);
	vec2 uv=world.xz+world.y*vec2(.17,.13);
	vec3 cover=texture(loose_crh,uv*.86).rgb;
	vec2 wind=vec2(uv.x+.39*uv.y,uv.y-.16*uv.x);
	vec3 salt=texture(loose_crh,wind*2.35).rgb;
	vec2 fine=texture(loose_n,wind*2.35).rg-vec2(.579,.581);
	vec2 grain=texture(loose_n,uv*.86).rg-vec2(.579,.581);
	vec3 slush=texture(press_crh,vec2(wind.x*.72,wind.y*1.6)+.25).rgb;
	float far_wall=1.-smoothstep(.0,.32,abs(world.x-22.07));
	float sill=smoothstep(3.21,3.37,world.y)*(1.-smoothstep(3.44,3.72,world.y));
	float shelter=far_wall*(.37+.35*cover.b);
	float berm=smoothstep(.037,.118,world.y-3.38)*sill;
	float heat=exp(-abs(world.z+9.62)*1.57-abs(world.x-22.32)*3.1)*sill;
	float ridge=(.38*cover.b+.36*salt.b+.26*slush.b)-.5;
	float crystal=clamp(.24+1.83*ridge+.49*heat+.29*far_wall,.0,1.);
	float compact=smoothstep(.37,.71,slush.r-.62*ridge)*(.26+.21*sill+.27*heat);
	float facing=smoothstep(.23,.94,n.y);
	vec3 d=vec3(grain.x+.61*fine.x,0.,-grain.y-.56*fine.y);
	vec3 tilted=normalize(n+(d-n*dot(n,d))*(1.15+.45*compact));
	NORMAL=mat3(VIEW_MATRIX)*tilted;
	float diffuse=.667+.22*cover.r+.18*salt.r+.093*ridge;
	vec3 snow=mix(vec3(.86,.917,.986),vec3(.59,.679,.785),compact);
	float light=.23+.77*facing;
	snow *= diffuse*(.90+.10*light-.08*heat+.042*berm);
	ALBEDO=snow*(1.-shelter*.39)*(1.-.093*(1.-facing));
	AO=clamp(.785+.24*light-.54*shelter,.27,1.);
	AO_LIGHT_AFFECT=.52;
	ROUGHNESS=clamp(.78+.14*cover.g-.32*compact-.13*heat,.38,.96);
	SPECULAR=.23+.07*crystal;
	// Thin crusts scatter a little sky light into the lower lip.
	float powder=pow(1.-clamp(dot(v,tilted),.0,1.),3.);
	float spark=pow(max(0.,dot(normalize(v+normalize(vec3(.56,.46,-.47))),tilted)),214.);
	EMISSION=vec3(.18,.26,.37)*powder*(.087+.16*crystal)+vec3(.55,.65,.79)*spark*crystal*.39;
}
