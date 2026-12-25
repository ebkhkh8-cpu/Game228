extends Node3D

const SPEED := 5.0
var player: CharacterBody3D
var camera: Camera3D
var yaw := 0.0
var pitch := -0.15
var move_input := Vector2.ZERO
var move_finger := -1
var look_finger := -1
var move_origin := Vector2.ZERO
var last_look := Vector2.ZERO
var ammo := 24
var weapon := 0
var targets: Array[Node3D] = []
var hud: Label
var stamina := 100.0
var sprint_enabled := false
var day_clock := 0.5
var day_brightness := 1.0
var world_environment: Environment
var sun_light: DirectionalLight3D
var street_lights: Array[OmniLight3D] = []
var animation_clock := 0.0
var player_visual: Node3D
var player_left_leg: MeshInstance3D
var player_right_leg: MeshInstance3D
var player_left_arm: MeshInstance3D
var player_right_arm: MeshInstance3D
var target_visuals: Array[MeshInstance3D] = []

func _ready() -> void:
    _world()
    _player()
    _ui()
    for i in range(5):
        var target := StaticBody3D.new()
        var collision := CollisionShape3D.new()
        var capsule_shape := CapsuleShape3D.new()
        capsule_shape.radius = 0.42
        capsule_shape.height = 1.8
        collision.shape = capsule_shape
        target.add_child(collision)
        var visual := MeshInstance3D.new()
        var mesh := CapsuleMesh.new()
        mesh.radius = 0.42
        mesh.height = 1.8
        visual.mesh = mesh
        var mat := StandardMaterial3D.new()
        mat.albedo_color = Color(0.45, 0.20, 0.16)
        visual.material_override = mat
        target.add_child(visual)
        target_visuals.append(visual)
        var head := MeshInstance3D.new()
        var head_mesh := SphereMesh.new()
        head_mesh.radius = 0.22
        head_mesh.height = 0.44
        head.mesh = head_mesh
        head.position = Vector3(0, 0.78, 0)
        var head_material := StandardMaterial3D.new()
        head_material.albedo_color = Color(0.30, 0.34, 0.34)
        head_material.roughness = 0.88
        head.material_override = head_material
        target.add_child(head)
        target.position = Vector3(i * 4 - 8, 0.9, -12 - (i % 2) * 7)
        add_child(target)
        targets.append(target)

func _world() -> void:
    var env := WorldEnvironment.new()
    var e := Environment.new()
    e.background_mode = Environment.BG_SKY
    e.sky = Sky.new()
    e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    e.ambient_light_color = Color(0.48, 0.53, 0.60)
    e.ambient_light_energy = 0.7
    e.fog_enabled = true
    e.fog_light_color = Color(0.40, 0.45, 0.49)
    e.fog_density = 0.004
    world_environment = e
    env.environment = e
    add_child(env)
    sun_light = DirectionalLight3D.new()
    sun_light.rotation_degrees = Vector3(-25, -30, 0)
    sun_light.shadow_enabled = true
    add_child(sun_light)
    _block(Vector3(0, -0.6, 0), Vector3(100, 1, 100), Color(0.16, 0.18, 0.16), true)
    _block(Vector3(0, -0.02, 0), Vector3(12, 0.06, 100), Color(0.08, 0.09, 0.10), false)
    for i in range(-4, 5):
        _block(Vector3(i * 11, 3, -18), Vector3(7, 6, 9), Color(0.22, 0.24, 0.23), true)
        _block(Vector3(i * 11 + 5, 2, 16), Vector3(5, 4, 8), Color(0.19, 0.21, 0.20), true)
    for i in range(16):
        _block(Vector3(float((i * 17) % 35) - 17, 0.7, float((i * 23) % 80) - 40), Vector3(2.2, 1.4, 1.2), Color(0.29, 0.30, 0.28), true)
    _build_street_lamps()

func _build_street_lamps() -> void:
    street_lights.clear()
    for z in range(-36, 37, 18):
        _add_street_lamp(Vector3(-7.2, 0, float(z)))
        _add_street_lamp(Vector3(7.2, 0, float(z)))

func _add_street_lamp(origin: Vector3) -> void:
    var lamp_root := Node3D.new()
    lamp_root.position = origin
    var pole := MeshInstance3D.new()
    var pole_mesh := CylinderMesh.new()
    pole_mesh.top_radius = 0.055
    pole_mesh.bottom_radius = 0.11
    pole_mesh.height = 4.6
    pole.mesh = pole_mesh
    pole.position.y = 2.3
    var pole_material := StandardMaterial3D.new()
    pole_material.albedo_color = Color(0.11, 0.13, 0.14)
    pole_material.metallic = 0.65
    pole_material.roughness = 0.62
    pole.material_override = pole_material
    lamp_root.add_child(pole)

    var direction := 1.0 if origin.x < 0.0 else -1.0
    var arm := MeshInstance3D.new()
    var arm_mesh := BoxMesh.new()
    arm_mesh.size = Vector3(1.0, 0.10, 0.10)
    arm.mesh = arm_mesh
    arm.position = Vector3(direction * 0.43, 4.42, 0)
    arm.material_override = pole_material
    lamp_root.add_child(arm)

    var fixture := MeshInstance3D.new()
    var fixture_mesh := SphereMesh.new()
    fixture_mesh.radius = 0.17
    fixture_mesh.height = 0.28
    fixture.mesh = fixture_mesh
    fixture.position = Vector3(direction * 0.88, 4.34, 0)
    var fixture_material := StandardMaterial3D.new()
    fixture_material.albedo_color = Color(1.0, 0.78, 0.52)
    fixture_material.emission_enabled = true
    fixture_material.emission = Color(1.0, 0.58, 0.24)
    fixture_material.emission_energy_multiplier = 0.35
    fixture.material_override = fixture_material
    lamp_root.add_child(fixture)

    var light := OmniLight3D.new()
    light.position = fixture.position
    light.light_color = Color(1.0, 0.72, 0.48)
    light.omni_range = 13.0
    light.light_energy = 0.0
    light.shadow_enabled = false
    lamp_root.add_child(light)
    street_lights.append(light)
    add_child(lamp_root)

func _block(pos: Vector3, size: Vector3, color: Color, solid: bool) -> void:
    var root: Node3D
    if solid:
        var body := StaticBody3D.new()
        var collision := CollisionShape3D.new()
        var shape := BoxShape3D.new()
        shape.size = size
        collision.shape = shape
        body.add_child(collision)
        root = body
    else:
        root = Node3D.new()
    var visual := MeshInstance3D.new()
    var box := BoxMesh.new()
    box.size = size
    visual.mesh = box
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = 0.95
    visual.material_override = material
    root.add_child(visual)
    root.position = pos
    add_child(root)

func _player() -> void:
    player = CharacterBody3D.new()
    player.position = Vector3(0, 1.1, 8)
    var collision := CollisionShape3D.new()
    var shape := CapsuleShape3D.new()
    shape.radius = 0.4
    shape.height = 1.8
    collision.shape = shape
    player.add_child(collision)

    player_visual = Node3D.new()
    player.add_child(player_visual)
    _make_capsule_part(player_visual, 0.31, 1.12, Vector3(0, 0.04, 0), Color(0.10, 0.16, 0.17))
    player_left_leg = _make_capsule_part(player_visual, 0.14, 0.74, Vector3(-0.17, -0.55, 0), Color(0.07, 0.10, 0.11))
    player_right_leg = _make_capsule_part(player_visual, 0.14, 0.74, Vector3(0.17, -0.55, 0), Color(0.07, 0.10, 0.11))
    player_left_arm = _make_capsule_part(player_visual, 0.11, 0.72, Vector3(-0.40, 0.02, 0), Color(0.12, 0.18, 0.19))
    player_right_arm = _make_capsule_part(player_visual, 0.11, 0.72, Vector3(0.40, 0.02, 0), Color(0.12, 0.18, 0.19))
    player_left_arm.rotation.z = deg_to_rad(-18)
    player_right_arm.rotation.z = deg_to_rad(18)

    var head := MeshInstance3D.new()
    var head_mesh := SphereMesh.new()
    head_mesh.radius = 0.22
    head_mesh.height = 0.44
    head.mesh = head_mesh
    head.position = Vector3(0, 0.78, 0)
    var head_material := StandardMaterial3D.new()
    head_material.albedo_color = Color(0.30, 0.37, 0.38)
    head_material.metallic = 0.12
    head_material.roughness = 0.72
    head.material_override = head_material
    player_visual.add_child(head)

    var backpack := MeshInstance3D.new()
    var backpack_mesh := BoxMesh.new()
    backpack_mesh.size = Vector3(0.43, 0.52, 0.22)
    backpack.mesh = backpack_mesh
    backpack.position = Vector3(0, 0.03, 0.31)
    var backpack_material := StandardMaterial3D.new()
    backpack_material.albedo_color = Color(0.055, 0.075, 0.08)
    backpack_material.roughness = 0.95
    backpack.material_override = backpack_material
    player_visual.add_child(backpack)
    add_child(player)

    var pivot := Node3D.new()
    pivot.position.y = 0.6
    player.add_child(pivot)
    camera = Camera3D.new()
    camera.position = Vector3(0, 2.0, 5.8)
    camera.rotation.x = deg_to_rad(-12)
    camera.current = true
    pivot.add_child(camera)

func _make_capsule_part(parent: Node3D, radius: float, height: float, part_position: Vector3, color: Color) -> MeshInstance3D:
    var part := MeshInstance3D.new()
    var part_mesh := CapsuleMesh.new()
    part_mesh.radius = radius
    part_mesh.height = height
    part.mesh = part_mesh
    part.position = part_position
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = 0.86
    part.material_override = material
    parent.add_child(part)
    return part

func _ui() -> void:
    var layer := CanvasLayer.new()
    add_child(layer)
    var root := Control.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    layer.add_child(root)
    hud = Label.new()
    hud.position = Vector2(22, 18)
    hud.add_theme_font_size_override("font_size", 22)
    root.add_child(hud)
    var cross := Label.new()
    cross.text = "+"
    cross.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
    cross.position = Vector2(-8, -16)
    cross.add_theme_font_size_override("font_size", 28)
    root.add_child(cross)
    _button(root, "FIRE", Vector2(-145, -145), Vector2(110, 78), _fire)
    _button(root, "RELOAD", Vector2(-270, -105), Vector2(105, 60), _reload)
    _button(root, "JUMP", Vector2(-145, -55), Vector2(90, 60), _jump)
    _button(root, "SWAP", Vector2(-270, -35), Vector2(90, 60), _swap)
    _button(root, "RUN", Vector2(-385, -145), Vector2(105, 78), _toggle_sprint)
    var hint := Label.new()
    hint.text = "LEFT: MOVE     RIGHT: LOOK"
    hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
    hint.position = Vector2(20, -35)
    root.add_child(hint)
    _status()

func _button(root: Control, title: String, offset: Vector2, dimensions: Vector2, callback: Callable) -> void:
    var b := Button.new()
    b.text = title
    b.size = dimensions
    b.anchor_left = 1
    b.anchor_right = 1
    b.anchor_top = 1
    b.anchor_bottom = 1
    b.position = offset
    b.add_theme_font_size_override("font_size", 18)
    b.pressed.connect(callback)
    root.add_child(b)

func _input(event: InputEvent) -> void:
    var screen_width := get_viewport().get_visible_rect().size.x
    if event is InputEventScreenTouch:
        if event.pressed:
            if event.position.x < screen_width * 0.45 and move_finger == -1:
                move_finger = event.index
                move_origin = event.position
                move_input = Vector2.ZERO
            elif look_finger == -1:
                look_finger = event.index
                last_look = event.position
        else:
            if event.index == move_finger:
                move_finger = -1
                move_input = Vector2.ZERO
            if event.index == look_finger:
                look_finger = -1
    elif event is InputEventScreenDrag:
        if event.index == move_finger:
            move_input = (event.position - move_origin).limit_length(85) / 85.0
        elif event.index == look_finger:
            var look_delta: Vector2 = event.position - last_look
            yaw -= look_delta.x * 0.003
            pitch = clampf(pitch - look_delta.y * 0.003, -0.65, 0.18)
            last_look = event.position
            player.rotation.y = yaw
            camera.rotation.x = pitch
    elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
        yaw -= event.relative.x * 0.003
        pitch = clampf(pitch - event.relative.y * 0.003, -0.65, 0.18)
        player.rotation.y = yaw
        camera.rotation.x = pitch

func _process(delta: float) -> void:
    animation_clock += delta
    day_clock = fposmod(day_clock + delta / 360.0, 1.0)
    day_brightness = clampf(0.5 + 0.5 * cos((day_clock - 0.5) * TAU), 0.12, 1.0)
    sun_light.light_energy = 0.12 + day_brightness * 0.88
    sun_light.rotation_degrees.x = -25.0 - (1.0 - day_brightness) * 130.0
    world_environment.ambient_light_energy = 0.22 + day_brightness * 0.48
    world_environment.fog_density = 0.003 + (1.0 - day_brightness) * 0.003
    var night_lamp_energy := clampf((0.62 - day_brightness) * 2.0, 0.0, 1.1)
    for street_light in street_lights:
        if is_instance_valid(street_light):
            street_light.light_energy = night_lamp_energy
    if not is_instance_valid(player_visual):
        return
    var moving := move_input.length() > 0.08
    moving = moving or Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_A)
    moving = moving or Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_D)
    var blend := clampf(delta * 12.0, 0.0, 1.0)
    var gait := sin(animation_clock * 10.5) * 0.46 if moving else 0.0
    player_left_leg.rotation.x = lerpf(player_left_leg.rotation.x, gait, blend)
    player_right_leg.rotation.x = lerpf(player_right_leg.rotation.x, -gait, blend)
    player_left_arm.rotation.x = lerpf(player_left_arm.rotation.x, -gait * 0.58, blend)
    player_right_arm.rotation.x = lerpf(player_right_arm.rotation.x, gait * 0.58, blend)
    var bob_amount := 0.035 if moving else 0.008
    var bob_speed := 10.5 if moving else 1.8
    player_visual.position.y = sin(animation_clock * bob_speed) * bob_amount
    player_visual.rotation.z = lerpf(player_visual.rotation.z, -move_input.x * 0.035, blend)
    for i in range(target_visuals.size()):
        var target_visual := target_visuals[i]
        if is_instance_valid(target_visual):
            target_visual.rotation.z = sin(animation_clock * 1.15 + float(i)) * 0.018
    if is_instance_valid(hud):
        _status()

func _physics_process(delta: float) -> void:
    var input := move_input
    if Input.is_key_pressed(KEY_W): input.y -= 1
    if Input.is_key_pressed(KEY_S): input.y += 1
    if Input.is_key_pressed(KEY_A): input.x -= 1
    if Input.is_key_pressed(KEY_D): input.x += 1
    var direction := (player.transform.basis * Vector3(input.x, 0, input.y)).normalized()
    var moving := input.length() > 0.08
    var current_speed := SPEED
    if sprint_enabled and moving and stamina > 0.0:
        current_speed = SPEED * 1.55
        stamina = maxf(0.0, stamina - 24.0 * delta)
        if stamina <= 0.0:
            sprint_enabled = false
    else:
        stamina = minf(100.0, stamina + 16.0 * delta)
    player.velocity.x = direction.x * current_speed
    player.velocity.z = direction.z * current_speed
    if not player.is_on_floor():
        player.velocity.y -= 22.0 * delta
    player.move_and_slide()

func _fire() -> void:
    if weapon == 1:
        _melee()
        return
    if weapon == 2:
        _throw()
        return
    if ammo <= 0:
        _reload()
        return
    ammo -= 1
    var start := camera.global_position
    var finish := start + -camera.global_transform.basis.z * 70.0
    var query := PhysicsRayQueryParameters3D.create(start, finish)
    query.exclude = [player]
    var hit := get_world_3d().direct_space_state.intersect_ray(query)
    _remove_hit_target(hit)
    _status()

func _remove_hit_target(hit: Dictionary) -> void:
    if hit.is_empty():
        return
    var victim: Node = hit.get("collider")
    if targets.has(victim):
        targets.erase(victim)
        victim.queue_free()

func _melee() -> void:
    var nearest: Node3D = null
    var nearest_distance := 2.4
    for target in targets:
        if is_instance_valid(target):
            var distance := player.global_position.distance_to(target.global_position)
            if distance < nearest_distance:
                nearest = target
                nearest_distance = distance
    if nearest != null:
        targets.erase(nearest)
        nearest.queue_free()
    _status()

func _throw() -> void:
    # Arcade-style fictional projectile: a short-range glowing pulse.
    var start := camera.global_position
    var finish := start + -camera.global_transform.basis.z * 18.0
    var query := PhysicsRayQueryParameters3D.create(start, finish)
    query.exclude = [player]
    _remove_hit_target(get_world_3d().direct_space_state.intersect_ray(query))
    _status()

func _reload() -> void:
    ammo = 24
    _status()

func _jump() -> void:
    if player.is_on_floor():
        player.velocity.y = 7.0

func _swap() -> void:
    weapon = (weapon + 1) % 3
    _status()

func _toggle_sprint() -> void:
    sprint_enabled = not sprint_enabled
    _status()

func _status() -> void:
    var names := ["RIFLE", "MELEE", "THROW"]
    var phase := "NIGHT" if day_brightness < 0.32 else "DAY"
    hud.text = "DEAD ZONE   |   %s   |   HP 100   |   STA %03d   |   %s   |   AMMO %02d   |   TARGETS %d" % [phase, int(stamina), names[weapon], ammo, targets.size()]
