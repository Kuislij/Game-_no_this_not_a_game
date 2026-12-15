shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D pine_rgb : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D pine_rao : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D pine_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;

varying vec3 local;
varying vec3 axis;
varying vec3 tangent_x;
varying vec3 tangent_y;
varying vec3 tangent_z;

void vertex() {
    local = VERTEX;
    axis = normalize(MODEL_NORMAL_MATRIX*NORMAL);
    tangent_x = normalize(MODEL_MATRIX[0].xyz);
    tangent_y = normalize(MODEL_MATRIX[1].xyz);
    tangent_z = normalize(MODEL_MATRIX[2].xyz);
}
void fragment() {
    // Local axes select a different 128 px scan for each individually milled slat.
    vec3 n = normalize(axis);
    float nx = abs(dot(n,tangent_x));
    float ny = abs(dot(n,tangent_y));
    bool backrest = local.y>.474;
    float lane = backrest ? round((local.y-.531)/.10274) : round((local.z+.275)/.11);
    float shift = fract(.231*lane + (backrest ? .31 : .02));
    float up = backrest ? local.y-.531-.10274*lane : local.y-.426;
    float across = backrest ? local.z+.304+.02158*lane : local.z+.275-.11*lane;
    float v = ny>.69 ? across : up;
    vec3 tv = ny>.69 ? tangent_z : -tangent_y;
    vec3 tu = tangent_x;
    vec2 uv = vec2(.5+shift+.5*local.x,(lane+.5-v/.128)/8.);
    if (nx>.75) {
        uv.x = .33+shift+across*.56;
        uv.y = (lane+.49-up/.129)/8.;
        tu = tangent_z;
        tv = -tangent_y;
    }
    vec3 wood = texture(pine_rgb,uv).rgb;
    vec3 finish = texture(pine_rao,uv).rgb;
    vec2 detail = texture(pine_n,uv).rg*2.-1.;
    vec3 cut = detail.x*tu-detail.y*tv;
    NORMAL = mat3(VIEW_MATRIX)*normalize(n + 1.07*(cut-n*dot(n,cut)));
    float grain = finish.b;
    float rim = min(.93-abs(local.x),.0515-abs(across));
    float worn = (1.-smoothstep(.002,.012,rim))*(.34+.5*grain);
    float contact = (.58+.42*COLOR.r)*(.56+.44*finish.g);
    float strip = .96+.096*sin(19.73*lane);
    vec3 timber = mix(wood*vec3(.942,.758,.654),wood*vec3(1.19,1.06,.971),worn);
    // Exposed end grain soaks up more water than the varnished faces.
    float rings = .5+.5*cos(length(vec2(across,up)-vec2(.01,-.065))*1276.+5.7*grain);
    timber *= mix(1.,.79+rings*.22,smoothstep(.71,.95,nx));
    ALBEDO = strip*timber*contact;
    AO = contact;
    AO_LIGHT_AFFECT = .38;
    ROUGHNESS = clamp(.41+.34*(finish.r-.5)+.19*worn+.071*nx,.27,.68);
    SPECULAR = .36;
    float fresnel = pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
    EMISSION = vec3(.056,.076,.106)*contact*fresnel*(1.-.53*worn);
}
