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
var first_person_arms: Node3D
var weapon_model: Node3D
var muzzle_flash: OmniLight3D
var recoil_amount := 0.0
var anomalies: Array[Node3D] = []
var artifacts := 0
var radiation_level := 0.0
var anomaly_status := "CLEAR"
var geiger_label: Label
var artifact_label: Label
var anomaly_label: Label
var scan_pulse := 0.0
var hunger := 100.0
var hydration := 100.0
var sleepiness := 0.0
var wetness := 0.0
var needs_label: Label
var artifact_effect := "NONE"
var mutants: Array[CharacterBody3D] = []
var player_health := 100.0
var mutant_attack_timers: Dictionary = {}
var objective_text := "FIND THE SIGNAL"
var objective_label: Label
var flashlight_light: SpotLight3D
var flashlight_on := false
var flashlight_battery := 100.0
var shelter_label: Label
var inside_shelter := false
var survival_systems: Node
var dead_zone_features: Node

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
    _spawn_mutant(Vector3(4.0, 0.9, -28.0))
    _spawn_mutant(Vector3(-10.0, 0.9, -42.0))
    survival_systems = preload("res://scripts/survival_systems.gd").new()
    add_child(survival_systems)
    survival_systems.setup(self)
    dead_zone_features = preload("res://scripts/dead_zone_features.gd").new()
    add_child(dead_zone_features)
    dead_zone_features.setup(self)


func _spawn_mutant(origin: Vector3) -> void:
    var mutant := CharacterBody3D.new()
    mutant.position = origin
    var collision := CollisionShape3D.new()
    var shape := CapsuleShape3D.new()
    shape.radius = 0.48
    shape.height = 1.9
    collision.shape = shape
    mutant.add_child(collision)
    var body := MeshInstance3D.new()
    var body_mesh := CapsuleMesh.new()
    body_mesh.radius = 0.48
    body_mesh.height = 1.9
    body.mesh = body_mesh
    var hide_material := StandardMaterial3D.new()
    hide_material.albedo_color = Color(0.13, 0.20, 0.16)
    hide_material.roughness = 1.0
    body.material_override = hide_material
    mutant.add_child(body)
    for side in [-1.0, 1.0]:
        var eye := MeshInstance3D.new()
        var eye_mesh := SphereMesh.new()
        eye_mesh.radius = 0.075
        eye_mesh.height = 0.15
        eye.mesh = eye_mesh
        eye.position = Vector3(side * 0.17, 0.42, -0.37)
        var eye_material := StandardMaterial3D.new()
        eye_material.albedo_color = Color(0.85, 0.32, 0.08)
        eye_material.emission_enabled = true
        eye_material.emission = Color(0.75, 0.12, 0.025)
        eye_material.emission_energy_multiplier = 1.8
        eye.material_override = eye_material
        mutant.add_child(eye)
    add_child(mutant)
    mutants.append(mutant)
    mutant_attack_timers[mutant.get_instance_id()] = 0.0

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
    _build_anomaly_zones()
    _build_building_details()
    _build_city_dressing()

func _build_building_details() -> void:
    var window_material := StandardMaterial3D.new()
    window_material.albedo_color = Color(0.10, 0.15, 0.17)
    window_material.metallic = 0.25
    window_material.roughness = 0.45
    var lit_material := StandardMaterial3D.new()
    lit_material.albedo_color = Color(0.58, 0.42, 0.25)
    lit_material.emission_enabled = true
    lit_material.emission = Color(0.28, 0.15, 0.06)
    for row in range(3):
        for col in range(9):
            var x := float(col * 11) - 44.0
            var z := -13.35 if row % 2 == 0 else 20.1
            var window := MeshInstance3D.new()
            var pane := BoxMesh.new()
            pane.size = Vector3(1.0, 1.15, 0.07)
            window.mesh = pane
            window.position = Vector3(x, 1.0 + float(row) * 2.0, z)
            window.material_override = lit_material if (row + col) % 7 == 0 else window_material
            add_child(window)

func _build_anomaly_zones() -> void:
    for i in range(3):
        var zone := Area3D.new()
        zone.position = Vector3(-5.0 + float(i) * 5.0, 0.25, -10.0 - float(i) * 12.0)
        var collision := CollisionShape3D.new()
        var sphere := SphereShape3D.new()
        sphere.radius = 3.2
        collision.shape = sphere
        zone.add_child(collision)
        var visual := MeshInstance3D.new()
        var ring := TorusMesh.new()
        ring.inner_radius = 2.35
        ring.outer_radius = 2.48
        visual.mesh = ring
        visual.rotation.x = deg_to_rad(90)
        var material := StandardMaterial3D.new()
        material.albedo_color = Color(0.28, 0.75, 0.72, 0.55)
        material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
        material.emission_enabled = true
        material.emission = Color(0.05, 0.35, 0.32)
        material.emission_energy_multiplier = 1.4
        visual.material_override = material
        zone.add_child(visual)
        add_child(zone)
        anomalies.append(zone)
        _spawn_artifact(zone.position + Vector3(1.25, 0.35, 1.1), i)

func _spawn_artifact(origin: Vector3, index: int) -> void:
    var pickup := Area3D.new()
    pickup.position = origin
    var collision := CollisionShape3D.new()
    var sphere := SphereShape3D.new()
    sphere.radius = 0.85
    collision.shape = sphere
    pickup.add_child(collision)
    var visual := MeshInstance3D.new()
    var mesh := SphereMesh.new()
    mesh.radius = 0.28
    mesh.height = 0.56
    visual.mesh = mesh
    var material := StandardMaterial3D.new()
    material.albedo_color = Color(0.20, 0.82, 0.72) if index % 2 == 0 else Color(0.80, 0.55, 0.20)
    material.emission_enabled = true
    material.emission = material.albedo_color
    material.emission_energy_multiplier = 1.7
    visual.material_override = material
    pickup.add_child(visual)
    pickup.body_entered.connect(func(body: Node3D) -> void:
        if body == player:
            artifacts += 1
            artifact_effect = "RESISTANCE" if index % 2 == 0 else "OVERLOAD"
            pickup.queue_free()
    )
    add_child(pickup)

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
    head.visible = false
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
    pivot.position.y = 0.58
    player.add_child(pivot)
    camera = Camera3D.new()
    camera.position = Vector3(0, 0.0, 0.0)
    camera.rotation.x = deg_to_rad(-2)
    camera.current = true
    camera.fov = 86.0
    pivot.add_child(camera)
    _build_first_person_viewmodel()
    flashlight_light = SpotLight3D.new()
    flashlight_light.position = Vector3(0.0, -0.08, -0.12)
    flashlight_light.light_color = Color(0.78, 0.88, 1.0)
    flashlight_light.light_energy = 2.6
    flashlight_light.spot_range = 24.0
    flashlight_light.spot_angle = 34.0
    flashlight_light.shadow_enabled = false
    flashlight_light.visible = false
    camera.add_child(flashlight_light)
    
func _build_first_person_viewmodel() -> void:
    first_person_arms = Node3D.new()
    camera.add_child(first_person_arms)
    var arm_material := StandardMaterial3D.new()
    arm_material.albedo_color = Color(0.18, 0.22, 0.20)
    arm_material.roughness = 0.92
    var sleeve_left := MeshInstance3D.new()
    var sleeve_left_mesh := CapsuleMesh.new()
    sleeve_left_mesh.radius = 0.105
    sleeve_left_mesh.height = 0.62
    sleeve_left.mesh = sleeve_left_mesh
    sleeve_left.position = Vector3(-0.31, -0.37, -0.55)
    sleeve_left.rotation.z = deg_to_rad(-28)
    sleeve_left.material_override = arm_material
    first_person_arms.add_child(sleeve_left)
    var sleeve_right := MeshInstance3D.new()
    var sleeve_right_mesh := CapsuleMesh.new()
    sleeve_right_mesh.radius = 0.105
    sleeve_right_mesh.height = 0.62
    sleeve_right.mesh = sleeve_right_mesh
    sleeve_right.position = Vector3(0.31, -0.37, -0.55)
    sleeve_right.rotation.z = deg_to_rad(28)
    sleeve_right.material_override = arm_material
    first_person_arms.add_child(sleeve_right)
    weapon_model = Node3D.new()
    weapon_model.position = Vector3(0.23, -0.30, -0.82)
    first_person_arms.add_child(weapon_model)
    var receiver := MeshInstance3D.new()
    var receiver_mesh := BoxMesh.new()
    receiver_mesh.size = Vector3(0.16, 0.16, 0.66)
    receiver.mesh = receiver_mesh
    var weapon_material := StandardMaterial3D.new()
    weapon_material.albedo_color = Color(0.075, 0.085, 0.08)
    weapon_material.metallic = 0.72
    weapon_material.roughness = 0.55
    receiver.material_override = weapon_material
    weapon_model.add_child(receiver)
    var barrel := MeshInstance3D.new()
    var barrel_mesh := CylinderMesh.new()
    barrel_mesh.top_radius = 0.027
    barrel_mesh.bottom_radius = 0.035
    barrel_mesh.height = 0.42
    barrel.mesh = barrel_mesh
    barrel.rotation.x = deg_to_rad(90)
    barrel.position.z = -0.49
    barrel.material_override = weapon_material
    weapon_model.add_child(barrel)
    var sight := MeshInstance3D.new()
    var sight_mesh := BoxMesh.new()
    sight_mesh.size = Vector3(0.045, 0.07, 0.12)
    sight.mesh = sight_mesh
    sight.position = Vector3(0, 0.11, -0.10)
    sight.material_override = weapon_material
    weapon_model.add_child(sight)
    muzzle_flash = OmniLight3D.new()
    muzzle_flash.position = Vector3(0, 0, -0.78)
    muzzle_flash.light_color = Color(1.0, 0.62, 0.24)
    muzzle_flash.omni_range = 4.0
    muzzle_flash.light_energy = 0.0
    weapon_model.add_child(muzzle_flash)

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
    geiger_label = Label.new()
    geiger_label.position = Vector2(22, 52)
    geiger_label.add_theme_font_size_override("font_size", 18)
    root.add_child(geiger_label)
    anomaly_label = Label.new()
    anomaly_label.position = Vector2(22, 78)
    anomaly_label.add_theme_font_size_override("font_size", 18)
    root.add_child(anomaly_label)
    artifact_label = Label.new()
    artifact_label.position = Vector2(22, 104)
    artifact_label.add_theme_font_size_override("font_size", 18)
    root.add_child(artifact_label)
    needs_label = Label.new()
    needs_label.position = Vector2(22, 130)
    needs_label.add_theme_font_size_override("font_size", 16)
    root.add_child(needs_label)
    objective_label = Label.new()
    objective_label.position = Vector2(22, 156)
    objective_label.add_theme_font_size_override("font_size", 17)
    root.add_child(objective_label)
    shelter_label = Label.new()
    shelter_label.position = Vector2(22, 184)
    shelter_label.add_theme_font_size_override("font_size", 15)
    shelter_label.add_theme_color_override("font_color", Color(0.55, 0.88, 0.78))
    root.add_child(shelter_label)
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
    _button(root, "SCAN", Vector2(-385, -55), Vector2(105, 60), _scan_anomalies)
    _button(root, "SUPPLY", Vector2(-500, -55), Vector2(105, 60), _use_supply)
    _button(root, "LIGHT", Vector2(-500, -145), Vector2(105, 78), _toggle_flashlight)
    _button(root, "USE", Vector2(-615, -145), Vector2(100, 78), _interact_system)
    _button(root, "MASK", Vector2(-615, -55), Vector2(100, 60), _mask_system)
    _button(root, "RADIO", Vector2(-730, -145), Vector2(100, 78), _radio_system)
    _button(root, "MAP", Vector2(-730, -55), Vector2(100, 60), _map_system)
    _button(root, "MED", Vector2(-845, -145), Vector2(100, 78), _med_system)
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
    hunger = maxf(0.0, hunger - delta * 0.045)
    hydration = maxf(0.0, hydration - delta * 0.075)
    sleepiness = minf(100.0, sleepiness + delta * 0.018)
    wetness = move_toward(wetness, 0.0, delta * 0.01)
    day_brightness = clampf(0.5 + 0.5 * cos((day_clock - 0.5) * TAU), 0.12, 1.0)
    sun_light.light_energy = 0.12 + day_brightness * 0.88
    sun_light.rotation_degrees.x = -25.0 - (1.0 - day_brightness) * 130.0
    world_environment.ambient_light_energy = 0.22 + day_brightness * 0.48
    world_environment.fog_density = 0.003 + (1.0 - day_brightness) * 0.003
    var night_lamp_energy := clampf((0.62 - day_brightness) * 2.0, 0.0, 1.1)
    for street_light in street_lights:
        if is_instance_valid(street_light):
            street_light.light_energy = night_lamp_energy
    recoil_amount = move_toward(recoil_amount, 0.0, delta * 2.8)
    if is_instance_valid(weapon_model):
        weapon_model.position.y = -0.30 + recoil_amount * 0.12
        weapon_model.position.z = -0.82 + recoil_amount * 0.16
        muzzle_flash.light_energy = maxf(0.0, muzzle_flash.light_energy - delta * 18.0)
    radiation_level = 0.0
    anomaly_status = "CLEAR"
    var closest_anomaly := 999.0
    for zone in anomalies:
        if is_instance_valid(zone):
            var distance := player.global_position.distance_to(zone.global_position)
            if distance < closest_anomaly:
                closest_anomaly = distance
            if distance < 3.2:
                radiation_level += (3.2 - distance) * 3.5
                anomaly_status = "GRAVITY DISTORTION"
    if closest_anomaly < 3.2:
        player.velocity.y += sin(animation_clock * 8.0) * 0.45
    inside_shelter = player.global_position.distance_to(Vector3(0.0, 0.0, -43.0)) < 5.2
    if inside_shelter:
        radiation_level = maxf(0.0, radiation_level - delta * 8.0)
        player_health = minf(100.0, player_health + delta * 0.45)
    if is_instance_valid(survival_systems):
        survival_systems.tick(delta)
    if is_instance_valid(dead_zone_features):
        dead_zone_features.tick(delta)
    if flashlight_on:
        flashlight_battery = maxf(0.0, flashlight_battery - delta * 0.42)
        if flashlight_battery <= 0.0:
            flashlight_on = false
            flashlight_light.visible = false
    else:
        flashlight_battery = minf(100.0, flashlight_battery + delta * 0.035)
    if is_instance_valid(geiger_label):
        var clicks := int(clampf(radiation_level * 2.0, 0.0, 30.0))
        geiger_label.text = "GEIGER  %02d CPM" % clicks
        anomaly_label.text = "FIELD: " + anomaly_status
        artifact_label.text = "ARTIFACTS: %d  |  %s" % [artifacts, artifact_effect]
        needs_label.text = "FOOD %03d   WATER %03d   FATIGUE %03d" % [int(hunger), int(hydration), int(sleepiness)]
        shelter_label.text = ("SAFE ZONE  |  RECOVERY ACTIVE" if inside_shelter else "FLASHLIGHT %03d%%" % int(flashlight_battery))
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
    if is_instance_valid(objective_label):
        objective_label.text = "OBJECTIVE: " + objective_text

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
    _update_mutants(delta)

func _update_mutants(delta: float) -> void:
    for mutant in mutants:
        if not is_instance_valid(mutant):
            continue
        var distance := mutant.global_position.distance_to(player.global_position)
        var loud := sprint_enabled or weapon == 0
        if distance < 20.0 or (loud and distance < 32.0):
            var to_player := player.global_position - mutant.global_position
            to_player.y = 0.0
            var direction_to_player := to_player.normalized()
            mutant.velocity.x = direction_to_player.x * 2.15
            mutant.velocity.z = direction_to_player.z * 2.15
            mutant.look_at(Vector3(player.global_position.x, mutant.global_position.y, player.global_position.z))
            if distance < 1.35:
                var timer_id := mutant.get_instance_id()
                var cooldown: float = mutant_attack_timers.get(timer_id, 0.0)
                cooldown -= delta
                if cooldown <= 0.0:
                    player_health = maxf(0.0, player_health - 7.0)
                    cooldown = 1.35
                mutant_attack_timers[timer_id] = cooldown
            else:
                mutant_attack_timers[mutant.get_instance_id()] = 0.0
        else:
            mutant.velocity.x = move_toward(mutant.velocity.x, 0.0, delta * 2.0)
            mutant.velocity.z = move_toward(mutant.velocity.z, 0.0, delta * 2.0)
        if not mutant.is_on_floor():
            mutant.velocity.y -= 22.0 * delta
        mutant.move_and_slide()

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
    recoil_amount = 1.0
    muzzle_flash.light_energy = 2.4
    var start := camera.global_position
    var finish := start + -camera.global_transform.basis.z * 70.0
    var query := PhysicsRayQueryParameters3D.create(start, finish)
    query.exclude = [player]
    var hit := get_world_3d().direct_space_state.intersect_ray(query)
    var finish_point: Vector3 = hit.get("position", finish)
    _spawn_tracer(start, finish_point)
    _remove_hit_target(hit)
    _status()

func _spawn_tracer(start: Vector3, finish: Vector3) -> void:
    var tracer := MeshInstance3D.new()
    var line := ImmediateMesh.new()
    line.surface_begin(Mesh.PRIMITIVE_LINES)
    line.surface_add_vertex(start)
    line.surface_add_vertex(finish)
    line.surface_end()
    tracer.mesh = line
    var material := StandardMaterial3D.new()
    material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    material.albedo_color = Color(1.0, 0.72, 0.32)
    material.emission_enabled = true
    material.emission = Color(1.0, 0.42, 0.12)
    material.emission_energy_multiplier = 2.0
    tracer.material_override = material
    add_child(tracer)
    get_tree().create_timer(0.07).timeout.connect(tracer.queue_free)

func _toggle_flashlight() -> void:
    if flashlight_battery <= 1.0:
        return
    flashlight_on = not flashlight_on
    flashlight_light.visible = flashlight_on

func _build_city_dressing() -> void:
    # Ruined-city dressing: road paint, wrecks, rubble, a fully walk-in shelter.
    var road_paint := StandardMaterial3D.new()
    road_paint.albedo_color = Color(0.48, 0.43, 0.31)
    road_paint.roughness = 0.95
    for z in range(-42, 43, 12):
        var stripe := MeshInstance3D.new()
        var stripe_mesh := BoxMesh.new()
        stripe_mesh.size = Vector3(0.13, 0.018, 3.2)
        stripe.mesh = stripe_mesh
        stripe.position = Vector3(0.0, 0.025, float(z))
        stripe.material_override = road_paint
        add_child(stripe)
    for i in range(7):
        var wreck_x := -5.2 if i % 2 == 0 else 5.1
        var wreck_z := -34.0 + float(i) * 11.0
        _block(Vector3(wreck_x, 0.72, wreck_z), Vector3(2.4, 0.9, 4.1), Color(0.105, 0.13, 0.13), true)
        _block(Vector3(wreck_x, 1.22, wreck_z), Vector3(1.95, 0.38, 1.8), Color(0.075, 0.095, 0.10), false)
        for wheel_side in [-1.0, 1.0]:
            var wheel := MeshInstance3D.new()
            var wheel_mesh := CylinderMesh.new()
            wheel_mesh.top_radius = 0.34
            wheel_mesh.bottom_radius = 0.34
            wheel_mesh.height = 0.16
            wheel.mesh = wheel_mesh
            wheel.rotation.z = deg_to_rad(90)
            wheel.position = Vector3(wreck_x + wheel_side * 1.12, 0.38, wreck_z + 1.15)
            var rubber := StandardMaterial3D.new()
            rubber.albedo_color = Color(0.025, 0.03, 0.03)
            wheel.material_override = rubber
            add_child(wheel)
    for i in range(24):
        var x := float((i * 13) % 19) - 9.0
        var z := float((i * 17) % 88) - 44.0
        _block(Vector3(x, 0.16, z), Vector3(0.55 + float(i % 3) * 0.22, 0.3, 0.48), Color(0.25, 0.27, 0.25), false)
    _build_shelter()

func _build_shelter() -> void:
    var concrete := Color(0.19, 0.23, 0.23)
    var trim := Color(0.34, 0.39, 0.36)
    _block(Vector3(0, -0.08, -43), Vector3(12, 0.25, 12), Color(0.12, 0.15, 0.15), true)
    _block(Vector3(0, 2.1, -48.8), Vector3(12, 4.2, 0.4), concrete, true)
    _block(Vector3(-5.8, 2.1, -43), Vector3(0.4, 4.2, 12), concrete, true)
    _block(Vector3(5.8, 2.1, -43), Vector3(0.4, 4.2, 12), concrete, true)
    _block(Vector3(0, 4.25, -43), Vector3(12, 0.35, 12), Color(0.12, 0.15, 0.15), true)
    _block(Vector3(-4.15, 2.1, -37.2), Vector3(3.7, 4.2, 0.4), concrete, true)
    _block(Vector3(4.15, 2.1, -37.2), Vector3(3.7, 4.2, 0.4), concrete, true)
    _block(Vector3(0, 0.12, -43), Vector3(0.12, 0.08, 10.8), trim, false)
    _block(Vector3(-2.2, 0.55, -46.4), Vector3(1.4, 1.0, 1.1), Color(0.22, 0.25, 0.23), true)
    _block(Vector3(2.4, 0.45, -46.2), Vector3(1.1, 0.8, 1.1), Color(0.28, 0.24, 0.17), true)
    var beacon := OmniLight3D.new()
    beacon.position = Vector3(0, 3.2, -40.5)
    beacon.light_color = Color(0.18, 0.9, 0.68)
    beacon.light_energy = 1.5
    beacon.omni_range = 10.0
    add_child(beacon)
    var sign := Label3D.new()
    sign.text = "SAFE ZONE  //  SECTOR 07"
    sign.position = Vector3(0, 3.35, -36.85)
    sign.font_size = 48
    sign.modulate = Color(0.48, 1.0, 0.78)
    sign.outline_size = 8
    sign.pixel_size = 0.008
    add_child(sign)

func _use_supply() -> void:
    if is_instance_valid(survival_systems):
        survival_systems.use_supply()
    _status()

func _interact_system() -> void:
    if is_instance_valid(dead_zone_features):
        dead_zone_features.interact()
    if is_instance_valid(survival_systems):
        survival_systems.interact()
    _status()

func _mask_system() -> void:
    if is_instance_valid(survival_systems):
        survival_systems.toggle_mask()
    _status()

func _radio_system() -> void:
    if is_instance_valid(survival_systems):
        survival_systems.radio_scan()
    _status()

func _map_system() -> void:
    if is_instance_valid(survival_systems):
        survival_systems.toggle_map()

func _med_system() -> void:
    if is_instance_valid(survival_systems):
        survival_systems.use_medkit()
    _status()

func _scan_anomalies() -> void:
    scan_pulse = 1.0
    var closest := 999.0
    for zone in anomalies:
        if is_instance_valid(zone):
            closest = minf(closest, player.global_position.distance_to(zone.global_position))
    anomaly_status = "SIGNAL FOUND" if closest < 24.0 else "NO SIGNAL"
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
    hud.text = "DEAD ZONE   |   %s   |   HP %03d   |   STA %03d   |   %s   |   AMMO %02d   |   MUTANTS %d" % [phase, int(player_health), int(stamina), names[weapon], ammo, mutants.size()]
