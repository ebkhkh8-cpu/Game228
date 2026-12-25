extends Node

var game: Variant
var inventory: Dictionary = {"SCRAP": 3, "FILTER": 1, "BANDAGE": 2, "WATER": 2, "RATION": 2, "BATTERY": 1}
var capacity := 24
var used_weight := 0.0
var mission_index := 0
var mission_done: Array[bool] = [false, false, false, false]
var mission_names: Array[String] = [
    "RECOVER THE FIELD SAMPLE",
    "RESTORE THE SHELTER GENERATOR",
    "RETRIEVE THE RADIO LOG",
    "RETURN TO SAFE ZONE"
]
var mission_details: Array[String] = [
    "Find the glowing sample near the distorted street.",
    "Reach the generator station and restore its power.",
    "Search the abandoned radio point for its recording.",
    "Return to the shelter to complete the operation."
]
var mission_label: Label
var interaction_label: Label
var status_label: Label
var panel: PanelContainer
var panel_text: RichTextLabel
var weather_label: Label
var interact_button: Button
var mask_button: Button
var mask_on := false
var filter_integrity := 100.0
var gear_condition := 100.0
var generator_active := false
var radio_recovered := false
var emission_active := false
var emission_clock := 0.0
var weather_clock := 0.0
var weather_state := "OVERCAST"
var nearby_id := ""
var interactables: Array[Dictionary] = []
var points: Dictionary = {}
var compass_label: Label
var map_visible := false
var inventory_open := false

func setup(owner_game: Variant) -> void:
    game = owner_game
    _build_world_objects()
    _build_overlay()
    _refresh_ui()

func _build_world_objects() -> void:
    _add_point("SAMPLE", Vector3(-3.8, 0.45, -9.0), "FIELD SAMPLE", "A sealed anomaly sample. Recover it for the shelter scientist.", Color(0.12, 0.82, 0.72))
    _add_point("GENERATOR", Vector3(3.2, 0.45, -43.0), "BACKUP GENERATOR", "A portable generator with a dead control panel.", Color(0.92, 0.58, 0.20))
    _add_point("RADIO", Vector3(8.0, 0.45, 24.0), "FIELD RADIO", "A damaged receiver still holds one emergency recording.", Color(0.34, 0.62, 0.95))
    _add_point("CACHE", Vector3(-8.0, 0.45, 12.0), "SUPPLY CACHE", "A weatherproof box abandoned beside the road.", Color(0.72, 0.76, 0.68))
    _add_point("NOTE", Vector3(10.0, 0.45, -8.0), "SCIENTIST'S NOTE", "A water-stained field note with a hand-drawn route.", Color(0.82, 0.78, 0.58))
    _add_point("CAMP", Vector3(0.0, 0.45, -45.0), "SHELTER CONSOLE", "The shelter status terminal.", Color(0.20, 0.90, 0.68))

func _add_point(id: String, pos: Vector3, title: String, description: String, tint: Color) -> void:
    var root := Node3D.new()
    root.position = pos
    var body := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = Vector3(0.85, 0.8, 0.65)
    body.mesh = mesh
    var mat := StandardMaterial3D.new()
    mat.albedo_color = tint.darkened(0.45)
    mat.roughness = 0.72
    body.material_override = mat
    root.add_child(body)
    var light := OmniLight3D.new()
    light.position.y = 0.8
    light.light_color = tint
    light.light_energy = 0.55
    light.omni_range = 3.2
    root.add_child(light)
    var marker := Label3D.new()
    marker.text = title
    marker.position.y = 1.0
    marker.font_size = 30
    marker.pixel_size = 0.009
    marker.modulate = tint.lightened(0.25)
    root.add_child(marker)
    game.add_child(root)
    interactables.append({"id": id, "node": root, "title": title, "description": description, "used": false})

func _build_overlay() -> void:
    var layer := CanvasLayer.new()
    layer.layer = 5
    add_child(layer)
    var root := Control.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    layer.add_child(root)
    mission_label = Label.new()
    mission_label.position = Vector2(22, 216)
    mission_label.add_theme_font_size_override("font_size", 17)
    mission_label.add_theme_color_override("font_color", Color(0.80, 0.91, 0.84))
    root.add_child(mission_label)
    weather_label = Label.new()
    weather_label.position = Vector2(22, 244)
    weather_label.add_theme_font_size_override("font_size", 15)
    weather_label.add_theme_color_override("font_color", Color(0.72, 0.78, 0.86))
    root.add_child(weather_label)
    compass_label = Label.new()
    compass_label.position = Vector2(22, 270)
    compass_label.add_theme_font_size_override("font_size", 15)
    root.add_child(compass_label)
    interaction_label = Label.new()
    interaction_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
    interaction_label.position = Vector2(-190, 80)
    interaction_label.size = Vector2(380, 50)
    interaction_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    interaction_label.add_theme_font_size_override("font_size", 16)
    root.add_child(interaction_label)
    status_label = Label.new()
    status_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
    status_label.position = Vector2(-250, 22)
    status_label.size = Vector2(225, 70)
    status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    status_label.add_theme_font_size_override("font_size", 15)
    root.add_child(status_label)
    panel = PanelContainer.new()
    panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
    panel.position = Vector2(-220, -190)
    panel.size = Vector2(440, 380)
    panel.visible = false
    root.add_child(panel)
    var panel_box := VBoxContainer.new()
    panel_box.add_theme_constant_override("separation", 10)
    panel.add_child(panel_box)
    var heading := Label.new()
    heading.text = "FIELD JOURNAL  //  SECTOR 07"
    heading.add_theme_font_size_override("font_size", 20)
    panel_box.add_child(heading)
    panel_text = RichTextLabel.new()
    panel_text.bbcode_enabled = true
    panel_text.fit_content = true
    panel_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
    panel_box.add_child(panel_text)
    var close := Button.new()
    close.text = "CLOSE"
    close.pressed.connect(func() -> void: panel.visible = false)
    panel_box.add_child(close)
    _make_button(root, "INTERACT", Vector2(-160, -235), Vector2(135, 62), _interact)
    _make_button(root, "JOURNAL", Vector2(-310, -235), Vector2(135, 62), _toggle_journal)
    _make_button(root, "MASK", Vector2(-460, -235), Vector2(135, 62), _toggle_mask)
    _make_button(root, "MAP", Vector2(-310, -165), Vector2(135, 58), _toggle_map)
    _make_button(root, "BANDAGE", Vector2(-160, -165), Vector2(135, 58), _use_bandage)
    _make_button(root, "DRINK", Vector2(-460, -165), Vector2(135, 58), _drink_water)
    _make_button(root, "EAT", Vector2(-610, -165), Vector2(135, 58), _eat_ration)

func _make_button(root: Control, title: String, offset: Vector2, dimensions: Vector2, action: Callable) -> void:
    var button := Button.new()
    button.text = title
    button.size = dimensions
    button.anchor_left = 1
    button.anchor_right = 1
    button.anchor_top = 1
    button.anchor_bottom = 1
    button.position = offset
    button.add_theme_font_size_override("font_size", 17)
    button.pressed.connect(action)
    root.add_child(button)

func _process(delta: float) -> void:
    if not is_instance_valid(game) or not is_instance_valid(game.player):
        return
    weather_clock += delta
    emission_clock += delta
    _update_nearby()
    _update_weather(delta)
    _update_environment(delta)
    _update_compass()
    _refresh_ui()

func _update_nearby() -> void:
    var closest := 3.1
    nearby_id = ""
    var nearby_title := ""
    for entry in interactables:
        if not is_instance_valid(entry.node) or entry.used:
            continue
        var distance: float = game.player.global_position.distance_to(entry.node.global_position)
        if distance < closest:
            closest = distance
            nearby_id = entry.id
            nearby_title = entry.title
    interaction_label.text = ("[E]  " + nearby_title + "  —  INTERACT") if nearby_id != "" else "Explore the district. Look for illuminated markers."

func _interact() -> void:
    if nearby_id == "":
        return
    for entry in interactables:
        if entry.id != nearby_id or entry.used:
            continue
        match nearby_id:
            "SAMPLE":
                _add_item("SAMPLE", 1)
                _complete_mission(0)
            "GENERATOR":
                if inventory.get("SCRAP", 0) >= 2:
                    inventory["SCRAP"] -= 2
                    generator_active = true
                    _complete_mission(1)
                else:
                    _toast("Need 2 SCRAP to restore the generator.")
                    return
            "RADIO":
                radio_recovered = true
                _add_item("RADIO LOG", 1)
                _complete_mission(2)
            "CACHE":
                _add_item("WATER", 2)
                _add_item("RATION", 2)
                _add_item("FILTER", 1)
            "NOTE":
                _add_item("FIELD NOTE", 1)
                _toast("Journal updated: the shelter is marked south-west.")
            "CAMP":
                _complete_mission(3)
                game.player_health = minf(100.0, game.player_health + 20.0)
                game.radiation_level = 0.0
                _toast("Shelter services restored.")
        entry.used = true
        entry.node.queue_free()
        nearby_id = ""
        break
    _refresh_ui()

func _complete_mission(index: int) -> void:
    if index < 0 or index >= mission_done.size() or mission_done[index]:
        return
    mission_done[index] = true
    mission_index = mini(index + 1, mission_names.size() - 1)
    _toast("OBJECTIVE UPDATED")
    
func _add_item(item: String, amount: int) -> void:
    inventory[item] = int(inventory.get(item, 0)) + amount

func _use_bandage() -> void:
    if int(inventory.get("BANDAGE", 0)) <= 0 or game.player_health >= 100.0:
        _toast("NO BANDAGE NEEDED")
        return
    inventory["BANDAGE"] -= 1
    game.player_health = minf(100.0, game.player_health + 32.0)
    _toast("FIELD DRESSING APPLIED")

func _drink_water() -> void:
    if int(inventory.get("WATER", 0)) <= 0:
        _toast("NO CLEAN WATER")
        return
    inventory["WATER"] -= 1
    game.hydration = minf(100.0, game.hydration + 38.0)
    _toast("HYDRATION RESTORED")

func _eat_ration() -> void:
    if int(inventory.get("RATION", 0)) <= 0:
        _toast("NO RATIONS")
        return
    inventory["RATION"] -= 1
    game.hunger = minf(100.0, game.hunger + 42.0)
    _toast("RATION CONSUMED")

func _toggle_mask() -> void:
    if not mask_on and filter_integrity <= 0.0:
        if int(inventory.get("FILTER", 0)) <= 0:
            _toast("NO SPARE FILTER")
            return
        inventory["FILTER"] -= 1
        filter_integrity = 100.0
    mask_on = not mask_on
    mask_on = not mask_on
    _toast("FILTER MASK: " + ("ON" if mask_on else "OFF"))

func _toggle_journal() -> void:
    panel.visible = not panel.visible
    _refresh_ui()

func _toggle_map() -> void:
    map_visible = not map_visible
    panel.visible = map_visible
    if map_visible:
        panel_text.text = "[b]SECTOR 07 — PAPER MAP[/b]\nNorth: abandoned blocks\nSouth: SAFE ZONE / generator\nWest: field sample anomaly\nEast: radio relay\n\n[b]MARKERS[/b]\nGreen: sample  |  Amber: generator\nBlue: radio  |  White: supply cache"
    else:
        _refresh_ui()

func _update_weather(delta: float) -> void:
    if weather_clock > 95.0:
        weather_clock = 0.0
        var states := ["OVERCAST", "RADIOACTIVE WIND", "ACID MIST", "CLEAR"]
        weather_state = states[randi() % states.size()]
        _toast("WEATHER: " + weather_state)
    if weather_state == "RADIOACTIVE WIND" or weather_state == "ACID MIST":
        if not game.inside_shelter and not mask_on:
            game.radiation_level = minf(100.0, game.radiation_level + delta * 0.8)
        elif mask_on:
            filter_integrity = maxf(0.0, filter_integrity - delta * 0.12)
            if filter_integrity <= 0.0:
                mask_on = false
                _toast("FILTER EXHAUSTED")
    if weather_state == "ACID MIST":
        game.world_environment.fog_density = 0.012
        game.world_environment.fog_light_color = Color(0.35, 0.43, 0.39)
    else:
        game.world_environment.fog_density = 0.004 + (1.0 - game.day_brightness) * 0.003

func _update_environment(delta: float) -> void:
    if emission_clock >= 240.0:
        emission_clock = 0.0
        emission_active = true
        _toast("WARNING: EMISSION DETECTED — SEEK SHELTER")
    if emission_active:
        if game.inside_shelter:
            emission_active = false
            _toast("EMISSION PASSED — SHELTER SECURE")
        else:
            if mask_on:
                filter_integrity = maxf(0.0, filter_integrity - delta * 0.35)
            else:
                game.player_health = maxf(0.0, game.player_health - delta * 0.7)
            if filter_integrity <= 0.0:
                mask_on = false
    if game.hunger < 25.0 or game.hydration < 20.0:
        gear_condition = maxf(0.0, gear_condition - delta * 0.015)

func _update_compass() -> void:
    var forward := -game.player.global_transform.basis.z
    var angle := rad_to_deg(atan2(forward.x, -forward.z))
    var directions := ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
    var index := int(round(fposmod(angle + 360.0, 360.0) / 45.0)) % 8
    compass_label.text = "COMPASS  %s   |   FILTER %03d%%   |   GEAR %03d%%" % [directions[index], int(filter_integrity), int(gear_condition)]

func _refresh_ui() -> void:
    if not is_instance_valid(mission_label):
        return
    var active := mini(mission_index, mission_names.size() - 1)
    var state := "COMPLETE" if mission_done[3] else "ACTIVE"
    mission_label.text = "MISSION: %s  [%s]" % [mission_names[active], state]
    weather_label.text = "WEATHER: %s   |   EMISSION: %s" % [weather_state, "ACTIVE" if emission_active else "STABLE"]
    status_label.text = "PACK %02d/%02d\nSCRAP %d  FILTER %d\nWATER %d  RATIONS %d" % [_inventory_weight(), capacity, inventory.get("SCRAP", 0), inventory.get("FILTER", 0), inventory.get("WATER", 0), inventory.get("RATION", 0)]
    if panel.visible and not map_visible:
        var lines := "[b]ACTIVE OPERATION[/b]\n" + mission_names[mini(mission_index, 3)] + "\n" + mission_details[mini(mission_index, 3)] + "\n\n[b]INVENTORY[/b]\n"
        for key in inventory.keys():
            lines += "%s  × %d\n" % [key, inventory[key]]
        lines += "\n[b]CONDITION[/b]\nFilter: %d%%\nEquipment: %d%%\nGenerator: %s\nRadio log: %s" % [int(filter_integrity), int(gear_condition), "ONLINE" if generator_active else "OFFLINE", "RECOVERED" if radio_recovered else "MISSING"]
        panel_text.text = lines

func _inventory_weight() -> int:
    var total := 0
    for key in inventory.keys():
        total += int(inventory[key])
    return total

func _toast(message: String) -> void:
    interaction_label.text = message
    var timer := get_tree().create_timer(2.4)
    timer.timeout.connect(func() -> void:
        if is_instance_valid(interaction_label):
            interaction_label.text = ""
    )
