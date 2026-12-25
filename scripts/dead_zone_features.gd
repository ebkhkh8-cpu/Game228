extends Node

var game: Node3D
var overlay: ColorRect
var info: Label
var notebook: Panel
var detector_on := false
var optic_mode := 0
var shoe_condition := 100.0
var body_temperature := 36.5
var infection := 0.0
var stress := 0.0
var carry_weight := 8.0
var carry_limit := 28.0
var stash_scrap := 0
var field_battery := 100.0
var event_clock := 75.0
var event_name := "QUIET"
var day_count := 1
var death_count := 0
var notes: Array[String] = [
    "SECTOR 07 — FIELD NOTES",
    "The relay is silent. Restore the generator in the safe zone.",
    "Blue-green rings mark gravity distortions. Keep your distance.",
    "During an emission, shelter inside the bunker or seal the respirator.",
    "The trader accepts scrap. Search the roadside caches."
]
var last_player_y := 0.0
var previous_health := 100.0
var field_objects: Array[Dictionary] = []

func setup(owner: Node3D) -> void:
    game = owner
    _build_ui()
    _build_field_objects()
    last_player_y = game.player.global_position.y
    previous_health = game.player_health

func _build_ui() -> void:
    var layer := CanvasLayer.new()
    add_child(layer)
    var root := Control.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    layer.add_child(root)
    info = Label.new()
    info.position = Vector2(22, 300)
    info.add_theme_font_size_override("font_size", 14)
    info.add_theme_color_override("font_color", Color(0.75, 0.88, 0.82))
    root.add_child(info)
    overlay = ColorRect.new()
    overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
    overlay.color = Color(0.12, 0.22, 0.20, 0.0)
    root.add_child(overlay)
    notebook = Panel.new()
    notebook.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
    notebook.position = Vector2(-210, -160)
    notebook.size = Vector2(420, 320)
    notebook.visible = false
    var page := Label.new()
    page.name = "Page"
    page.position = Vector2(20, 18)
    page.size = Vector2(380, 280)
    page.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    page.add_theme_font_size_override("font_size", 17)
    notebook.add_child(page)
    root.add_child(notebook)
    game._button(root, "NVG", Vector2(-845, -55), Vector2(100, 60), toggle_optic)
    game._button(root, "NOTE", Vector2(-955, -55), Vector2(100, 60), toggle_notebook)
    game._button(root, "DETECT", Vector2(-955, -145), Vector2(100, 78), toggle_detector)
    game._button(root, "STASH", Vector2(-1065, -145), Vector2(100, 78), use_stash)
    game._button(root, "CRAFT", Vector2(-1065, -55), Vector2(100, 60), craft_field_kit)

func _build_field_objects() -> void:
    _add_object("FIELD STASH", Vector3(-11, 0, -20), "stash", Color(0.30, 0.38, 0.34))
    _add_object("RESEARCH LOG", Vector3(10, 0, -29), "log", Color(0.28, 0.42, 0.48))
    _add_object("CAMPFIRE", Vector3(-4, 0, -38), "fire", Color(0.62, 0.29, 0.10))
    _add_object("LAB ACCESS TERMINAL", Vector3(11, 0, -48), "terminal", Color(0.18, 0.38, 0.34))
    _add_object("SUPPLY CRATE", Vector3(-12, 0, -34), "crate", Color(0.38, 0.34, 0.22))

func _add_object(title: String, point: Vector3, kind: String, tint: Color) -> void:
    var body := StaticBody3D.new()
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = Vector3(1.0, 0.8, 0.9)
    collision.shape = shape
    body.add_child(collision)
    var mesh := MeshInstance3D.new()
    var box := BoxMesh.new()
    box.size = Vector3(1.0, 0.8, 0.9)
    mesh.mesh = box
    var material := StandardMaterial3D.new()
    material.albedo_color = tint
    material.roughness = 0.82
    mesh.material_override = material
    body.add_child(mesh)
    body.position = point + Vector3(0, 0.4, 0)
    game.add_child(body)
    var label := Label3D.new()
    label.text = title
    label.position = point + Vector3(0, 1.15, 0)
    label.font_size = 27
    label.pixel_size = 0.009
    label.modulate = Color(0.78, 0.92, 0.84)
    label.outline_size = 5
    game.add_child(label)
    field_objects.append({"title": title, "kind": kind, "point": point, "body": body, "label": label, "used": false})

func tick(delta: float) -> void:
    if game == null or not is_instance_valid(game.player):
        return
    event_clock -= delta
    if event_clock <= 0.0:
        event_clock = 95.0 + randf() * 65.0
        var events := ["RADIO INTERFERENCE", "ACID FOG FRONT", "DISTANT THUNDER", "MUTANT HOWL", "TEMPORAL FLUCTUATION"]
        event_name = events[randi() % events.size()]
        game.objective_text = "FIELD EVENT // " + event_name
        stress = minf(100.0, stress + 8.0)
    if game.wetness > 25.0:
        body_temperature = maxf(32.0, body_temperature - delta * 0.012)
    else:
        body_temperature = move_toward(body_temperature, 36.5, delta * 0.006)
    if game.hunger < 15.0 or game.hydration < 15.0:
        stress = minf(100.0, stress + delta * 0.10)
    else:
        stress = maxf(0.0, stress - delta * 0.025)
    if game.player_health < previous_health - 1.0:
        infection = minf(100.0, infection + 0.8)
    previous_health = game.player_health
    if infection > 30.0:
        game.player_health = maxf(1.0, game.player_health - delta * 0.035)
    if body_temperature < 34.0:
        game.stamina = maxf(0.0, game.stamina - delta * 0.12)
    if game.sprint_enabled:
        shoe_condition = maxf(0.0, shoe_condition - delta * 0.003)
    if game.flashlight_on:
        field_battery = maxf(0.0, field_battery - delta * 0.02)
    if detector_on:
        field_battery = maxf(0.0, field_battery - delta * 0.12)
    if field_battery <= 0.0:
        detector_on = false
    if optic_mode == 1:
        overlay.color = Color(0.10, 0.34, 0.18, 0.12)
    elif optic_mode == 2:
        overlay.color = Color(0.24, 0.28, 0.34, 0.16)
    elif detector_on:
        overlay.color = Color(0.04, 0.24, 0.22, 0.08)
    else:
        overlay.color = Color(0.12, 0.22, 0.20, 0.0)
    var nearest := 999.0
    for zone in game.anomalies:
        if is_instance_valid(zone):
            nearest = minf(nearest, game.player.global_position.distance_to(zone.global_position))
    var detector_text := "OFF"
    if detector_on:
        detector_text = "PULSE %.1fm" % nearest
    info.text = "TEMP %.1fC  INFECTION %02d%%  STRESS %02d%%\nBOOTS %02d%%  BATTERY %02d%%  LOAD %.1f/%.0fkg\nDETECTOR %s  EVENT %s  DAY %d" % [body_temperature, int(infection), int(stress), int(shoe_condition), int(field_battery), carry_weight, carry_limit, detector_text, event_name, day_count]

func _nearest_object() -> int:
    var best := -1
    var distance := 3.0
    for i in range(field_objects.size()):
        var item: Dictionary = field_objects[i]
        if bool(item["used"]):
            continue
        var d: float = game.player.global_position.distance_to(item["point"])
        if d < distance:
            distance = d
            best = i
    return best

func interact() -> void:
    var i := _nearest_object()
    if i < 0:
        return
    var item: Dictionary = field_objects[i]
    var kind := str(item["kind"])
    match kind:
        "stash":
            stash_scrap += int(game.survival_systems.inventory["SCRAP"])
            game.survival_systems.inventory["SCRAP"] = 0
            game.objective_text = "STASH // SCRAP STORED: %d" % stash_scrap
        "log":
            notes.append("Recovered research log: anomaly readings indicate a repeating signal beneath the city.")
            game.objective_text = "RESEARCH LOG ADDED TO NOTEBOOK"
        "fire":
            body_temperature = minf(36.5, body_temperature + 1.8)
            game.wetness = maxf(0.0, game.wetness - 15.0)
            stress = maxf(0.0, stress - 12.0)
            game.objective_text = "CAMPFIRE // WARMTH AND RESTORED COMPOSURE"
        "terminal":
            if game.survival_systems.quest_stage >= 2:
                game.survival_systems.quest_stage = 3
                game.objective_text = "LAB ACCESS GRANTED // SIGNAL TRACE UPDATED"
            else:
                game.objective_text = "LAB TERMINAL // RESTORE RELAY AND GENERATOR FIRST"
        "crate":
            game.survival_systems.inventory["FILTER"] = int(game.survival_systems.inventory["FILTER"]) + 1
            game.survival_systems.inventory["SCRAP"] = int(game.survival_systems.inventory["SCRAP"]) + 2
            game.objective_text = "SUPPLY CRATE // FILTER +1 SCRAP +2"
    item["used"] = true
    field_objects[i] = item
    var body: Node = item["body"]
    var label: Node = item["label"]
    if is_instance_valid(body):
        body.queue_free()
    if is_instance_valid(label):
        label.queue_free()

func toggle_detector() -> void:
    detector_on = not detector_on and field_battery > 0.0
    game.objective_text = "ANOMALY DETECTOR " + ("ACTIVE" if detector_on else "OFFLINE")

func toggle_optic() -> void:
    optic_mode = (optic_mode + 1) % 3
    game.objective_text = ["OPTICS: NORMAL", "OPTICS: NIGHT FILTER", "OPTICS: THERMAL FILTER"][optic_mode]

func toggle_notebook() -> void:
    notebook.visible = not notebook.visible
    if notebook.visible:
        var page: Label = notebook.get_node("Page")
        page.text = "\n\n".join(notes) + "\n\nDAY %d  |  FIELD EVENT: %s" % [day_count, event_name]

func use_stash() -> void:
    var scrap: int = int(game.survival_systems.inventory["SCRAP"])
    if scrap > 0:
        stash_scrap += scrap
        game.survival_systems.inventory["SCRAP"] = 0
        game.objective_text = "STASHED %d SCRAP // TOTAL %d" % [scrap, stash_scrap]
    else:
        game.objective_text = "STASH EMPTY // NO SCRAP TO DEPOSIT"

func craft_field_kit() -> void:
    var inv: Dictionary = game.survival_systems.inventory
    if int(inv["SCRAP"]) >= 2 and int(inv["FILTER"]) >= 1:
        inv["SCRAP"] = int(inv["SCRAP"]) - 2
        inv["FILTER"] = int(inv["FILTER"]) - 1
        game.survival_systems.filter_health = minf(100.0, game.survival_systems.filter_health + 55.0)
        field_battery = minf(100.0, field_battery + 35.0)
        game.objective_text = "FIELD KIT CRAFTED // FILTER AND BATTERY SERVICED"
    else:
        game.objective_text = "FIELD KIT NEEDS 2 SCRAP + 1 FILTER"

func add_day() -> void:
    day_count += 1
    death_count += 1
    game.objective_text = "DAY %d // RECOVERY PROTOCOL" % day_count
