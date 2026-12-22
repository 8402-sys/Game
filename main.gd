extends Node3D

const PlayerScript = preload("res://scripts/player.gd")
var player: CharacterBody3D
var elapsed := 0.0
var running := true
var timer_label: Label
var status_label: Label
var touch_buttons := []

func _ready() -> void:
    _setup_input()
    _build_world()
    _spawn_player()
    _build_ui()

func _process(delta: float) -> void:
    if running:
        elapsed += delta
        if is_instance_valid(timer_label):
            timer_label.text = "TIME  " + _format_time(elapsed)

func _setup_input() -> void:
    _add_key("move_forward", KEY_W)
    _add_key("move_forward", KEY_UP)
    _add_key("move_back", KEY_S)
    _add_key("move_back", KEY_DOWN)
    _add_key("move_left", KEY_A)
    _add_key("move_left", KEY_LEFT)
    _add_key("move_right", KEY_D)
    _add_key("move_right", KEY_RIGHT)
    _add_key("jump", KEY_SPACE)

func _add_key(action: String, keycode: Key) -> void:
    if not InputMap.has_action(action):
        InputMap.add_action(action)
    var event := InputEventKey.new()
    event.physical_keycode = keycode
    InputMap.action_add_event(action, event)

func _build_world() -> void:
    var world_env := WorldEnvironment.new()
    var env := Environment.new()
    env.background_mode = Environment.BG_SKY
    var sky := Sky.new()
    var sky_mat := ProceduralSkyMaterial.new()
    sky_mat.sky_top_color = Color(0.12, 0.34, 0.62)
    sky_mat.sky_horizon_color = Color(0.55, 0.78, 0.94)
    sky_mat.ground_bottom_color = Color(0.08, 0.12, 0.20)
    sky_mat.ground_horizon_color = Color(0.55, 0.78, 0.94)
    sky.sky_material = sky_mat
    env.sky = sky
    env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
    env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    world_env.environment = env
    add_child(world_env)

    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-48, -30, 0)
    sun.light_energy = 1.25
    sun.shadow_enabled = true
    add_child(sun)

    # Start platform and connected course sections.
    _platform(Vector3(0, -0.5, 2), Vector3(12, 1, 18), Color(0.12, 0.52, 0.68))
    _platform(Vector3(0, -0.5, -10), Vector3(9, 1, 8), Color(0.18, 0.62, 0.68))
    _platform(Vector3(0, -0.5, -20), Vector3(9, 1, 8), Color(0.22, 0.56, 0.74))
    _platform(Vector3(0, -0.5, -30), Vector3(12, 1, 10), Color(0.30, 0.48, 0.78))

    # Bright lane markings.
    for x in [-4.5, 4.5]:
        _decor_box(Vector3(x, 0.03, -12), Vector3(0.18, 0.08, 29), Color(0.98, 0.82, 0.28))

    # Jump pads / stepping blocks.
    _platform(Vector3(-2.2, 0.35, -7.0), Vector3(2.0, 0.7, 1.8), Color(1.0, 0.48, 0.18))
    _platform(Vector3(2.2, 0.55, -10.0), Vector3(2.0, 1.1, 1.8), Color(0.96, 0.30, 0.35))
    _platform(Vector3(-2.0, 0.25, -13.0), Vector3(2.2, 0.5, 1.8), Color(0.98, 0.68, 0.20))

    # Rotating-looking gate bars (solid visual obstacles).
    _platform(Vector3(0, 1.0, -18.0), Vector3(6.0, 0.35, 0.45), Color(0.95, 0.24, 0.32))
    _platform(Vector3(0, 1.0, -25.0), Vector3(6.0, 0.35, 0.45), Color(0.95, 0.24, 0.32))

    # Side rails.
    for z in [2, -10, -20, -30]:
        _decor_box(Vector3(-5.8, 0.35, z), Vector3(0.25, 0.7, 8), Color(0.08, 0.22, 0.35))
        _decor_box(Vector3(5.8, 0.35, z), Vector3(0.25, 0.7, 8), Color(0.08, 0.22, 0.35))

    # Finish arch and trigger.
    _decor_box(Vector3(-3.0, 1.5, -33.8), Vector3(0.35, 3.0, 0.35), Color(0.20, 1.0, 0.64))
    _decor_box(Vector3(3.0, 1.5, -33.8), Vector3(0.35, 3.0, 0.35), Color(0.20, 1.0, 0.64))
    _decor_box(Vector3(0, 3.0, -33.8), Vector3(6.3, 0.35, 0.35), Color(0.20, 1.0, 0.64))
    var finish := Area3D.new()
    finish.position = Vector3(0, 1.2, -34.0)
    var finish_shape := CollisionShape3D.new()
    var box := BoxShape3D.new()
    box.size = Vector3(6.0, 3.0, 1.5)
    finish_shape.shape = box
    finish.add_child(finish_shape)
    finish.body_entered.connect(_on_finish_entered)
    add_child(finish)

    # Background floating scenery.
    for i in range(18):
        var rock := MeshInstance3D.new()
        var mesh := SphereMesh.new()
        mesh.radius = randf_range(0.5, 1.8)
        mesh.height = mesh.radius * 1.6
        rock.mesh = mesh
        var mat := StandardMaterial3D.new()
        mat.albedo_color = [Color(0.22,0.48,0.68), Color(0.30,0.62,0.72), Color(0.40,0.52,0.78)][i % 3]
        rock.material_override = mat
        rock.position = Vector3(randf_range(-17,17), randf_range(-1,8), randf_range(-38,10))
        add_child(rock)

func _platform(pos: Vector3, size: Vector3, color: Color) -> void:
    var body := StaticBody3D.new()
    body.position = pos
    var mesh_instance := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = size
    mesh_instance.mesh = mesh
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    mat.roughness = 0.48
    mesh_instance.material_override = mat
    body.add_child(mesh_instance)
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = size
    collision.shape = shape
    body.add_child(collision)
    add_child(body)

func _decor_box(pos: Vector3, size: Vector3, color: Color) -> void:
    var mesh_instance := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = size
    mesh_instance.mesh = mesh
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    mat.metallic = 0.15
    mesh_instance.material_override = mat
    mesh_instance.position = pos
    add_child(mesh_instance)

func _spawn_player() -> void:
    player = CharacterBody3D.new()
    player.name = "RUSH_Player"
    player.set_script(PlayerScript)
    player.position = Vector3(0, 0.15, 5)
    add_child(player)

func _build_ui() -> void:
    var layer := CanvasLayer.new()
    add_child(layer)
    var panel := ColorRect.new()
    panel.color = Color(0.02, 0.08, 0.15, 0.72)
    panel.position = Vector2(20, 18)
    panel.size = Vector2(260, 76)
    layer.add_child(panel)

    var title := Label.new()
    title.text = "CHAOS RUSH  |  SOLO RUN"
    title.position = Vector2(34, 24)
    title.add_theme_font_size_override("font_size", 18)
    title.add_theme_color_override("font_color", Color(0.35, 1.0, 0.82))
    layer.add_child(title)

    timer_label = Label.new()
    timer_label.text = "TIME  00:00.0"
    timer_label.position = Vector2(34, 54)
    timer_label.add_theme_font_size_override("font_size", 20)
    timer_label.add_theme_color_override("font_color", Color.WHITE)
    layer.add_child(timer_label)

    status_label = Label.new()
    status_label.text = "WASD / ARROWS to move  •  SPACE to jump"
    status_label.position = Vector2(20, 104)
    status_label.add_theme_font_size_override("font_size", 16)
    status_label.add_theme_color_override("font_color", Color.WHITE)
    layer.add_child(status_label)

    _make_touch_controls(layer)

func _make_touch_controls(layer: CanvasLayer) -> void:
    # On-screen directional buttons work with touch and mouse.
    var base_y := 560.0
    _touch_button(layer, "◀", Vector2(38, base_y), "move_left")
    _touch_button(layer, "▶", Vector2(154, base_y), "move_right")
    _touch_button(layer, "▲", Vector2(96, base_y - 58), "move_forward")
    _touch_button(layer, "▼", Vector2(96, base_y + 58), "move_back")
    _touch_button(layer, "JUMP", Vector2(1060, base_y + 8), "jump", true)

func _touch_button(layer: CanvasLayer, label_text: String, pos: Vector2, action: String, wide := false) -> void:
    var button := Button.new()
    button.text = label_text
    button.position = pos
    button.size = Vector2(104, 58) if wide else Vector2(52, 52)
    button.add_theme_font_size_override("font_size", 20 if not wide else 18)
    button.add_theme_color_override("font_color", Color.WHITE)
    var normal := StyleBoxFlat.new()
    normal.bg_color = Color(0.03, 0.12, 0.22, 0.72)
    normal.border_color = Color(0.25, 0.95, 0.82, 0.9)
    normal.set_border_width_all(2)
    normal.corner_radius_top_left = 14
    normal.corner_radius_top_right = 14
    normal.corner_radius_bottom_left = 14
    normal.corner_radius_bottom_right = 14
    button.add_theme_stylebox_override("normal", normal)
    var pressed := StyleBoxFlat.new()
    pressed.bg_color = Color(0.10, 0.48, 0.52, 0.95)
    pressed.set_border_width_all(2)
    pressed.border_color = Color.WHITE
    pressed.corner_radius_top_left = 14
    pressed.corner_radius_top_right = 14
    pressed.corner_radius_bottom_left = 14
    pressed.corner_radius_bottom_right = 14
    button.add_theme_stylebox_override("pressed", pressed)
    button.button_down.connect(func(): Input.action_press(action))
    button.button_up.connect(func(): Input.action_release(action))
    layer.add_child(button)

func _on_finish_entered(body: Node3D) -> void:
    if body == player and running:
        running = false
        player.finished = true
        status_label.text = "🏁 FINISH!  Your time: " + _format_time(elapsed) + "  —  Press R to restart."
        status_label.add_theme_color_override("font_color", Color(0.35, 1.0, 0.55))

func _input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and event.keycode == KEY_R:
        get_tree().reload_current_scene()

func _format_time(value: float) -> String:
    var minutes := int(value) / 60
    var seconds := fmod(value, 60.0)
    return "%02d:%04.1f" % [minutes, seconds]
