extends Node

var game
var inventory := {"MEDKIT": 2, "WATER": 2, "RATIONS": 2, "SCRAP": 0, "FILTER": 1}
var mask_on := false
var filter_health := 100.0
var emission_clock := 165.0
var emission_active := false
var quest_stage := 0
var generator_on := false
var radio_frequency := 87.5
var radio_status := "STATIC"
var trader_stock := 3
var map_panel: Panel
var mask_overlay: ColorRect
var mask_status: Label
var status_label: Label
var prompt_label: Label
var props: Array[Dictionary] = []
var weather_clock := 0.0

func setup(owner: Node3D) -> void:
    game = owner
    _build_world_items()
    _build_hud()

func _build_world_items() -> void:
    _add_item("SUPPLY CACHE", Vector3(-7, 0, -8), Color(0.42, 0.29, 0.16), "cache")
    _add_item("MEDICAL CASE", Vector3(8, 0, -18), Color(0.55, 0.16, 0.14), "medkit")
    _add_item("WATER CANISTER", Vector3(6, 0, -35), Color(0.12, 0.35, 0.48), "water")
    _add_item("SIGNAL RELAY", Vector3(-8, 0, -27), Color(0.20, 0.48, 0.43), "relay")
    _add_item("SIGNAL CORE", Vector3(-3, 0, -18), Color(0.16, 0.78, 0.68), "core")
    _add_item("BUNKER CONSOLE", Vector3(0, 0, -46), Color(0.18, 0.66, 0.50), "terminal")
    _add_item("GENERATOR", Vector3(3, 0, -45), Color(0.36, 0.39, 0.35), "generator")
    _add_item("TRADER", Vector3(4, 0, -47), Color(0.55, 0.43, 0.24), "trader")
    _add_item("REST POINT", Vector3(-2, 0, -46), Color(0.26, 0.31, 0.29), "rest")
    for i in range(5):
        _add_item("SCRAP", Vector3(float(i * 4 - 8), 0, -5.0 - float(i * 7)), Color(0.35, 0.39, 0.38), "scrap")

func _add_item(title: String, point: Vector3, tint: Color, kind: String) -> void:
    var prop := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = Vector3(0.72, 0.58, 0.62)
    prop.mesh = mesh
    prop.position = point + Vector3(0, 0.34, 0)
    var mat := StandardMaterial3D.new()
    mat.albedo_color = tint
    mat.metallic = 0.25
    mat.roughness = 0.8
    prop.material_override = mat
    game.add_child(prop)
    var label := Label3D.new()
    label.text = title
    label.position = point + Vector3(0, 1.05, 0)
    label.font_size = 30
    label.pixel_size = 0.009
    label.modulate = Color(0.78, 0.91, 0.84)
    label.outline_size = 5
    game.add_child(label)
    props.append({"name": title, "position": point, "kind": kind, "node": prop, "label": label, "used": false})

func _build_hud() -> void:
    var layer := CanvasLayer.new()
    add_child(layer)
    var root := Control.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    layer.add_child(root)
    status_label = Label.new()
    status_label.position = Vector2(22, 242)
    status_label.add_theme_font_size_override("font_size", 15)
    status_label.add_theme_color_override("font_color", Color(0.72, 0.88, 0.80))
    root.add_child(status_label)
    mask_overlay = ColorRect.new()
    mask_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mask_overlay.color = Color(0.12, 0.19, 0.16, 0.22)
    mask_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
    mask_overlay.visible = false
    root.add_child(mask_overlay)
    mask_status = Label.new()
    mask_status.text = "RESPIRATOR SEALED  //  VISOR ACTIVE"
    mask_status.position = Vector2(22, 274)
    mask_status.add_theme_font_size_override("font_size", 14)
    mask_status.add_theme_color_override("font_color", Color(0.72, 0.95, 0.82))
    mask_status.visible = false
    root.add_child(mask_status)
    prompt_label = Label.new()
    prompt_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
    prompt_label.position = Vector2(-190, -65)
    prompt_label.add_theme_font_size_override("font_size", 18)
    prompt_label.add_theme_color_override("font_color", Color(0.72, 1.0, 0.84))
    root.add_child(prompt_label)
    map_panel = Panel.new()
    map_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
    map_panel.position = Vector2(-220, -150)
    map_panel.size = Vector2(440, 300)
    map_panel.visible = false
    var map_text := Label.new()
    map_text.text = "SECTOR 07 // FIELD MAP\n\n[N] RADIO TOWER\n       |\n[!] ANOMALY FIELD ---- [X] WRECK\n       |\n[SAFE] BUNKER ---- [TRADER] CAMP\n\nOBJECTIVE: RESTORE THE SIGNAL"
    map_text.position = Vector2(22, 18)
    map_text.add_theme_font_size_override("font_size", 18)
    map_panel.add_child(map_text)
    root.add_child(map_panel)

func _button(root: Control, title: String, offset: Vector2, callback: Callable) -> void:
    var button := Button.new()
    button.text = title
    button.size = Vector2(96, 58)
    button.anchor_left = 1
    button.anchor_right = 1
    button.anchor_top = 1
    button.anchor_bottom = 1
    button.position = offset
    button.add_theme_font_size_override("font_size", 16)
    button.pressed.connect(callback)
    root.add_child(button)

func tick(delta: float) -> void:
    if game == null or not is_instance_valid(game.player):
        return
    weather_clock += delta
    emission_clock -= delta
    var storm := sin(weather_clock * 0.012) > 0.78
    if storm:
        game.world_environment.fog_density = maxf(game.world_environment.fog_density, 0.007)
        game.wetness = minf(100.0, game.wetness + delta * 0.55)
    if emission_clock <= 0.0:
        emission_active = not emission_active
        emission_clock = 145.0 if emission_active else 42.0
        game.objective_text = "EMISSION WARNING // GET INSIDE THE BUNKER" if emission_active else "EMISSION PASSED // FIELD STABILIZED"
    var sheltered: bool = game.inside_shelter
    if mask_on:
        filter_health = maxf(0.0, filter_health - delta * (0.10 if emission_active or storm else 0.025))
        if filter_health <= 0.0:
            mask_on = false
            mask_overlay.visible = false
            mask_status.visible = false
    if emission_active and not sheltered:
        game.radiation_level += delta * (2.5 if mask_on else 7.0)
        if not mask_on:
            game.player_health = maxf(0.0, game.player_health - delta * 0.65)
    if game.hydration < 20.0 or game.hunger < 20.0:
        game.stamina = maxf(0.0, game.stamina - delta * 0.45)
    if game.player_health <= 0.0:
        game.player_health = 100.0
        game.player.global_position = Vector3(0, 1.1, -43)
        game.objective_text = "RECOVERED AT SAFE ZONE // RATIONS LOST"
        inventory["RATIONS"] = maxi(0, int(inventory["RATIONS"]) - 1)
    var nearest := _nearest_index()
    if nearest >= 0:
        prompt_label.text = "USE  //  " + str(props[nearest]["name"])
    else:
        prompt_label.text = "EXPLORE  //  SEARCH THE SECTOR"
    status_label.text = "RESPIRATOR %s  FILTER %03d%%   RADIO %.1f MHz %s\nCARRY: MED %d  WATER %d  FOOD %d  SCRAP %d  |  SIGNAL STAGE %d" % ["ON" if mask_on else "OFF", int(filter_health), radio_frequency, radio_status, int(inventory["MEDKIT"]), int(inventory["WATER"]), int(inventory["RATIONS"]), int(inventory["SCRAP"]), quest_stage]

func _nearest_index() -> int:
    var nearest := -1
    var nearest_distance := 3.2
    for i in range(props.size()):
        var item: Dictionary = props[i]
        if bool(item["used"]):
            continue
        var distance: float = game.player.global_position.distance_to(item["position"])
        if distance < nearest_distance:
            nearest_distance = distance
            nearest = i
    return nearest

func interact() -> void:
    var index := _nearest_index()
    if index < 0:
        game.objective_text = "NO OBJECT IN REACH"
        return
    var item: Dictionary = props[index]
    match str(item["kind"]):
        "cache":
            inventory["RATIONS"] = int(inventory["RATIONS"]) + 2
            inventory["FILTER"] = int(inventory["FILTER"]) + 1
            inventory["SCRAP"] = int(inventory["SCRAP"]) + 2
            filter_health = minf(100.0, filter_health + 65.0)
            game.objective_text = "CACHE SECURED // RATIONS +2 FILTER +1 SCRAP +2"
        "medkit":
            inventory["MEDKIT"] = int(inventory["MEDKIT"]) + 1
            game.objective_text = "MEDICAL KIT RECOVERED"
        "water":
            inventory["WATER"] = int(inventory["WATER"]) + 2
            game.objective_text = "WATER CANISTERS RECOVERED"
        "scrap":
            inventory["SCRAP"] = int(inventory["SCRAP"]) + 1
            game.objective_text = "SCRAP SALVAGED"
        "relay":
            quest_stage = maxi(quest_stage, 1)
            radio_status = "RELAY LOCK"
            game.objective_text = "SIGNAL RELAY ONLINE // RESTORE THE GENERATOR"
        "generator":
            generator_on = true
            quest_stage = maxi(quest_stage, 2)
            game.objective_text = "GENERATOR RESTORED // SIGNAL CORE LOCATED"
            for lamp in game.street_lights:
                if is_instance_valid(lamp):
                    lamp.light_energy = maxf(lamp.light_energy, 0.65)
        "core":
            if not generator_on:
                game.objective_text = "SIGNAL CORE LOCKED // RESTORE THE GENERATOR FIRST"
                return
            quest_stage = maxi(quest_stage, 3)
            game.objective_text = "SIGNAL CORE RECOVERED // RETURN TO THE BUNKER"
        "terminal":
            if quest_stage < 3:
                game.objective_text = "BUNKER CONSOLE // SIGNAL CORE REQUIRED"
                return
            quest_stage = 4
            game.objective_text = "SIGNAL RESTORED // SECTOR 07 SECURED"
        "trader":
            if int(inventory["SCRAP"]) >= 2 and trader_stock > 0:
                inventory["SCRAP"] = int(inventory["SCRAP"]) - 2
                inventory["MEDKIT"] = int(inventory["MEDKIT"]) + 1
                trader_stock -= 1
                game.objective_text = "TRADE COMPLETE // MEDKIT +1"
            else:
                game.objective_text = "TRADER // 2 SCRAP FOR 1 MEDKIT"
        "rest":
            if sheltered():
                game.sleepiness = maxf(0.0, game.sleepiness - 45.0)
                game.player_health = minf(100.0, game.player_health + 18.0)
                game.stamina = 100.0
                game.objective_text = "RESTED // STATUS RECOVERED"
            else:
                game.objective_text = "REST ONLY AVAILABLE INSIDE THE BUNKER"
    item["used"] = true
    props[index] = item
    var node: Node = item["node"]
    var label: Node = item["label"]
    if is_instance_valid(node):
        node.queue_free()
    if is_instance_valid(label):
        label.queue_free()

func sheltered() -> bool:
    return game.player.global_position.distance_to(Vector3(0, 0, -43)) < 5.2

func toggle_mask() -> void:
    if mask_on:
        mask_on = false
        mask_overlay.visible = false
        mask_status.visible = false
        game.objective_text = "RESPIRATOR REMOVED"
        return
    if filter_health <= 0.0:
        if int(inventory["FILTER"]) <= 0:
            game.objective_text = "FILTER EMPTY // FIND A REPLACEMENT"
            return
        inventory["FILTER"] = int(inventory["FILTER"]) - 1
        filter_health = 100.0
    mask_on = true
    mask_overlay.visible = true
    mask_status.visible = true
    game.objective_text = "RESPIRATOR SEALED"

func toggle_map() -> void:
    map_panel.visible = not map_panel.visible

func radio_scan() -> void:
    radio_frequency += 0.5
    if radio_frequency > 108.0:
        radio_frequency = 87.5
    radio_status = "SIGNAL" if quest_stage > 0 else "STATIC"
    game.objective_text = "RADIO %.1f MHz // %s" % [radio_frequency, radio_status]

func use_supply() -> void:
    if int(inventory["RATIONS"]) > 0:
        inventory["RATIONS"] = int(inventory["RATIONS"]) - 1
        game.hunger = minf(100.0, game.hunger + 30.0)
    if int(inventory["WATER"]) > 0:
        inventory["WATER"] = int(inventory["WATER"]) - 1
        game.hydration = minf(100.0, game.hydration + 35.0)
    game.objective_text = "FIELD RATIONS USED"

func use_medkit() -> void:
    if int(inventory["MEDKIT"]) > 0:
        inventory["MEDKIT"] = int(inventory["MEDKIT"]) - 1
        game.player_health = minf(100.0, game.player_health + 35.0)
        game.objective_text = "MEDICAL KIT USED // HEALTH RESTORED"
    else:
        game.objective_text = "NO MEDICAL KITS"
