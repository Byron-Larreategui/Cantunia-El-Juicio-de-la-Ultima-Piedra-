extends Area2D

@export var velocidad: float = 220.0
@export var danio_a_cantuna: int = 15
@export var tiempo_vida: float = 5.0

@onready var anim: AnimatedSprite2D = $AnimatedSprite2D

var direccion_x: float = -1.0
var muriendo: bool = false

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	if anim != null:
		anim.animation_finished.connect(_on_animacion_terminada)
		_reproducir("corriendo")
	get_tree().create_timer(tiempo_vida).timeout.connect(_iniciar_muerte)

func configurar_direccion(dir_x: float) -> void:
	direccion_x = -1.0 if dir_x < 0.0 else 1.0
	if anim != null:
		# Si el sprite base mira a la derecha, flip_h = true mira a la izquierda
		anim.flip_h = direccion_x < 0.0

func _physics_process(delta: float) -> void:
	if muriendo:
		return
	position.x += direccion_x * velocidad * delta

func _on_body_entered(body: Node) -> void:
	if muriendo:
		return
	if body.name == "Cantuna" or body.is_in_group("cantuna"):
		if body.has_method("recibir_danio"):
			body.recibir_danio(danio_a_cantuna)
		_iniciar_muerte()

func _iniciar_muerte() -> void:
	if muriendo:
		return
	muriendo = true
	set_deferred("monitoring", false)
	if anim != null and anim.sprite_frames != null and anim.sprite_frames.has_animation("muriendo"):
		anim.play("muriendo")
	else:
		queue_free()

func _reproducir(nombre: String) -> void:
	if anim != null and anim.sprite_frames != null and anim.sprite_frames.has_animation(nombre):
		if anim.animation != nombre:
			anim.play(nombre)

func _on_animacion_terminada() -> void:
	if anim != null and anim.animation == "muriendo":
		queue_free()
