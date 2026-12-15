shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

uniform float story_time;
uniform float cheer = -1.;
varying vec3 tint;

void vertex() {
	// Поворот только вокруг вертикали убирает щели при взгляде вдоль рядов.
	vec3 face = normalize(vec3(INV_VIEW_MATRIX[3].xz - MODEL_MATRIX[3].xz, 0.).xzy);
	vec3 tangent = cross(vec3(0.,1.,0.), face);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(tangent,0.), vec4(0.,1.,0.,0.), vec4(face,0.), MODEL_MATRIX[3]);
	float id = INSTANCE_CUSTOM.x;
	float t = story_time * 4.7 + 37. * id;
	// Сдвиг волны по углу трибуны. Разный темп и задержка в одном секторе.
	float delay = 6. * INSTANCE_CUSTOM.y + id * .13;
	float pulse = (cheer-delay-4.9);
	float wave = smoothstep(-1.,0.,pulse) * (1.-smoothstep(.0,1.3,pulse));
	float raise = .5 * sin(t) + .5;
	float body = clamp(VERTEX.y,0.,1.);
	VERTEX.y *= 0.72 + .26 * id + .15 * raise + .34 * wave;
	VERTEX.x += .048 * body * sin(.62*t);
	// Сигналы в альфа-канале различают лицо, руки и шарф.
	float hand = step(.24, COLOR.a) * (1.-step(.96,COLOR.a));
	float rests = step(.32,INSTANCE_CUSTOM.z) * (1.-wave);
	VERTEX.y += hand * (.17*raise + .18*wave - rests*.62);
	float lit = .87 + .09 * raise + .19 * wave;
	vec3 albedo = COLOR.rgb;
	if(COLOR.a < .05) {
		albedo *= INSTANCE_CUSTOM.z * vec3(1.,.945,.84) + vec3(.28);
	} else if (COLOR.a > .95) {
		albedo *= INSTANCE_CUSTOM.z > .86 ? vec3(1.,.97,.94) : INSTANCE_CUSTOM.w > .47 ? vec3(1.,.37,.069) : vec3(.14,.155,.19);
	}
	float flash = step(.974, INSTANCE_CUSTOM.z) * smoothstep(.993,1.,sin(t*1.6));
	albedo = mix(albedo, vec3(1.,.99,.91), flash * step(1.16,VERTEX.y));
	float fade = .49+.37*id;
	vec3 base = albedo * lit * fade + vec3(.034,.044,.063);
	if (hand > .5) { base *= (1.-.77*rests)*(.68+.32*INSTANCE_CUSTOM.w); }
	tint = OUTPUT_IS_SRGB ? base : pow(max(base,vec3(0.)),vec3(2.2));
}
void fragment() {
	ALBEDO = tint;
}
