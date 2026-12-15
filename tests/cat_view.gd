extends SceneTree

var cat:Node3D
var camera:Camera3D
func _initialize() -> void:
    run.call_deferred()

func shoot(name:String,origin:Vector3,target:Vector3) -> void:
    camera.global_position = origin
    camera.look_at(target)
    await process_frame
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png('res://build/cat_'+name+'.png')

func run() -> void:
    root.mode = Window.MODE_WINDOWED
    root.size = Vector2i(1280,720)
    var light := DirectionalLight3D.new()
    light.rotation = Vector3(-1.0, 2.3, 0)
    light.light_energy = .95
    light.light_color = Color('fff1e0')
    light.shadow_enabled = true
    light.directional_shadow_max_distance = 3.0
    light.shadow_bias = .018
    light.shadow_normal_bias = .9
    root.add_child(light)
    var back := DirectionalLight3D.new()
    back.rotation = Vector3(-.25, -.8, 0)
    back.light_energy = .58
    back.light_color = Color('fff9dd')
    root.add_child(back)
    var floor_node := MeshInstance3D.new()
    floor_node.mesh = PlaneMesh.new()
    floor_node.mesh.size = Vector2(8,8)
    root.add_child(floor_node)
    camera = Camera3D.new()
    camera.near = .01
    camera.fov = 35
    root.add_child(camera)
    camera.environment = Environment.new()
    camera.environment.background_mode = Environment.BG_COLOR
    camera.environment.background_color = Color('d7e1eb')
    camera.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    camera.environment.ambient_light_color = Color('cedcf2')
    camera.environment.ambient_light_energy = .41
    if ResourceLoader.exists('res://memory/cat/hero.tscn'):
        cat = load('res://memory/cat/hero.tscn').instantiate()
    else:
        cat = load('res://memory/cat/ginger.glb').instantiate()
    root.add_child(cat)
    var rig:Skeleton3D=cat.find_children('*','Skeleton3D')[0]
    print(cat.get_tree_string_pretty())
    print('Rest transforms: ',rig.get_bone_name(0),' ',rig.get_bone_rest(0),' ',rig.global_basis)
    print(rig.get_concatenated_bone_names())
    for mesh in cat.find_children('*','MeshInstance3D'):

        print(mesh.name,' ',mesh.mesh.surface_get_material(0).resource_name, ' ', mesh.mesh.surface_get_format(0), mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR][0],mesh.mesh.surface_get_material(0).vertex_color_use_as_albedo)
    if cat.has_method('pose'): cat.pose(.01,0,-1,'')
    await shoot('side',Vector3(.88,.31,.05),Vector3(0,.202,.04))
    await shoot('near',Vector3(.17,.315,-.64),Vector3(0,.282,-.235))
    await shoot('back',Vector3(-.26,.46,1.08),Vector3(0,.214,.0))
    await shoot('front',Vector3(-.54,.35,-.67),Vector3(0,.195,-.036))
    if cat.has_method('pose'):
        for i in range(32):
            cat.pose(.025,1.14,-1,'')
            if i>=16 and i%2==0:
                await shoot('walk'+str(i),Vector3(.88,.28,.05),Vector3(0,.202,.04))
        for i in range(13):
            cat.pose(.035,1.14,i/12.0,'')
            if i%3==0:
                await shoot('air'+str(i),Vector3(.88,.28,.05),Vector3(0,.202,.04))
    quit()



