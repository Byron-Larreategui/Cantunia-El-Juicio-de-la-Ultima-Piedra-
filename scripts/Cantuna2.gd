extends CharacterBody2D

signal vida_cantuna_cambiada(vida_actual: int, vida_maxima: int)
signal cantuna_derrotado
signal diablito_noqueado(diablito)
signal diablito_eliminado(diablito)
signal llego_a_zona_victoria(zona)

@export var velocidad: float = 300.0
@export var velocidad_escalera: float = 180.0
@export var fuerza_salto: float = -680.0
@export var vida_maxima: int = 100
@export var bloquear_al_inicio: bool = false
@export var duracion_herido: float = 0.25

# Combate contra los diablitos en el Nivel 2
@export var habilitar_combate_diablitos: bool = true
@export var rebote_pisoton: float = -420.0
@export var duracion_noqueo: float = 3.5
@export var alcance_golpe_sin_area: float = 220.0
@export var duracion_golpe: float = 0.25

# Reaparición al caer
@export var reaparecer_al_caer: bool = true
@export var limite_caida_y: float = 1200.0
@export var danio_por_caida: int = 0

var gravedad: float = float(ProjectSettings.get_setting("physics/2d/default_gravity"))
var vida_actual: int = 100
var puede_moverse: bool = true
var esta_recibiendo_danio: bool = false
var esta_muerto: bool = false
var esta_atacando: bool = false
var en_escalera: bool = false
var trepando: bool = false
var ultimo_punto_seguro: Vector2 = Vector2.ZERO
var _tiene_punto_seguro: bool = false
var _token_herido: int = 0
var _token_ataque: int = 0
var _w_anterior: bool = false
var _x_anterior: bool = false

@onready var anim: AnimatedSprite2D = $AnimatedSprite2D
@onready var animacion: AnimatedSprite2D = $AnimatedSprite2D
@onready var area_golpe: Area2D = get_node_or_null("AreaGolpe")

func _ready() -> void:
	add_to_group("jugador")
	vida_actual = vida_maxima
	esta_muerto = false
	esta_recibiendo_danio = false
	esta_atacando = false
	en_escalera = false
	trepando = false
	ultimo_punto_seguro = global_position
	_tiene_punto_seguro = true
	set_physics_process(true)
	puede_moverse = not bloquear_al_inicio

	if anim != null and not anim.animation_finished.is_connected(_on_anim_finished):
		anim.animation_finished.connect(_on_anim_finished)

	vida_cantuna_cambiada.emit(vida_actual, vida_maxima)

func _unhandled_input(event: InputEvent) -> void:
	if not habilitar_combate_diablitos or esta_muerto or esta_recibiendo_danio or esta_atacando or not puede_moverse:
		return
	if event is InputEventMouseButton:
		var ev_mouse: InputEventMouseButton = event
		if ev_mouse.pressed and ev_mouse.button_index == MOUSE_BUTTON_LEFT:
			_ejecutar_golpe_izquierdo()

func _physics_process(delta: float) -> void:
	var w_actual: bool = Input.is_key_pressed(KEY_W)
	var w_recien_presionada: bool = w_actual and not _w_anterior
	_w_anterior = w_actual

	var x_actual: bool = Input.is_key_pressed(KEY_X)
	var x_recien_presionada: bool = x_actual and not _x_anterior
	_x_anterior = x_actual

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

	if habilitar_combate_diablitos and not esta_recibiendo_danio and not esta_atacando and x_recien_presionada:
		_ejecutar_golpe_izquierdo()

	var input_y: float = _obtener_eje_vertical()
	var direccion_x: float = Input.get_axis("ui_left", "ui_right")

	if en_escalera and abs(input_y) > 0.0:
		trepando = true

	if not en_escalera:
		trepando = false

	if trepando:
		velocity.y = input_y * velocidad_escalera
		velocity.x = direccion_x * (velocidad * 0.5)

		if anim != null and direccion_x != 0.0:
			_girar_vista(direccion_x < 0.0)

		if Input.is_action_just_pressed("ui_accept"):
			trepando = false
			velocity.y = fuerza_salto

		_actualizar_animaciones_escalera(input_y, direccion_x)
		move_and_slide()
		_revisar_pisoton_diablitos()
		return

	if not is_on_floor():
		velocity.y += gravedad * delta
	else:
		if not trepando and abs(velocity.x) < 10.0:
			ultimo_punto_seguro = global_position
			_tiene_punto_seguro = true

	var quiere_saltar: bool = Input.is_action_just_pressed("ui_accept") or Input.is_action_just_pressed("ui_up") or w_recien_presionada
	if quiere_saltar and is_on_floor():
		velocity.y = fuerza_salto
		var dir_salto: float = Input.get_axis("ui_left", "ui_right")
		if dir_salto != 0.0:
			velocity.x = dir_salto * (velocidad * 1.2)

	if direccion_x != 0.0:
		velocity.x = direccion_x * velocidad
		_girar_vista(direccion_x < 0.0)
	else:
		velocity.x = move_toward(velocity.x, 0.0, velocidad)

	_actualizar_animaciones(direccion_x)
	move_and_slide()
	_revisar_pisoton_diablitos()

func _girar_vista(mirando_izq: bool) -> void:
	if anim != null:
		anim.flip_h = mirando_izq
	if area_golpe != null:
		area_golpe.scale.x = -1.0 if mirando_izq else 1.0

func _revisar_pisoton_diablitos() -> void:
	if not habilitar_combate_diablitos:
		return

	for i in range(get_slide_collision_count()):
		var col: KinematicCollision2D = get_slide_collision(i)
		var diablito: Node = _resolver_diablito(col.get_collider())
		if diablito == null:
			continue

		var cayendo_encima: bool = velocity.y > 0.0 and col.get_normal().y < -0.4
		if cayendo_encima and diablito.has_method("noquear_momentaneamente"):
			var ya_noqueado: bool = bool(diablito.get("noqueado")) if "noqueado" in diablito else false
			var ya_muerto: bool = bool(diablito.get("muerto")) if "muerto" in diablito else false
			if not ya_noqueado and not ya_muerto:
				diablito.noquear_momentaneamente(duracion_noqueo)
				velocity.y = rebote_pisoton
				diablito_noqueado.emit(diablito)
				return

func _ejecutar_golpe_izquierdo() -> void:
	esta_atacando = true
	_token_ataque += 1
	var token_actual: int = _token_ataque
	_reproducir_anim_ataque()

	var cercanos: Array[Node] = _obtener_diablitos_cercanos()
	var lista_anims: PackedStringArray = PackedStringArray()
	if anim != null and anim.sprite_frames != null:
		lista_anims = anim.sprite_frames.get_animation_names()
	print("ATAQUE X | Diablitos cerca: ", cercanos.size(), " | Anims: ", lista_anims)

	for diablito in cercanos:
		if not is_instance_valid(diablito):
			continue
		var ya_noqueado: bool = bool(diablito.get("noqueado")) if "noqueado" in diablito else false
		var ya_muerto: bool = bool(diablito.get("muerto")) if "muerto" in diablito else false
		if ya_muerto:
			continue
		if not ya_noqueado and diablito.has_method("noquear_momentaneamente"):
			diablito.noquear_momentaneamente(duracion_noqueo)
			diablito_noqueado.emit(diablito)
		elif diablito.has_method("rematar_o_eliminar"):
			var golpes_antes: int = int(diablito.get("golpes")) if "golpes" in diablito else 0
			var max_golpes: int = int(diablito.get("golpes_maximos")) if "golpes_maximos" in diablito else 2
			diablito.rematar_o_eliminar()
			if golpes_antes + 1 >= max_golpes:
				diablito_eliminado.emit(diablito)
		elif diablito.has_method("recibir_danio"):
			diablito.recibir_danio(50)

	await get_tree().create_timer(duracion_golpe).timeout
	if token_actual == _token_ataque:
		esta_atacando = false

func _reproducir_anim_ataque() -> void:
	if anim == null or anim.sprite_frames == null:
		return
	for nombre in ["golpear", "atacar", "ataque", "pegar", "attack", "antorcha"]:
		if anim.sprite_frames.has_animation(nombre):
			anim.play(nombre)
			return
	for nombre_anim in anim.sprite_frames.get_animation_names():
		var lower: String = String(nombre_anim).to_lower()
		if lower.contains("atac") or lower.contains("golp") or lower.contains("peg"):
			anim.play(nombre_anim)
			return

func _obtener_diablitos_cercanos() -> Array[Node]:
	var encontrados: Array[Node] = []
	var alcance_efectivo: float = maxf(alcance_golpe_sin_area, 220.0)

	if area_golpe != null:
		for body in area_golpe.get_overlapping_bodies():
			var d: Node = _resolver_diablito(body)
			if d != null and not encontrados.has(d):
				encontrados.append(d)
		for area in area_golpe.get_overlapping_areas():
			var d: Node = _resolver_diablito(area)
			if d != null and not encontrados.has(d):
				encontrados.append(d)

	for nodo in get_tree().get_nodes_in_group("diablitos"):
		if nodo is Node2D and is_instance_valid(nodo):
			if global_position.distance_to((nodo as Node2D).global_position) <= alcance_efectivo:
				if not encontrados.has(nodo):
					encontrados.append(nodo)

	if get_parent() != null:
		for hijo in get_parent().get_children():
			if hijo != self and hijo is Node2D and is_instance_valid(hijo):
				var es_diablito: bool = hijo.is_in_group("diablitos") or hijo.has_method("noquear_momentaneamente") or hijo.has_method("rematar_o_eliminar") or hijo.name.to_lower().contains("diablito")
				if es_diablito and global_position.distance_to((hijo as Node2D).global_position) <= alcance_efectivo:
					if not encontrados.has(hijo):
						encontrados.append(hijo)

	return encontrados

func _resolver_diablito(obj: Object) -> Node:
	if obj == null or not (obj is Node):
		return null
	var actual: Node = obj as Node
	while actual != null:
		if actual.is_in_group("diablitos") or actual.has_method("noquear_momentaneamente"):
			return actual
		actual = actual.get_parent()
	return null

func entrar_zona_victoria(zona: Node = null) -> void:
	if esta_muerto:
		return
	llego_a_zona_victoria.emit(zona)

func _obtener_eje_vertical() -> float:
	var eje: float = Input.get_axis("ui_up", "ui_down")
	if eje != 0.0:
		return eje
	var arriba: float = 1.0 if Input.is_key_pressed(KEY_W) else 0.0
	var abajo: float = 1.0 if Input.is_key_pressed(KEY_S) else 0.0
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
	esta_atacando = false
	_token_herido += 1

	if _tiene_punto_seguro:
		global_position = ultimo_punto_seguro

	if danio_por_caida > 0:
		recibir_danio(danio_por_caida)

	puede_moverse = not bloquear_al_inicio
	_reproducir_anim("quieto")

func _actualizar_animaciones_escalera(input_y: float, direccion_x: float) -> void:
	if esta_recibiendo_danio or esta_atacando:
		return
	if abs(input_y) > 0.0 or abs(direccion_x) > 0.0:
		_reproducir_anim("escalar")
	elif anim != null and anim.sprite_frames != null and anim.sprite_frames.has_animation("escalar"):
		if anim.animation != "escalar":
			anim.play("escalar")
		anim.pause()

func _actualizar_animaciones(direccion: float) -> void:
	if esta_recibiendo_danio or esta_muerto or esta_atacando:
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
	if anim == null:
		return
	var anim_actual: String = String(anim.animation).to_lower()
	if anim_actual == "daño" or anim_actual == "dano":
		esta_recibiendo_danio = false
	elif anim_actual.contains("golp") or anim_actual.contains("atac") or anim_actual.contains("peg") or anim_actual == "attack":
		esta_atacando = false

func recibir_danio(cantidad: int) -> void:
	if esta_muerto or cantidad <= 0:
		return
	vida_actual = max(0, vida_actual - cantidad)
	vida_cantuna_cambiada.emit(vida_actual, vida_maxima)

	if vida_actual <= 0:
		_morir()
		return

	esta_recibiendo_danio = true
	esta_atacando = false
	puede_moverse = true
	_token_herido += 1
	var token_actual: int = _token_herido

	if anim != null and anim.sprite_frames != null and anim.sprite_frames.has_animation("daño"):
		anim.play("daño")

	await get_tree().create_timer(duracion_herido).timeout
	if not esta_muerto and token_actual == _token_herido:
		esta_recibiendo_danio = false

func _morir() -> void:
	esta_muerto = true
	puede_moverse = false
	esta_recibiendo_danio = false
	esta_atacando = false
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
