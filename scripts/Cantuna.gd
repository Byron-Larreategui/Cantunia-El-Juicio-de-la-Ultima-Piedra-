extends CharacterBody2D

signal vida_cantuna_cambiada(vida_actual: int, vida_maxima: int)
signal cantuna_derrotado

const VELOCIDAD = 320.0
const FUERZA_SALTO = -460.0
const VELOCIDAD_ESCALERA = 200.0
const GRAVEDAD = 980.0

var atacando: bool = false
var en_escalera: bool = false
var posicion_segura: Vector2 = Vector2.ZERO
var estaba_en_suelo: bool = false
var puede_moverse: bool = false
var esta_muerto: bool = false

@export var vida_maxima: int = 100
@export var alcance_ataque_diablo: float = 165.0
@export var tiempo_invulnerable: float = 0.8
@export var diablo: Node2D

var vida_actual: int = 0
var invulnerable: bool = false
var _golpe_aplicado_en_ataque: bool = false
var _tiempo_inicio: float = 0.0

@onready var animacion: AnimatedSprite2D = $AnimatedSprite2D
@onready var colision: CollisionShape2D = $CollisionShape2D

func _ready() -> void:
	if vida_maxima <= 0:
		vida_maxima = 100
	vida_actual = vida_maxima
	esta_muerto = false
	invulnerable = false
	_tiempo_inicio = 0.5
	vida_cantuna_cambiada.emit(vida_actual, vida_maxima)
	animacion.animation_finished.connect(_on_animacion_terminada)
	posicion_segura = global_position

func _physics_process(delta: float) -> void:
	if _tiempo_inicio > 0.0:
		_tiempo_inicio = maxf(0.0, _tiempo_inicio - delta)

	# 0. Bloqueo total durante muerte
	if esta_muerto:
		velocity.x = 0.0
		if not is_on_floor():
			velocity.y += GRAVEDAD * delta
		move_and_slide()
		return

	if not puede_moverse:
		velocity.x = 0.0
		if not is_on_floor():
			velocity.y += GRAVEDAD * delta
		if animacion.animation != "quieto":
			animacion.play("quieto")
		move_and_slide()
		return

	# 1. Ataque con antorcha (Tecla X)
	if Input.is_key_pressed(KEY_X) and not atacando and not en_escalera:
		atacando = true
		_golpe_aplicado_en_ataque = false
		animacion.play("atacar")

	if atacando:
		_intentar_golpear_diablo()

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

func _intentar_golpear_diablo() -> void:
	if _golpe_aplicado_en_ataque or diablo == null or esta_muerto:
		return

	var objetivo_pos := diablo.global_position
	var anim_diablo := diablo.get_node_or_null("AnimatedSprite2D") as Node2D
	if anim_diablo != null:
		objetivo_pos = anim_diablo.global_position

	var dist_x := absf(global_position.x - objetivo_pos.x)
	var dist_y := absf(global_position.y - objetivo_pos.y)

	var vuln: bool = false
	if diablo.has_method("esta_vulnerable"):
		vuln = bool(diablo.call("esta_vulnerable"))
	elif diablo.get("estado") != null:
		vuln = int(diablo.get("estado")) == 2 # ESPERANDO

	if dist_x <= alcance_ataque_diablo and dist_y <= 200.0 and vuln:
		if diablo.has_method("recibir_golpe_de_cantuna"):
			_golpe_aplicado_en_ataque = true
			diablo.call("recibir_golpe_de_cantuna")

func recibir_danio(cantidad: int) -> void:
	if _tiempo_inicio > 0.0 or not puede_moverse:
		print("Daño ignorado al inicio/diálogo -> cantidad:", cantidad, " puede_moverse:", puede_moverse)
		return
	if invulnerable or esta_muerto or vida_actual <= 0:
		return

	vida_actual = max(0, vida_actual - cantidad)
	vida_cantuna_cambiada.emit(vida_actual, vida_maxima)
	print("Cantuña recibió daño: ", cantidad, " | Vida: ", vida_actual)

	if vida_actual <= 0:
		_morir_cantuna()
		return

	invulnerable = true
	modulate = Color(1.0, 0.45, 0.45, 1.0)
	await get_tree().create_timer(tiempo_invulnerable).timeout
	if not esta_muerto:
		modulate = Color(1.0, 1.0, 1.0, 1.0)
		invulnerable = false

func _morir_cantuna() -> void:
	if esta_muerto:
		return
	esta_muerto = true
	puede_moverse = false
	atacando = false
	invulnerable = false
	modulate = Color.WHITE
	velocity = Vector2.ZERO

	if animacion != null and animacion.sprite_frames != null and animacion.sprite_frames.has_animation("muriendo"):
		animacion.play("muriendo")
	else:
		cantuna_derrotado.emit()

func _on_animacion_terminada() -> void:
	if animacion.animation == "atacar":
		atacando = false
		_golpe_aplicado_en_ataque = false
	elif animacion.animation == "muriendo" and esta_muerto:
		cantuna_derrotado.emit()

func _on_dialogo_pelea_dialogo_terminado() -> void:
	if not esta_muerto:
		puede_moverse = true
		
