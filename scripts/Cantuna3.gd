extends CharacterBody2D

signal vida_cantuna_cambiada(vida_actual: int, vida_maxima: int)
signal cantuna_derrotado

const VELOCIDAD = 320.0
const FUERZA_SALTO = -580.0
const VELOCIDAD_ESCALERA = 200.0
const GRAVEDAD = 980.0

var atacando: bool = false
var en_escalera: bool = false
var posicion_segura: Vector2 = Vector2.ZERO
var estaba_en_suelo: bool = false
var puede_moverse: bool = false
var esta_muerto: bool = false

@export var vida_maxima: int = 100
@export var alcance_ataque_diablo: float = 190.0
@export var margen_vertical_diablo: float = 260.0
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
	if not animacion.animation_finished.is_connected(_on_animacion_terminada):
		animacion.animation_finished.connect(_on_animacion_terminada)
	if diablo == null:
		diablo = _buscar_diablo()
	posicion_segura = global_position

func _buscar_diablo() -> Node2D:
	var raiz := get_tree().current_scene
	if raiz == null:
		return null
	for nodo in raiz.find_children("*", "", true, false):
		if nodo is Node2D and nodo.has_method("recibir_golpe_de_cantuna"):
			return nodo
	return null

func _physics_process(delta: float) -> void:
	if _tiempo_inicio > 0.0:
		_tiempo_inicio = maxf(0.0, _tiempo_inicio - delta)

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

	if Input.is_key_pressed(KEY_X) and not atacando and not en_escalera:
		atacando = true
		_golpe_aplicado_en_ataque = false
		animacion.play("atacar")

	if atacando:
		_intentar_golpear_diablo()

	if en_escalera:
		var subir_bajar = Input.get_axis("ui_up", "ui_down")
		velocity.y = subir_bajar * VELOCIDAD_ESCALERA
		velocity.x = Input.get_axis("ui_left", "ui_right") * (VELOCIDAD * 0.6)
	else:
		if not is_on_floor():
			velocity.y += GRAVEDAD * delta

		if (Input.is_action_just_pressed("ui_accept") or Input.is_action_just_pressed("ui_up")) and is_on_floor():
			velocity.y = FUERZA_SALTO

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

	var direccion = Input.get_axis("ui_left", "ui_right")
	if not en_escalera:
		if direccion != 0:
			velocity.x = direccion * VELOCIDAD
			animacion.flip_h = (direccion < 0)
		else:
			velocity.x = move_toward(velocity.x, 0, VELOCIDAD)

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

	if is_on_floor() and not estaba_en_suelo:
		posicion_segura = global_position
	estaba_en_suelo = is_on_floor()

	if global_position.y > 760:
		global_position = posicion_segura
		velocity = Vector2.ZERO

func _intentar_golpear_diablo() -> void:
	if _golpe_aplicado_en_ataque or esta_muerto:
		return

	if diablo == null:
		diablo = _buscar_diablo()
	if diablo == null:
		print("Cantuña no tiene asignado el nodo 'diablo' en el Inspector.")
		return

	var dist_x_cuerpo := absf(global_position.x - diablo.global_position.x)
	var dist_y_cuerpo := absf(global_position.y - diablo.global_position.y)

	var anim_diablo := diablo.get_node_or_null("AnimatedSprite2D") as Node2D
	var dist_x_sprite := dist_x_cuerpo
	var dist_y_sprite := dist_y_cuerpo
	if anim_diablo != null:
		dist_x_sprite = absf(global_position.x - anim_diablo.global_position.x)
		dist_y_sprite = absf(global_position.y - anim_diablo.global_position.y)

	var en_rango_x := dist_x_cuerpo <= alcance_ataque_diablo or dist_x_sprite <= alcance_ataque_diablo
	var en_rango_y := dist_y_cuerpo <= margen_vertical_diablo or dist_y_sprite <= margen_vertical_diablo

	if not (en_rango_x and en_rango_y):
		return

	var vuln: bool = false
	if diablo.has_method("esta_vulnerable"):
		vuln = bool(diablo.call("esta_vulnerable"))
	elif diablo.get("estado") != null:
		vuln = int(diablo.get("estado")) == 2

	if not vuln:
		print("Golpeaste cerca del Diablo, pero aún no está vulnerable (estado: ", diablo.get("estado"), ").")
		return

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
