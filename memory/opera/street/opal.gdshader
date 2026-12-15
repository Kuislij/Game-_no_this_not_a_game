shader_type spatial;
render_mode unshaded, specular_disabled, shadows_disabled;
uniform sampler2D frost : repeat_enable, filter_linear_mipmap;
uniform bool lamps = true;
varying vec3 world;
void vertex() {
    world = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment() {
    // Every hexagonal lantern has six cut glass panels with a recessed border.
    vec2 q = 2.*UV-1.;
    float edge = min(1.-abs(q.x),1.-abs(q.y));
    float soft = smoothstep(.018,.39,edge);
    float base = smoothstep(-.85,.65,q.y);
    float frontal = clamp(dot(normalize(NORMAL),normalize(VIEW)),0.,1.);
    vec2 st = vec2(world.x-world.z,-world.y);
    float grit = texture(frost,st*3.86).r-.51;
    float wax = texture(frost,st*1.19).b-.49;
    float core = exp(-1.56*q.x*q.x-2.27*q.y*q.y)*(.69+.31*frontal);
    float ribs = cos(50.2655*UV.x+.43*wax)*(1.-smoothstep(.018,.086,fwidth(UV.x)));
    vec3 skin = mix(vec3(.69,.326,.124),vec3(1.,.879,.601),soft);
    vec3 amber = mix(skin,vec3(1.18,1.09,.922),core);
    amber *= (.85+.16*frontal+.064*base+.027*ribs+.138*grit+.107*wax);
    amber *= 1.+.19*smoothstep(8.,22.,distance(CAMERA_POSITION_WORLD,world));
    ALBEDO = lamps ? amber : vec3(.175,.214,.251)*(.66+.39*soft+.115*grit);
}
