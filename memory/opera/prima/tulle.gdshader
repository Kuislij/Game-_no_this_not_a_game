shader_type spatial;
render_mode cull_disabled, depth_draw_never;

#include "res://memory/opera/prima/drape.gdshaderinc"
void vertex() {
    drape(VERTEX,NORMAL,UV2.y,0.);
}

void fragment() {
    NORMAL=faceforward(NORMAL,-VIEW,NORMAL);
    vec4 silk_sample=texture(silk,UV*vec2(8.7,1.32))-.5;
    vec3 dye=pow(max(COLOR.rgb,vec3(.00004)),vec3(.4545));
    float border=1.-smoothstep(.002,.021,UV.y);
    float oblique=1.-abs(dot(NORMAL,VIEW));
    dye*=(.657+.061*border)*(1.+.17*silk_sample.a);
    ALBEDO=OUTPUT_IS_SRGB?dye:pow(dye,vec3(2.2));
    NORMAL_MAP=vec3(.5+silk_sample.rg*.117,1.);

    ROUGHNESS=.726+.125*silk_sample.b;
    SPECULAR=.106;
    ALPHA=.262+.156*oblique+.246*border+.159*silk_sample.a;
}

void light() {
    vec3 irradiance=ATTENUATION*LIGHT_COLOR/PI;
    float incidence=dot(NORMAL,LIGHT);
    float diffuse=.44*max(incidence,.0)+.166*abs(incidence)+.058;
    DIFFUSE_LIGHT+=irradiance*diffuse;
    float nap=pow(1.-abs(dot(NORMAL,VIEW)),3.);
    SPECULAR_LIGHT+=irradiance*ALBEDO*nap*.046;
}
