shader_type spatial;
render_mode cull_disabled, shadows_disabled;

#include "res://memory/opera/prima/drape.gdshaderinc"
varying flat float kind;

void vertex() {
    kind = floor(UV2.x*16.+.5);
    if (kind >= 7. && kind <= 10.) {
        drape(VERTEX,NORMAL,UV2.y,step(8.5,kind));
    }
}

void fragment() {
    // GLES3 may have already flipped a back face. Resolve the visible
    // side once, also on the reverse of a ribbon or a pleat.
    if (kind!=0. && kind!=6.) NORMAL=faceforward(NORMAL,-VIEW,NORMAL);
    vec3 dye=pow(max(COLOR.rgb,vec3(.00004)),vec3(.4545));
    float rough=.64;
    vec2 scale_factor=kind>=7. ? vec2(7.5,1.3) : vec2(2.84,1.62);
    vec4 swatch=texture(silk,UV*scale_factor)-.5;
    float weave=.09;
    if (kind==0.) {
        dye*=vec3(.706,.731,.751);
        rough=.707+.084*swatch.b;
        weave=.016;
    } else if (kind==3.) {
        dye*=.868;
        rough=.485;
        weave=.116;
    } else if (kind==4. || kind==10.) {
        rough=.369+.09*swatch.b;
        METALLIC=.28;
        dye*=.846;
    } else if (kind==5.) {
        rough=.271;
        weave=.01;
    } else if (kind==6.) {
        dye*=vec3(.607,.61,.638);
        rough=.754;
    } else if (kind==11.) {
        dye*=.754;
        rough=.846;
        weave=.143;
    } else {
        float gloss=kind==1. || kind==9. ? 1. : 0.;
        dye*=(kind==7. ? .551 : .647)*(1.+.184*swatch.a);
        rough=.719-.255*gloss+.245*swatch.b;
        weave=.166;
    }
    NORMAL_MAP=vec3(.5+swatch.rg*weave,1.);
    ALBEDO=OUTPUT_IS_SRGB?dye:pow(dye,vec3(2.2));
    ROUGHNESS=rough;
    SPECULAR=.135;
}

void light() {
    vec3 irradiance=ATTENUATION*LIGHT_COLOR/PI;
    float incidence=dot(NORMAL,LIGHT);
    float facing=max(incidence,.0);
    float half_angle=max(.0,dot(NORMAL,normalize(LIGHT+VIEW)));
    float response=facing*.876;
    float highlight=.036;
    if (kind==0. || kind==6.) {
        // A broad terminator for skin. Warm reflected light reaches the
        // underside of the hand and softens the transition below the chin.
        response=.378*(incidence+sqrt(incidence*incidence+.103));
        irradiance*=mix(vec3(1.13,.934,.913),vec3(1.),smoothstep(-.4,.51,incidence));
        highlight=.011;
    } else if (kind==7. || kind==9.) {
        // Recesses of a fold receive a little light through the facing.
        response=.573*facing+.117*abs(incidence)+.026;
        highlight=.022;
    } else if (kind==4. || kind==10. || kind==5.) {
        highlight=.361;
    } else if (kind==3.) {
        highlight=.055;
    }
    DIFFUSE_LIGHT+=irradiance*response;
    vec3 glint=mix(vec3(1.),ALBEDO,METALLIC);
    float gloss=mix(96.,8.,ROUGHNESS);
    SPECULAR_LIGHT+=irradiance*glint*highlight*pow(half_angle,gloss)*facing;
}
