shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

// Small grain on moulded seats, and a separate finish for steel and fasteners.
// UV.x stores the material group in gallery.glb. Geometry is measured in metres.
uniform sampler2D shell_cra : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D shell_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D steel_cra : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D steel_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform bool guard = false;
varying vec3 local;
varying float variation;

void vertex() {
	local = VERTEX;
	variation = fract(MODEL_MATRIX[3].x*6.79 + MODEL_MATRIX[3].y*.42);
}

void fragment() {
	vec3 n = normalize(mat3(INV_VIEW_MATRIX) * NORMAL);
	if (!FRONT_FACING) n = -n;
	// These meshes have identity orientation. Project the texture along two
	// slightly skewed axes to span both the back and the curved cushion.
	vec3 p = local;
	vec3 u_axis = vec3(1.,.0,.38);
	vec3 v_axis = vec3(.0,-1.,1.);
	vec2 uv = vec2(dot(p,u_axis),dot(p,v_axis));
	vec3 tint = pow(max(COLOR.rgb,vec3(.00016)),vec3(.47));
	float group = round(UV.x*8.);
	float metal = .0;
	float gloss = .234;
	float rough = .638;
	vec2 slope;
	if (guard || group==1.) {
		uv = uv*vec2(2.48,4.2) + vec2(.177,variation);
		vec3 sample_pbr = texture(steel_cra,uv).rgb;
		slope = (texture(steel_n,uv).rg*2.-1.)*.82;
		float dull = smoothstep(.49,.97,1.-sample_pbr.g);
		float raw = smoothstep(.22,.38,tint.r);
		if (guard) {
			tint = COLOR.rgb;
			raw = smoothstep(.24,.38,tint.r);
			// A worn top and a narrow, duller weld at each supporting post.
			float post = abs((fract(p.x/1.35)-.5)*1.35);
			float weld = 1.-smoothstep(.021,.029,post);
			float rim = smoothstep(.217,.249,p.y);
			tint *= (.92+.135*rim)*(1.-.24*weld*(1.-rim));
			dull *= 1.-.23*rim;
		}
		tint *= (.937+.15*sample_pbr.r)*(.93+.07*sample_pbr.b);
		metal = mix(.18,.67,raw);
		rough = mix(.51,.373,raw)+.137*dull;
		gloss = .41;
	} else {
		uv = uv*3.86+vec2(.73,.41)*variation;
		vec3 sample_pbr = texture(shell_cra,uv).rgb;
		slope = (texture(shell_n,uv).rg*2.-1.)*.116;
		float dark = step(1.5,group);
		float badge = smoothstep(.49,.66,tint.g);
		float warm = 1.-max(badge,dark);
		float wear = smoothstep(.13,.25,max(abs(p.x),abs(p.z)));
		float contact = (1.-wear)*smoothstep(.45,.74,n.y);
		float grain = sample_pbr.r-.5;
		tint *= (.881+.089*variation)*(.99+.072*grain);
		tint *= mix(vec3(1.),vec3(1.015,1.183,1.05),warm);
		// The dry, pale edge is most worn at the front. The badges and
		// rivets sit in shallow recesses on the front of the backrest.
		float bruises = smoothstep(.25,.78,sample_pbr.r);
		tint += warm*wear*vec3(.032,.026,.014)*bruises;
		vec2 bolts = vec2(abs(p.x)-.174,abs(p.y-.632)-.079);
		float rebate = 1.-smoothstep(.009,.021,length(bolts));
		float medallion = length(vec2(p.x/.053,(p.y-.834)/.032));
		float shadow = 1.-smoothstep(1.,1.44,medallion);
		tint *= 1.-.327*warm*max(shadow,rebate)*smoothstep(.14,.20,p.z);
		tint *= .91+.09*sample_pbr.b;
		rough += .211*(.5-sample_pbr.g)+.086*dark-.041*contact;
		gloss -= .064*dark;
		slope *= 1.-.38*contact;
	}
	// The green channel of these OpenGL normals points up the image (-V).
	vec3 d = u_axis*slope.x - v_axis*slope.y;
	NORMAL = normalize(mat3(VIEW_MATRIX)*(n+d-n*dot(n,d)));
	ALBEDO = OUTPUT_IS_SRGB ? tint : pow(tint,vec3(2.2));
	METALLIC = metal;
	ROUGHNESS = clamp(rough,.31,.89);
	SPECULAR = gloss;
}
