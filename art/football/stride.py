"""Layered pose in HM08 coordinates. Plant against an advancing pitch, then
solve knees and arms in world space before converting back to bone channels.
Motion is authored here, with no external motion data or rig constraints.
"""

from math import sin, cos, tau, sqrt
import bpy
from mathutils import Matrix, Vector

AXES = Matrix(((1, 0, 0), (0, 0, -1), (0, 1, 0)))
INVERSE = AXES.transposed()


def frame(y, reference):
    y = y.normalized()
    x = reference.cross(y).normalized()
    return Matrix((x, x.cross(y) * -1.0, y)).transposed()


def axis(x, y, z):
    return Matrix.Rotation(y, 3, 'Y') @ Matrix.Rotation(z, 3, 'Z') @ Matrix.Rotation(x, 3, 'X')


def rotate(a, b):
    return a.normalized().rotation_difference(b.normalized()).to_matrix()


def knee(hip, foot, hint, a, b):
    target = foot - hip
    d = target.length
    n = target / d
    k = (d * d + a * a - b * b) / (2.0 * d)
    pole = (hint - n * hint.dot(n)).normalized()
    return hip + k * n + sqrt(max(0.000025, a * a - k * k)) * pole


def hermite(t, keys):
    for (p0, x0, m0), (p1, x1, m1) in zip(keys, keys[1:]):
        if t <= p1:
            d = p1 - p0
            u = (t - p0) / d
            return x0 + (x1 - x0) * u * u * (3.0 - 2.0 * u) + d * u * (1.0 - u) * (m0 * (1.0 - u) - m1 * u)
    return keys[-1][1]


def shoe_path(phase, side, ankle, sole):
    # Heel landing, flat contact, then a toe pivot. The support foot moves by
    # 3.24 m/cycle relative to the rig until its toe leaves the grass.
    pitch = hermite(
        phase,
        [
            (0.0, -0.084, 0.0),
            (0.059, 0.0, 0.0),
            (0.157, 0.0, 0.0),
            (0.222, 0.377, 9.3),
            (0.277, 0.935, 9.15),
            (0.361, 1.269, 1.31),
            (0.536, 1.483, 0.0),
            (0.686, 0.989, -4.06),
            (0.858, 0.161, -3.86),
            (0.95, -0.111, 0.0),
            (1.0, -0.084, 0.0),
        ],
    )
    lateral = side * hermite(
        phase,
        [
            (0.0, 0.062, 0.0),
            (0.277, 0.062, 0.0),
            (0.50, 0.124, 0.0),
            (0.769, 0.091, -0.154),
            (0.924, 0.063, -0.052),
            (1.0, 0.062, 0.0),
        ],
    )
    if phase <= 0.277:
        pivot = 0.173 if pitch > 0.0 else -0.044
        z = 0.305 - 3.24 * phase + pivot * (1.0 - cos(pitch)) + ankle * sin(pitch)
        # Support is the lowest actual point on the curved boot or a stud.
        y = max(v * sin(pitch) - h * cos(pitch) for v, h in sole) + 0.00028
    else:
        z = hermite(
            phase,
            [
                (0.277, 0.305 - 3.24 * 0.277 + 0.173 * (1.0 - cos(0.935)) + ankle * sin(0.935), -1.42),
                (0.401, -0.604, 0.0),
                (0.483, -0.528, 1.63),
                (0.632, -0.203, 2.77),
                (0.742, 0.092, 2.67),
                (0.834, 0.339, 2.21),
                (0.912, 0.439, 0.0),
                (1.0, 0.305 - 0.044 * (1.0 - cos(0.084)) - ankle * sin(0.084), -3.24),
            ],
        )
        y = hermite(
            phase,
            [
                (0.277, max(v * sin(0.935) - h * cos(0.935) for v, h in sole) + 0.00028, 1.187),
                (0.374, 0.401, 1.984),
                (0.517, 0.579, 0.0),
                (0.63, 0.527, -0.948),
                (0.742, 0.395, -1.30),
                (0.834, 0.310, -0.967),
                (0.942, 0.177, -1.51),
                (1.0, max(-v * sin(0.084) - h * cos(0.084) for v, h in sole) + 0.00028, -0.759),
            ],
        )
    return Vector((lateral, y, z)), axis(pitch, 0.064 * side, 0.0)


class Pose:
    def __init__(self, rig):
        self.rig = rig
        self.pb = rig.pose.bones
        self.rest = {b.name: INVERSE @ b.head_local for b in rig.data.bones}
        self.bind = {b.name: INVERSE @ b.matrix_local.to_3x3() for b in rig.data.bones}
        self.parent = {b.name: b.parent.name if b.parent else '' for b in rig.data.bones}
        self.along = {b.name: INVERSE @ (b.tail_local - b.head_local) for b in rig.data.bones}
        # z offsets and contact heights match the heel and toe of squad.boots.
        foot = self.rest['foot.L']
        self.sole = [(-0.052, -foot.y), (0.178, -foot.y), (0.201, 0.016 - foot.y), (0.211, 0.025 - foot.y)]
        self.previous = {}
        self.keys = set()

    def delta(self, b):
        if not b:
            return Matrix.Identity(3)
        return self.transforms[b] if b in self.transforms else self.delta(self.parent[b])

    def at(self, b):
        if b == 'root':
            return self.pelvis
        p = self.parent[b]
        return self.at(p) + self.delta(p) @ (self.rest[b] - self.rest[p])

    def set(self, b, rotation):
        self.transforms[b] = rotation

    def leg(self, s, tag, p, active):
        a, b, c = ['upperleg01' + tag, 'lowerleg01' + tag, 'foot' + tag]
        hip = self.at(a)
        u = self.rest[b] - self.rest[a]
        shin = self.rest[c] - self.rest[b]
        if active:
            ankle, roll = shoe_path(p, s, self.rest[c].y, self.sole)
        else:
            ankle = Vector((s * 0.139, self.rest[c].y, 0.055 * s))
            roll = axis(0.0, s * 0.119, 0.0)
        reach = (ankle - hip).length
        if reach > u.length + shin.length:
            print('Overreach mm', p, (reach - u.length - shin.length) * 1000)
        pole = Vector((s * (0.116 + 0.066 * sin(tau * p)), 0.0, 1.0))
        mid = knee(hip, ankle, pole, u.length, shin.length)
        di = rotate(u, mid - hip)
        ds = rotate(shin, ankle - mid)
        self.set(a, di)
        self.set(b, ds)
        self.set(c, roll)

    def arm(self, s, tag, p, active):
        a, b, c = ['upperarm01' + tag, 'lowerarm01' + tag, 'wrist' + tag]
        upper = self.rest[b] - self.rest[a]
        lower = self.rest[c] - self.rest[b]
        if active:
            # Contralateral arm drive. The forearm leads on the return stroke.
            swing = -cos(tau * (p + 0.088))
            theta = -0.152 + 0.693 * swing
            fore = 0.041 + 0.716 * (-cos(tau * (p + 0.100)))
            humerus = Vector((s * (0.246 + 0.074 * abs(swing)), -cos(theta), sin(theta))).normalized()
            forearm = Vector((-s * (0.206 + 0.232 * swing), sin(fore), cos(fore))).normalized()
            opening = 0.68 + 0.086 * cos(tau * p) + 0.067 * sin(tau * p)
        else:
            pulse = cos(tau * p)
            humerus = Vector((s * (0.241 + 0.014 * pulse), -1.0, -0.129 - 0.033 * s)).normalized()
            # Keep the relaxed left hand clear of the shorts on the inhale.
            lateral = 0.100 if s > 0 else -0.040
            forearm = Vector((lateral, -0.969, 0.26 - 0.075 * s + 0.038 * pulse)).normalized()
            opening = 0.30 + 0.033 * pulse
        ru = frame(humerus, forearm) @ frame(upper, lower).transposed()
        rf = frame(forearm, humerus) @ frame(lower, upper).transposed()
        self.set(a, ru)
        self.set(b, rf)
        hand = self.rest['finger3-1' + tag] - self.rest[c]
        index = self.rest['finger2-1' + tag] - self.rest['finger5-1' + tag]
        palm = (forearm + Vector((-0.021 * s, -0.024, 0.012))).normalized()
        up = Vector((-0.162 * s, cos(fore), -sin(fore))) if active else Vector((-0.58 * s, 0.11, 0.80))
        handrot = frame(palm, up) @ frame(hand, index).transposed()
        # Let the radius and ulna share hand pronation; avoid a hard wrist seam.
        last = 'lowerarm02' + tag
        along = self.rest[c] - self.rest[last]
        neutral = rf @ along
        twist = rotate(handrot @ along, neutral) @ handrot
        self.set(last, rf.to_quaternion().slerp(twist.to_quaternion(), 0.76).to_matrix())
        self.set(c, handrot)
        # Curl each phalanx from its bind orientation. The thumb folds across,
        # rather than toward, the index finger's final joint.
        across = (up - palm * up.dot(palm)).normalized()
        inward = palm.cross(across) * s
        for f in range(1, 6):
            for j in range(1, 4):
                name = 'finger%d-%d%s' % (f, j, tag)
                base = handrot @ self.along[name]
                if f == 1:
                    aim = (
                        palm * (0.79 + 0.22 * j) + inward * (0.85 - 0.24 * j) - across * (0.236 * j - 0.38)
                    ).normalized()
                    target = base.normalized().lerp(aim, opening).normalized()
                else:
                    bend = [0.60, 1.32, 1.86][j - 1] * (0.79 + 0.121 * (f - 2)) * opening
                    target = (
                        palm * cos(bend) + inward * sin(bend) + across * [-0.173, -0.023, 0.031, 0.087][f - 2]
                    ).normalized()
                self.set(name, rotate(base, target) @ handrot)

    def mark(self, phase, active, number):
        self.transforms = {}
        t = tau * phase
        if active:
            swing = cos(t + 0.614)
            bob = cos(2.0 * t - 1.562)
            shift = 0.019 * sin(t + 0.579)
            yaw = -0.13 * swing
            self.pelvis = Vector((shift, 0.904 - 0.050 * bob, -0.06))
            self.set('root', axis(0.015, yaw, -0.035 * sin(t + 0.43)))
            self.pelvis += Vector((0.0, 0.0, -0.003)) - (
                self.delta('root') @ (self.rest['spine05'] - self.rest['root']) - Vector((0.0, 0.011, 0.0605))
            )
            lean = 0.217 + 0.016 * sin(2.0 * t - 0.082)
            twist = 0.188 * cos(t + 0.514)
            tilt = 0.031 * sin(t - 0.523)
            self.set('spine05', axis(lean * 0.41, yaw * 0.63, tilt * 0.23))
            self.set('spine04', axis(lean * 0.59, yaw * 0.16, tilt * 0.54))
            self.set('spine03', axis(lean * 0.74, twist * 0.31, tilt * 0.71))
            self.set('spine02', axis(lean * 0.94, twist * 0.76, tilt * 0.87))
            self.set('spine01', axis(lean, twist, tilt))
            self.set('neck01', axis(0.183, twist * 0.74, tilt * 0.85))
            self.set('neck02', axis(0.145, twist * 0.49, tilt * 0.64))
            self.set('neck03', axis(0.092, twist * 0.33, tilt * 0.41))
            self.set('head', axis(0.045 + 0.017 * cos(2.0 * t - 0.787), 0.058 * cos(t + 0.34), 0.023 * sin(t + 0.31)))
            # Keep the gaze fixed downfield while the head counter-rotates.
            breath = 0.5 + 0.5 * cos(t - 0.271)
            blink = 0.0
            glance = -0.046 * cos(t + 0.375) + 0.011 * sin(2 * t)
            self.set('jaw', self.delta('head') @ axis(-0.006 + 0.022 * breath, 0.0, 0.0))
        else:
            breath = 0.5 + 0.5 * cos(t)
            self.pelvis = Vector((0.011 + 0.004 * sin(t), 0.961 + 0.004 * breath, -0.058))
            self.set('root', axis(0.0, -0.038, 0.0))
            self.set('spine04', axis(0.013, 0.012, 0.007))
            self.set('spine02', axis(0.035 - 0.018 * breath, 0.019, 0.012))
            self.set('spine01', axis(0.035 - 0.038 * breath, 0.033, 0.019))
            self.set('neck02', axis(0.049, 0.074 * sin(t - 0.419), -0.004))
            self.set('head', axis(0.026 + 0.019 * sin(t - 0.4), 0.182 * sin(t - 0.139), -0.018 + 0.019 * cos(t)))
            blink = hermite(
                phase,
                [
                    (0.0, 0.0, 0.0),
                    (0.582, 0.0, 0.0),
                    (0.604, 1.0, 0.0),
                    (0.615, 1.0, 0.0),
                    (0.655, 0.0, 0.0),
                    (1.0, 0.0, 0.0),
                ],
            )
            glance = 0.083 * sin(t + 0.49) - 0.041 * cos(2 * t - 0.38)
            self.set('jaw', self.delta('head') @ axis(-0.034 + 0.015 * breath, 0.0, 0.0))
        head = self.delta('head')
        self.set('oris05', head @ axis(0.081 - 0.156 * breath, 0.0, 0.016 * sin(t)))
        self.set('oris01', self.delta('jaw') @ axis(-0.078 + 0.057 * breath, 0.0, 0.0))
        for s, tag in [(1, '.L'), (-1, '.R')]:
            self.set('oris03' + tag, head @ axis(0.072 - 0.10 * breath + 0.024 * s, 0.0, 0.024 * s))
            self.set('eye' + tag, head @ axis(-0.016 + 0.009 * sin(t - 0.23), glance - 0.015 * s, 0.0))
            self.set('orbicularis03' + tag, head @ axis(0.404 * blink + 0.018 * sin(t), 0.0, 0.0))
            self.set('orbicularis04' + tag, head @ axis(-0.101 * blink, 0.0, 0.0))
            self.set('oculi01' + tag, head @ axis(0.0, 0.0, 0.045 * s * (breath - 0.58 - 0.6 * blink)))
        for s, tag in [(1, '.L'), (-1, '.R')]:
            p = (phase + (0.5 if s < 0 else 0.0)) % 1.0
            self.leg(s, tag, p, active)
            self.arm(s, tag, p, active)
        root = self.pb['root']
        root.location = self.bind['root'].transposed() @ (self.pelvis - self.rest['root'])
        root.keyframe_insert(data_path='location', frame=number, group='root')
        for b, transform in self.transforms.items():
            basis = self.bind[b]
            parent = self.delta(self.parent[b])
            rot = (basis.transposed() @ parent.transposed() @ transform @ basis).to_quaternion()
            if b in self.previous and self.previous[b].dot(rot) < 0:
                rot.negate()
            self.previous[b] = rot
            pose = self.pb[b]
            pose.rotation_mode = 'QUATERNION'
            pose.rotation_quaternion = rot
            pose.keyframe_insert(data_path='rotation_quaternion', frame=number, group=b)


def animate(rig):
    scene = bpy.context.scene
    scene.render.fps = 50
    scene.render.fps_base = 1.0
    scene.frame_start = 1
    scene.frame_end = 37
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.select_all(action='DESELECT')
    rig.select_set(True)
    rig.animation_data_create()
    for name, length, step in [('Idle', 150, 5), ('Run', 36, 1)]:
        for b in rig.pose.bones:
            b.matrix_basis = Matrix.Identity(4)
        act = bpy.data.actions.new(name)
        rig.animation_data.action = act
        act.use_fake_user = True
        pose = Pose(rig)
        marks = set(range(0, length + 1, step))
        if name == 'Idle':
            marks.update(range(86, 100))
        for k in sorted(marks):
            pose.mark(k / length, name == 'Run', k + 1)
        for f in act.fcurves:
            for k in f.keyframe_points:
                k.interpolation = 'LINEAR'
    scene.frame_set(1)
