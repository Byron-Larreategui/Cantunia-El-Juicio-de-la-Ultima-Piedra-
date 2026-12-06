extends CharacterBody2D

const VELOCIDAD = 320.0
const FUERZA_SALTO = -460.0
const VELOCIDAD_ESCALERA = 200.0
const GRAVEDAD = 980.0

var atacando: bool = false
var en_escalera: bool = false
var posicion_segura: Vector2 = Vector2.ZERO
var estaba_en_suelo: bool = false

@onready var animacion: AnimatedSprite2D = $AnimatedSprite2D
@onready var colision: CollisionShape2D = $CollisionShape2D

func _ready() -> void:
	animacion.animation_finished.connect(_on_animacion_terminada)
	posicion_segura = global_position

func _physics_process(delta: float) -> void:
	# 1. Ataque con antorcha (Tecla X)
	if Input.is_key_pressed(KEY_X) and not atacando and not en_escalera:
		atacando = true
		animacion.play("atacar")

	# 2. Movimiento en escaleras vs. gravedad normal
	if en_escalera:
		var subir_bajar = Input.get_axis("ui_up", "ui_down")
		velocity.y = subir_bajar * VELOCIDAD_ESCALERA
		velocity.x = Input.get_axis("ui_left", "ui_right") * (VELOCIDAD * 0.6)
	else:
		if not is_on_floor():
			velocity.y += GRAVEDAD * delta

		if (Input.is_action_just_pressed("ui_accept") or Input.is_action_just_pressed("ui_up")) and is_on_floor():
			velocity.y = FUERZA_SALTO

	# 3. Agacharse (reduce la caja o cápsula de colisión a la mitad)
	var esta_agachado = Input.is_action_pressed("ui_down") and is_on_floor() and not en_escalera and not atacando
	if colision.shape is RectangleShape2D:
		if esta_agachado:
			colision.shape.size.y = 32
			colision.position.y = -16
		else:
			colision.shape.size.y = 64
			colision.position.y = -32
	elif colision.shape is CapsuleShape2D:
		if esta_agachado:
			colision.shape.height = 32
			colision.position.y = -16
		else:
			colision.shape.height = 64
			colision.position.y = -32

	# 4. Movimiento horizontal y giro visual
	var direccion = Input.get_axis("ui_left", "ui_right")
	if not en_escalera:
		if direccion != 0:
			velocity.x = direccion * VELOCIDAD
			animacion.flip_h = (direccion < 0)
		else:
			velocity.x = move_toward(velocity.x, 0, VELOCIDAD)

	# 5. Selección automática de animación
	if atacando:
		pass
	elif en_escalera:
		animacion.play("escalar")
		if velocity.y == 0:
			animacion.pause()
	elif esta_agachado:
		animacion.play("agacharse")
	elif not is_on_floor():
		if velocity.y < 0:
			animacion.play("saltar")
		else:
			animacion.play("caer")
	elif direccion != 0:
		animacion.play("correr")
	else:
		animacion.play("quieto")

	move_and_slide()

	# 6. Guardar última superficie segura y reaparecer si cae al vacío
	if is_on_floor() and not estaba_en_suelo:
		posicion_segura = global_position
	estaba_en_suelo = is_on_floor()

	if global_position.y > 760:
		global_position = posicion_segura
		velocity = Vector2.ZERO

func _on_animacion_terminada() -> void:
	if animacion.animation == "atacar":
		atacando = false
