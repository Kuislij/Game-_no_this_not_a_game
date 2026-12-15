shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

// Opaque coverage dithering keeps eyes, scarves and hair in the same depth pass.
uniform float coverage : hint_range(0.,1.) = 1.;
uniform float blink = 0.;
uniform vec3 tint = vec3(1.);
uniform float dye = 0.;
uniform float flurries = 1.;
uniform sampler2D hide_map : filter_linear_mipmap,repeat_enable;
uniform sampler2D rime_map : filter_linear_mipmap,repeat_enable;
varying vec3 local;
varying float up;
void vertex(){
    int group=int(UV.x*8.+.5);
    if(group==0)VERTEX.y+=.0125*(UV.y-.5)*blink;
    if(group==7)VERTEX.z+=.022*blink;
    local=VERTEX;
    if((group>=2&&group<=5)||group==8){
        float depth=UV.y-.5;
        local=vec3(UV2-vec2(.462,.294)*depth,depth);
    }
    up=normalize(MODEL_NORMAL_MATRIX*NORMAL).y;
}
float hash(vec2 p){
    vec3 v=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
    v+=dot(v,v.yzx+33.33);
    return fract((v.x+v.y)*v.z);
}
float frost(vec2 p){
    vec2 i=floor(p);
    vec2 f=fract(p);
    f=f*f*(3.-2.*f);
    return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),
        mix(hash(i+vec2(0.,1.)),hash(i+vec2(1.,1.)),f.x),f.y);
}
void fragment(){
    if(coverage<.997){
        float threshold=fract(52.982*.999*fract(dot(floor(FRAGCOORD.xy),vec2(.06711056,.00583715))));
        if(threshold>coverage)discard;
    }
    if(!FRONT_FACING) NORMAL=-NORMAL;
    int group=int(UV.x*8.+.5);
    vec3 p=local;
    vec2 yarn=UV2;
    vec3 color=pow(max(COLOR.rgb,vec3(.00016)),vec3(.46));
    float spec=.196;
    float rough=.82;
    float rim=.062;
    if(group==0){
        spec=.12;
        rough=.706;
        rim=.18;
    }else if(group==1){
        float strand=924.*(p.x+.321*p.y+.71*p.z)+.724*sin(77.*p.y)+2.5*sin(119.*p.z);
        color*=.893+.13*sin(strand)+.076*cos(strand*1.76)+.13*(hash(floor(yarn*vec2(531.,73.)))-.5);
        spec=.32;
        rim=.21;
        rough=.66;
    }else if(group==2||group==3||group==4){
        vec2 st=yarn*(group==2?vec2(139.,164.):vec2(226.,262.));
        vec2 dx=fwidth(st);
        float near=1.-smoothstep(.16,1.19,max(dx.x,dx.y));
        float thread=6.28318*(st.y+.73*abs(fract(st.x)-.5));
        // A series of V stitches on wool. The diagonal weave on outerwear
        // is coarser than on the gabardine trousers. Filter at oblique angles.
        float weft=.156*cos(thread)+.089*cos(6.28318*st.x);
        if(group!=2)weft=.085*cos(6.28318*st.y)*cos(3.14159*st.x)+.051*cos(3.14159*(st.y+st.x*.45));
        float grain=frost(yarn*vec2(69.,82.))-.5;
        color*=.98+.11*grain+near*(weft+.133*(hash(floor(st))-.5));
        NORMAL=normalize(NORMAL+near*vec3(.034*sin(st.x*6.28318),-.039*sin(thread),.0));
        color*=tint;
        if(group==3){
            color=mix(color,mix(color.gbr,color.brg,step(0.,dye)),abs(dye)*.78);
            color*=.95+.025*sin(p.y*89.+12.*p.x)+.024*cos(26.*p.y+21.*p.z+33.*p.x);
            rough=.842;
        }else if(group==4){
            color*=.879+.059*sin(99.*p.y+13.*p.x+sin(54.*p.x+p.z*31.));
        }else rough=.936;
        rough=clamp(rough+.12*grain-.17*near*weft,.55,.985);
    }else if(group==5||group==8){
        // The crossing pedestrian can pass within half a metre of the cat.
        // A single oblique projection keeps the leather fixed to the boot.
        vec2 st=vec2(p.x-.57*p.z,p.y+.63*p.z);
        vec4 leather=texture(hide_map,st/.196);
        vec4 weather=texture(rime_map,st/.264);
        bool sole=group==8;
        float wet=1.-smoothstep(.033,.107,p.y+.039*(weather.r-.5));
        float salt=1.-smoothstep(.001,.007,abs(p.y-.047+.024*(weather.r-.5)+.011*(weather.a-.5)));
        color*=1.064+(sole?.156:.405)*(leather.b-.5)-.174*wet+.103*(weather.a-.5);
        color+=vec3(.082,.085,.092)*salt*smoothstep(.22,.62,weather.a);
        rough=clamp((sole?.807:.595)+.42*(leather.a-.691)-.101*wet,.34,.93);
        spec=sole?.196:.366;
        rim=sole?.023:.072;
        vec2 grain=(leather.rg-.5)*(sole?.26:.87);
        vec3 change=dFdx(st.x)*cross(dFdy(VERTEX),NORMAL)+dFdy(st.x)*cross(NORMAL,dFdx(VERTEX));
        vec3 shift=dFdx(st.y)*cross(dFdy(VERTEX),NORMAL)+dFdy(st.y)*cross(NORMAL,dFdx(VERTEX));
        NORMAL=normalize(NORMAL+change*grain.x*inversesqrt(max(dot(change,change),1e-14))
                       +shift*grain.y*inversesqrt(max(dot(shift,shift),1e-14)));
    }else{
        spec=.445;
        rough=.31;
    }
    if((group>0&&group<6)||group==8){
        float slope=smoothstep(.273,.908,up);
        vec2 at=yarn;
        float flakes=frost(at*116.);
        float dust=frost(at*32.);
        float pile=smoothstep(.39,.8,dust*.67+flakes*.39);
        float weight=flurries*slope*(.025+pile*.493+.307*smoothstep(.82,.91,flakes));
        if(p.y<.85&&group!=5)weight*=.226;
        if(group==5||group==8)weight+=.423*(1.-smoothstep(-.012,.051,p.y))*dust;
        weight=clamp(weight,.0,.764);
        color=mix(color,vec3(.912,.944,.995),weight);
        rough=mix(rough,.91,weight);
    }
    if(group==0)color*=vec3(.964,.924,.907);
    if(group==4)color*=1.104;
    if(group==3)color*=1.055;
    if(group==5)color*=1.037;
    ALBEDO=OUTPUT_IS_SRGB?color:pow(color,vec3(2.2));
    // Approximate the cool bounce off the snow on shaded surfaces only.
    float bounce=(1.-smoothstep(-.26,.84,up))*.48+.52;
    float strength=group==0?.104:(group==5?.114:(group==4?.12:.057));
    vec3 fill=(color+.072)*vec3(.86,.913,1.)*bounce*strength;
    EMISSION=OUTPUT_IS_SRGB?fill:pow(fill,vec3(2.2));
    RIM=rim;
    RIM_TINT=.88;
    ROUGHNESS=rough;
    SPECULAR=spec;
}
