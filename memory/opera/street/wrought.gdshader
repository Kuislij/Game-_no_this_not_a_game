shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Vertex channels are visibility, edge exposure and brass inlay from the foundry.
uniform sampler2D enamel_crw : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D enamel_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 japan : source_color = vec3(.163,.237,.245);
uniform vec3 bronze : source_color = vec3(.86,.64,.328);

varying vec3 world;
varying vec3 axis;

void vertex() {
    world = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
    axis = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}
void fragment() {
    vec3 n = normalize(axis);
    vec3 w = pow(abs(n),vec3(3.));
    w /= max(.001,w.x+w.y+w.z);
    // World-mapped rolled steel prevents repetition across adjacent castings.
    vec2 ux = vec2(-world.z,-world.y)*1.69;
    vec2 uy = vec2(world.x,world.z)*1.69;
    vec2 uz = vec2(world.x,-world.y)*1.69;
    vec3 coat = texture(enamel_crw,ux).rgb*w.x + texture(enamel_crw,uy).rgb*w.y + texture(enamel_crw,uz).rgb*w.z;
    vec2 dx = texture(enamel_n,ux).rg*2.-1.;
    vec2 dy = texture(enamel_n,uy).rg*2.-1.;
    vec2 dz = texture(enamel_n,uz).rg*2.-1.;
    vec3 relief = w.x*vec3(0.,dx.y,-dx.x) + w.y*vec3(dy.x,0.,-dy.y) + w.z*vec3(dz.x,dz.y,0.);
    float contact = mix(.36,1.,COLOR.r);
    float exposed = COLOR.g;
    float gilt = COLOR.b;
    float brine = 1.-smoothstep(.0,.285,world.y+coat.r*.06);
    float chip = smoothstep(.49,1.14,coat.b*1.78 + exposed*.58 + brine*.37);
    float polished = clamp(exposed*(1.-.86*chip),0.,1.);
    float oxide = clamp(.72*chip+.63*(1.-contact),0.,.93);
    n = normalize(n+.49*relief*(1.-.48*polished));
    NORMAL = mat3(VIEW_MATRIX)*n;

    vec3 paint = mix(japan,vec3(.31,.345,.35),polished*.52);
    vec3 rust = vec3(.297,.177,.12);
    vec3 patina = vec3(.188,.286,.247);
    vec3 alloy = mix(paint,bronze,gilt);
    vec3 tint = mix(alloy,mix(rust,patina,gilt),oxide);
    tint *= (.48+coat.r*1.05)*(1.-.18*brine);
    ALBEDO = tint*contact;
    AO = contact;
    AO_LIGHT_AFFECT = .47;
    METALLIC = mix(.08+.45*polished,.89,gilt)*(1.-.76*oxide);
    ROUGHNESS = clamp(.425+.24*(coat.g-.5)+.28*oxide-.085*gilt-.13*polished,.23,.77);
    SPECULAR = .42;

    // Compatibility has no SSR. A broad sky strip and warm facade bounce read
    // on the curved rims, attenuated by exposed-metal roughness and crevices.
    vec3 toward = normalize(CAMERA_POSITION_WORLD-world);
    vec3 r = reflect(-toward,n);
    float grazing = pow(1.-clamp(dot(n,toward),0.,1.),3.);
    float sky = smoothstep(-.05,.35,r.y);
    float windows = smoothstep(.18,.93,-r.x)*smoothstep(-.06,.23,r.y)*(1.-smoothstep(.53,.98,r.y));
    vec3 environment = mix(vec3(.076,.124,.188),vec3(.276,.164,.071),windows);
    float spec = .42+.29*polished+.48*gilt;
    // Diffuse return from snow below and a thin horizon glint on rounded mouldings.
    float bounce = smoothstep(.13,.75,-r.y);
    float line = exp(-24.*(r.y-.084)*(r.y-.084));
    float bright = .116+.237*sky+.146*windows+.16*bounce;
    vec3 shine = environment*(grazing+.17*sky+.23*line)*spec*(1.-.67*oxide);
    EMISSION = contact*(tint*bright*(spec+.18*gilt)+shine);
}
