extends CharacterBody2D

signal eliminado(nodo)

@export var velocidad_patrulla: float = 85.0
@export var velocidad_acercamiento: float = 135.0
@export var rango_deteccion: float = 230.0
@export var margen_altura: float = 130.0
@export var distancia_parada: float = 32.0
@export var direccion_inicial: float = -1.0
@export var golpes_maximos: int = 2
@export var danio_contacto: int = 15
@export var tiempo_noqueo: float = 3.5
@export var cooldown_danio: float = 0.85

var gravedad: float = float(ProjectSettings.get_setting("physics/2d/default_gravity"))
var dir: float = -1.0
var golpes: int = 0
var noqueado: bool = false
var muerto: bool = false
var puede_danar: bool = true
var turno_noqueo: int = 0
var turno_danio: int = 0
var jugador: Node2D = null
var jugador_en_zona: bool = false

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var col_arriba: CollisionShape2D = $CollisionShape2D
@onready var col_abajo: CollisionShape2D = $CollisionShape2D2
@onready var zona_deteccion: Area2D = get_node_or_null("ZonaDeteccion")

func _ready() -> void:
	add_to_group("diablitos")
	dir = -1.0 if direccion_inicial < 0.0 else 1.0
	_voltear()
	_buscar_jugador()
	_conectar_zona()

	if sprite != null and not sprite.animation_finished.is_connected(_al_terminar_anim):
		sprite.animation_finished.connect(_al_terminar_anim)

func _conectar_zona() -> void:
	if zona_deteccion == null:
		return
	if not zona_deteccion.body_entered.is_connected(_al_entrar_zona):
		zona_deteccion.body_entered.connect(_al_entrar_zona)
	if not zona_deteccion.body_exited.is_connected(_al_salir_zona):
		zona_deteccion.body_exited.connect(_al_salir_zona)

func _al_entrar_zona(cuerpo: Node2D) -> void:
	if cuerpo == jugador or (cuerpo != null and cuerpo.is_in_group("jugador")):
		jugador_en_zona = true

func _al_salir_zona(cuerpo: Node2D) -> void:
	if cuerpo == jugador or (cuerpo != null and cuerpo.is_in_group("jugador")):
		jugador_en_zona = false

func _physics_process(delta: float) -> void:
	if muerto:
		velocity = Vector2.ZERO
		move_and_slide()
		return

	if not is_on_floor():
		velocity.y += gravedad * delta
	else:
		velocity.y = 0.0

	if noqueado:
		velocity.x = move_toward(velocity.x, 0.0, 500.0 * delta)
		move_and_slide()
		return

	if _jugador_esta_cerca() and jugador != null:
		var dif_x: float = jugador.global_position.x - global_position.x
		if absf(dif_x) > distancia_parada:
			dir = 1.0 if dif_x > 0.0 else -1.0
			_voltear()
			velocity.x = move_toward(velocity.x, dir * velocidad_acercamiento, 550.0 * delta)
			_poner_anim("caminar")
		else:
			if absf(dif_x) > 4.0:
				dir = 1.0 if dif_x > 0.0 else -1.0
				_voltear()
			velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
			_poner_anim("quieto")
	else:
		if is_on_wall():
			dir *= -1.0
			_voltear()
		velocity.x = move_toward(velocity.x, dir * velocidad_patrulla, 500.0 * delta)
		_poner_anim("caminar")

	move_and_slide()
	_revisar_colisiones()

func _jugador_esta_cerca() -> bool:
	if jugador == null or not is_instance_valid(jugador):
		_buscar_jugador()
		if jugador == null:
			return false

	if jugador_en_zona:
		return true

	var dif_x: float = absf(jugador.global_position.x - global_position.x)
	var dif_y: float = absf(jugador.global_position.y - global_position.y)
	return dif_x <= rango_deteccion and dif_y <= margen_altura

func _revisar_colisiones() -> void:
	for i in range(get_slide_collision_count()):
		var col := get_slide_collision(i)
		var otro := col.get_collider()
		if otro == null or not otro.has_method("recibir_danio"):
			continue

		var es_pisoton := false
		if otro is CharacterBody2D:
			var cayendo := (otro as CharacterBody2D).velocity.y > 0.0
			var arriba_del_diablito := (otro as Node2D).global_position.y < global_position.y - 10.0
			var normal_arriba := col.get_normal().y > 0.4
			es_pisoton = cayendo and (arriba_del_diablito or normal_arriba)

		if not es_pisoton and puede_danar:
			otro.recibir_danio(danio_contacto)
			_iniciar_cooldown_danio()

func _buscar_jugador() -> void:
	var grupo := get_tree().get_nodes_in_group("jugador")
	if grupo.size() > 0 and grupo[0] is Node2D:
		jugador = grupo[0]
	elif get_tree().current_scene != null:
		jugador = get_tree().current_scene.find_child("Cantuna", true, false) as Node2D

func noquear_momentaneamente(duracion: float = -1.0) -> void:
	if muerto:
		return
	var tiempo: float = duracion if duracion > 0.0 else tiempo_noqueo
	noqueado = true
	velocity.x = 0.0
	turno_noqueo += 1
	var mi_turno: int = turno_noqueo
	_poner_anim("noqueado")

	await get_tree().create_timer(tiempo).timeout
	if is_inside_tree() and not muerto and noqueado and mi_turno == turno_noqueo:
		noqueado = false
		_poner_anim("caminar")

func rematar_o_eliminar() -> void:
	if not noqueado or muerto:
		return
	noqueado = false
	turno_noqueo += 1
	golpes += 1

	if golpes >= golpes_maximos:
		muerto = true
		velocity = Vector2.ZERO
		if col_arriba != null:
			col_arriba.set_deferred("disabled", true)
		if col_abajo != null:
			col_abajo.set_deferred("disabled", true)
		eliminado.emit(self)
		if sprite != null and sprite.sprite_frames != null and sprite.sprite_frames.has_animation("morir"):
			_poner_anim("morir")
		else:
			queue_free()
	else:
		_poner_anim("caminar")

func _iniciar_cooldown_danio() -> void:
	puede_danar = false
	turno_danio += 1
	var mi_turno: int = turno_danio
	await get_tree().create_timer(cooldown_danio).timeout
	if is_inside_tree() and mi_turno == turno_danio:
		puede_danar = true

func _voltear() -> void:
	if sprite != null:
		sprite.flip_h = dir < 0.0

func _poner_anim(nombre: String) -> void:
	if sprite == null or sprite.sprite_frames == null:
		return
	if sprite.sprite_frames.has_animation(nombre):
		if sprite.animation != nombre or not sprite.is_playing():
			sprite.play(nombre)
	elif sprite.sprite_frames.has_animation("quieto"):
		if sprite.animation != "quieto" or not sprite.is_playing():
			sprite.play("quieto")

func _al_terminar_anim() -> void:
	if sprite != null and sprite.animation == "morir":
		queue_free()
