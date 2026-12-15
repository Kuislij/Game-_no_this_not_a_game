extends SceneTree
## Deterministic check for the six pedestrian rigs after Blender export and Godot import.
const Actor=preload("res://memory/opera/patrons/patron.gd")
const DT:=1./60.
var _contacts:=[0,0,0,0,0,0]
var _failed:=false

func _initialize():
    _exercise.call_deferred()

func _test(condition:bool,what:String):
    if not condition:
        _failed=true
        push_error(what)

func _step(point:Vector3,yaw:float,side:int,kind:int):
    _contacts[kind]+=1
    _test(point.is_finite() and absf(point.y)<.001 and is_finite(yaw),"step off the ground")
    _test(side in [-1,1],"bad foot index")

func _exercise():
    var camera:=Camera3D.new()
    root.add_child(camera)
    camera.position=Vector3(.0,.51,1.4)
    for i in 6:
        var p:=Actor.new()
        root.add_child(p)
        p.prop=["","umbrella","flowers","","",""][i]
        p.build(i,5)
        p.foot.connect(_step.bind(i))
        _test(p.rig.get_bone_count()==16,"incomplete skeleton")
        var rise:=.0
        for f in 180:
            p.rotation.y=f*DT*.41
            p.position-=p.basis.z*1.1*DT
            p.tick(DT,1.1,Vector3(0,0,-1.))
            for side in [-1,1]:
                var sole:=p.sole(side)
                rise=maxf(rise,sole.y)
                _test(sole.is_finite() and sole.y>=-.001 and sole.y<.15,"bad sole position")
                _test(p.grip(side).is_finite(),"bad wrist position")
        _test(rise>.06 and _contacts[i]>=5,"incomplete gait")
        p.position=Vector3.ZERO
        p.rotation.y=0.
        for pose in ["idle","listen","talk","wave","cat"]:
            for f in 24:
                p.tick(DT,0.,Vector3(0,0,-1.),pose)
            for bone in 16:
                _test(p.rig.get_bone_global_pose(bone).is_finite(),"invalid "+pose)
        _test(p.fade==0. and not p.actor.visible,"actor hides the cat")
        p.position.x=.48
        for f in 12:p.tick(DT,.0,Vector3(0,0,-1.))
        _test(p.fade==1. and p.actor.visible,"dithering at the edge")
        p.free()
    print("Sole contacts in three seconds ",_contacts)
    print("Winter pedestrian check ", "FAILED" if _failed else "OK")
    quit(1 if _failed else 0)
