// The skinned torso remains the reference frame. Inputs are in Skeleton3D
// space and are sampled from the same clock as the Snowbound action.
uniform sampler2D silk : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float beat = .0;
uniform float spin = .0;
uniform float lift = .0;
uniform vec3 hips = vec3(.0);
uniform vec3 thigh_l = vec3(.0,-1.,.0);
uniform vec3 thigh_r = vec3(.0,-1.,.0);

float leg_lift(vec2 axis, vec3 thigh, float radius) {
    vec3 leg = normalize(thigh);
    float raised = smoothstep(-.56,.075,leg.y);
    float spread = dot(axis,leg.xz / max(.001,length(leg.xz)));
    float cover = smoothstep(.36,.963,spread);
    return cover*raised*(.156+.24*leg.y+.026*(1.-radius));
}

void drape(inout vec3 p, inout vec3 normal, float r, float trim) {
    vec2 d = p.xz - hips.xz;
    float rim = smoothstep(.134,.49,r);
    float drag = clamp(spin,-8.,8.)*rim;
    float yaw = -.019*drag;
    mat2 turn = mat2(vec2(cos(yaw),-sin(yaw)),vec2(sin(yaw),cos(yaw)));
    vec2 axis = turn*d/max(.0001,length(d));
    float high = max(leg_lift(axis,thigh_l,rim),leg_lift(axis,thigh_r,rim));
    high *= mix(.893,.712,trim);
    float wind = .00043*drag*drag;
    float flutter = (.009+.0017*abs(drag))*sin(beat*5.7+d.x*8.8+d.y*6.6-r*4.);
    float rise = high*smoothstep(.136,.403,r) + rim*(wind+.026*lift+flutter);
    p.xz = hips.xz + turn*d - axis*rise*(.058+.31*high);
    p.y += rise;
    normal.xz = turn*normal.xz-axis*(2.5*rise*normal.y);
    normal = normalize(normal);
}
