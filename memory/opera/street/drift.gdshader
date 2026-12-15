shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D loose_crh : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D loose_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float reflectance = 1.;
varying vec3 world;
varying vec3 axis;
void vertex() {
    world = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    axis = normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment() {
    vec3 n = normalize(axis);
    vec2 p = world.xz+world.y*vec2(.17,.33);
    vec3 sheet = texture(loose_crh,p*.91).rgb;
    vec3 grain = texture(loose_crh,vec2(-p.y,p.x)*2.34).rgb;
    vec2 slope = 2.*(texture(loose_n,p*.91).rg-vec2(.579,.581));
    vec2 fine = 2.*(texture(loose_n,vec2(-p.y,p.x)*2.34).rg-vec2(.579,.581));
    vec2 detail = .55*slope+.29*vec2(fine.y,-fine.x);
    NORMAL = mat3(VIEW_MATRIX)*normalize(n + vec3(detail.x,0.,-detail.y));
    float grains = .76+.28*sheet.r+.18*grain.r+.12*(sheet.b-.5);
    float damp = 1.-smoothstep(.0,.13,world.y+.07*(grain.b-.46));
    float shelter = .66+.34*COLOR.r;
    ALBEDO = reflectance*grains*mix(vec3(.903,.936,.984),vec3(.69,.736,.792),damp)*shelter;
    AO = shelter;
    AO_LIGHT_AFFECT = .48;
    ROUGHNESS = .829+.16*(sheet.g-.5)-.19*damp;
    SPECULAR = .26;
}
