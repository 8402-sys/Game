extends CharacterBody3D

@export var move_speed: float = 8.0
@export var jump_velocity: float = 8.5
@export var gravity: float = 22.0
var finished := false

func _ready() -> void:
    _make_character()
    var camera := Camera3D.new()
    camera.name = "FollowCamera"
    camera.position = Vector3(0, 5.2, 9.0)
    camera.rotation_degrees = Vector3(-22, 0, 0)
    camera.current = true
    add_child(camera)

func _physics_process(delta: float) -> void:
    if finished:
        velocity.x = move_toward(velocity.x, 0.0, move_speed * delta * 4.0)
        velocity.z = move_toward(velocity.z, 0.0, move_speed * delta * 4.0)
        if not is_on_floor():
            velocity.y -= gravity * delta
        move_and_slide()
        return

    if not is_on_floor():
        velocity.y -= gravity * delta
    elif Input.is_action_just_pressed("jump"):
        velocity.y = jump_velocity

    var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
    var direction := Vector3(input_dir.x, 0, input_dir.y)
    if direction.length() > 1.0:
        direction = direction.normalized()

    # Camera faces toward the course; movement is relative to the player's world axes.
    var target := direction * move_speed
    velocity.x = move_toward(velocity.x, target.x, move_speed * delta * 8.0)
    velocity.z = move_toward(velocity.z, target.z, move_speed * delta * 8.0)

    if direction.length() > 0.12:
        var look_target := global_position + Vector3(direction.x, 0, direction.z)
        look_at(look_target, Vector3.UP)

    move_and_slide()

func _make_character() -> void:
    var body_shape := CapsuleShape3D.new()
    body_shape.radius = 0.48
    body_shape.height = 1.65
    var collision := CollisionShape3D.new()
    collision.shape = body_shape
    collision.position.y = 0.95
    add_child(collision)

    var suit := StandardMaterial3D.new()
    suit.albedo_color = Color(0.08, 0.72, 0.83)
    suit.metallic = 0.12
    suit.roughness = 0.38

    var body := MeshInstance3D.new()
    var body_mesh := CapsuleMesh.new()
    body_mesh.radius = 0.48
    body_mesh.height = 1.65
    body.mesh = body_mesh
    body.material_override = suit
    body.position.y = 0.95
    add_child(body)

    var head_mat := StandardMaterial3D.new()
    head_mat.albedo_color = Color(1.0, 0.68, 0.40)
    var head := MeshInstance3D.new()
    var head_mesh := SphereMesh.new()
    head_mesh.radius = 0.34
    head_mesh.height = 0.68
    head.mesh = head_mesh
    head.material_override = head_mat
    head.position.y = 1.92
    add_child(head)

    var visor_mat := StandardMaterial3D.new()
    visor_mat.albedo_color = Color(0.04, 0.12, 0.22)
    visor_mat.metallic = 0.45
    var visor := MeshInstance3D.new()
    var visor_mesh := SphereMesh.new()
    visor_mesh.radius = 0.23
    visor_mesh.height = 0.18
    visor.mesh = visor_mesh
    visor.material_override = visor_mat
    visor.position = Vector3(0, 1.98, -0.27)
    visor.scale = Vector3(1.0, 0.55, 0.42)
    add_child(visor)
