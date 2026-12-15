shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D bark_rgb : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D bark_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D bark_r : repeat_enable, filter_linear_mipmap;
uniform sampler2D powder : repeat_enable, filter_linear_mipmap;
varying vec3 world;
varying vec3 axis;

void vertex() {
    world = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    axis = normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment() {
    // Bark grain follows the true centreline of each limb. The snow shells
    // and berry clusters share one draw with the branch that supports them.
    vec3 n = normalize(axis);
    float contact = .42+.58*COLOR.r;
    float fruit = COLOR.b;
    vec3 grain = texture(powder,world.xz*1.56 + world.y*.23).rgb;
    float glaze = smoothstep(.71,.91,n.y+.16*(grain.b-.52));
    float snow = max(COLOR.g,glaze*.57)*(1.-fruit);
    vec3 ridges = texture(bark_rgb,UV).rgb;
    float rough = texture(bark_r,UV).r;
    float brine = 1.-smoothstep(.0,.68,world.y);
    vec3 bark = ridges*vec3(.69,.64,.656)*(.98-.34*brine);
    vec3 white = vec3(.862,.914,.958)*(.73+.34*grain.r+.17*grain.b);
    vec3 surface = mix(bark,vec3(.701,.167,.074),fruit);
    ALBEDO = contact*mix(surface,white,snow);
    NORMAL_MAP = texture(bark_n,UV).rgb;
    NORMAL_MAP_DEPTH = .84*(1.-snow)*(1.-fruit);
    AO = contact;
    AO_LIGHT_AFFECT = .57;
    ROUGHNESS = mix(mix(.46+.39*rough,.39,fruit),.855,snow);
    SPECULAR = .29+.18*fruit;
    EMISSION = contact*(surface*.041 + vec3(.041,.062,.1)*snow+.09*vec3(.8,.16,.069)*fruit);
}
