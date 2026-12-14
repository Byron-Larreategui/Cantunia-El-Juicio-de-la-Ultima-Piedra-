extends CharacterBody2D

signal vida_cantuna_cambiada(vida_actual: int, vida_maxima: int)
signal cantuna_derrotado

@export var velocidad: float = 300.0
@export var velocidad_escalera: float = 180.0
@export var fuerza_salto: float = -520.0
@export var vida_maxima: int = 100
@export var bloquear_al_inicio: bool = false
@export var duracion_herido: float = 0.25

# Reaparición al caer en el Nivel 1
@export var reaparecer_al_caer: bool = true
@export var limite_caida_y: float = 1200.0
@export var danio_por_caida: int = 0

var gravedad: float = ProjectSettings.get_setting("physics/2d/default_gravity")
var vida_actual: int = 100
var puede_moverse: bool = true
var esta_recibiendo_danio: bool = false
var esta_muerto: bool = false
var en_escalera: bool = false
var trepando: bool = false
var ultimo_punto_seguro: Vector2 = Vector2.ZERO
var _tiene_punto_seguro: bool = false
var _token_herido: int = 0
var _w_presionada_antes: bool = false

@onready var anim: AnimatedSprite2D = $AnimatedSprite2D
@onready var animacion: AnimatedSprite2D = $AnimatedSprite2D

func _ready() -> void:
	vida_actual = vida_maxima
	esta_muerto = false
	esta_recibiendo_danio = false
	en_escalera = false
	trepando = false
	ultimo_punto_seguro = global_position
	_tiene_punto_seguro = true
	set_physics_process(true)
	puede_moverse = not bloquear_al_inicio

	if anim != null and not anim.animation_finished.is_connected(_on_anim_finished):
		anim.animation_finished.connect(_on_anim_finished)

	vida_cantuna_cambiada.emit(vida_actual, vida_maxima)

func _physics_process(delta: float) -> void:
	var w_actual := Input.is_key_pressed(KEY_W)
	var salto_w := w_actual and not _w_presionada_antes
	_w_presionada_antes = w_actual

	if esta_muerto:
		velocity = Vector2.ZERO
		move_and_slide()
		return

	if reaparecer_al_caer and global_position.y > limite_caida_y:
		reaparecer_en_ultimo_punto()
		return

	if not puede_moverse:
		velocity = Vector2(0.0, 0.0 if trepando else velocity.y + (gravedad * delta if not is_on_floor() else 0.0))
		_reproducir_anim("quieto")
		move_and_slide()
		return

	var input_y := _obtener_eje_vertical()
	var direccion_x := Input.get_axis("ui_left", "ui_right")

	if en_escalera and abs(input_y) > 0.0:
		trepando = true

	if not en_escalera:
		trepando = false

	if trepando:
		velocity.y = input_y * velocidad_escalera
		velocity.x = direccion_x * (velocidad * 0.5)

		if anim != null and direccion_x != 0.0:
			anim.flip_h = direccion_x < 0.0

		if Input.is_action_just_pressed("ui_accept"):
			trepando = false
			velocity.y = fuerza_salto

		_actualizar_animaciones_escalera(input_y, direccion_x)
		move_and_slide()
		return

	if not is_on_floor():
		velocity.y += gravedad * delta
	else:
		if not trepando and abs(velocity.x) < 10.0:
			ultimo_punto_seguro = global_position
			_tiene_punto_seguro = true

	var quiere_saltar := Input.is_action_just_pressed("ui_accept") or Input.is_action_just_pressed("ui_up") or salto_w
	if quiere_saltar and is_on_floor():
		velocity.y = fuerza_salto
		var dir_salto := Input.get_axis("ui_left", "ui_right")
		if dir_salto != 0.0:
			velocity.x = dir_salto * (velocidad * 1.2)

	if direccion_x != 0.0:
		velocity.x = direccion_x * velocidad
		if anim != null:
			anim.flip_h = direccion_x < 0.0
	else:
		velocity.x = move_toward(velocity.x, 0.0, velocidad)

	_actualizar_animaciones(direccion_x)
	move_and_slide()

func _obtener_eje_vertical() -> float:
	var eje := Input.get_axis("ui_up", "ui_down")
	if eje != 0.0:
		return eje
	var arriba := 1.0 if Input.is_key_pressed(KEY_W) else 0.0
	var abajo := 1.0 if Input.is_key_pressed(KEY_S) else 0.0
	return abajo - arriba

func entrar_escalera() -> void:
	en_escalera = true

func salir_escalera() -> void:
	en_escalera = false
	trepando = false

func guardar_punto_seguro(nueva_pos: Vector2) -> void:
	ultimo_punto_seguro = nueva_pos
	_tiene_punto_seguro = true

func reaparecer_en_ultimo_punto() -> void:
	if esta_muerto:
		return
	velocity = Vector2.ZERO
	trepando = false
	en_escalera = false
	esta_recibiendo_danio = false
	_token_herido += 1

	if _tiene_punto_seguro:
		global_position = ultimo_punto_seguro

	if danio_por_caida > 0:
		recibir_danio(danio_por_caida)

	puede_moverse = not bloquear_al_inicio
	_reproducir_anim("quieto")

func _actualizar_animaciones_escalera(input_y: float, direccion_x: float) -> void:
	if esta_recibiendo_danio:
		return
	if abs(input_y) > 0.0 or abs(direccion_x) > 0.0:
		_reproducir_anim("escalar")
	else:
		if anim != null and anim.sprite_frames != null and anim.sprite_frames.has_animation("escalar"):
			if anim.animation != "escalar":
				anim.play("escalar")
			anim.pause()

func _actualizar_animaciones(direccion: float) -> void:
	if esta_recibiendo_danio or esta_muerto:
		return
	if not is_on_floor():
		if velocity.y > 0.0 and anim != null and anim.sprite_frames != null and anim.sprite_frames.has_animation("caer"):
			_reproducir_anim("caer")
		else:
			_reproducir_anim("saltar")
	elif direccion != 0.0:
		_reproducir_anim("correr")
	else:
		_reproducir_anim("quieto")

func _on_anim_finished() -> void:
	if anim != null and anim.animation == "daño":
		esta_recibiendo_danio = false

func recibir_danio(cantidad: int) -> void:
	if esta_muerto or cantidad <= 0:
		return
	vida_actual = max(0, vida_actual - cantidad)
	vida_cantuna_cambiada.emit(vida_actual, vida_maxima)

	if vida_actual <= 0:
		_morir()
		return

	esta_recibiendo_danio = true
	puede_moverse = true
	_token_herido += 1
	var token_actual := _token_herido

	if anim != null and anim.sprite_frames != null and anim.sprite_frames.has_animation("daño"):
		anim.play("daño")

	await get_tree().create_timer(duracion_herido).timeout
	if not esta_muerto and token_actual == _token_herido:
		esta_recibiendo_danio = false

func _morir() -> void:
	esta_muerto = true
	puede_moverse = false
	esta_recibiendo_danio = false
	trepando = false
	_reproducir_anim("muriendo")
	cantuna_derrotado.emit()

func _reproducir_anim(nombre: String) -> void:
	if anim == null or anim.sprite_frames == null:
		return
	if anim.sprite_frames.has_animation(nombre):
		if anim.animation != nombre or not anim.is_playing():
			anim.play(nombre)
	elif anim.sprite_frames.has_animation("quieto"):
		if anim.animation != "quieto" or not anim.is_playing():
			anim.play("quieto")

func desbloquear_movimiento() -> void:
	puede_moverse = true
	esta_recibiendo_danio = false

func bloquear_movimiento() -> void:
	puede_moverse = false

func _on_dialogo_pelea_dialogo_terminado() -> void:
	desbloquear_movimiento()
	_reproducir_anim("quieto")
