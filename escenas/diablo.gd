extends CharacterBody2D

signal vida_cambiada(vida_actual: int, vida_maxima: int)
signal vulnerable_cambiado(es_vulnerable: bool)
signal diablo_derrotado

enum Estado {
	DIALOGO,
	ATACANDO,
	ESPERANDO,
	HERIDO,
	MURIENDO
}

@export var escena_diablito: PackedScene
@export var cantuna: Node2D
@export var vida_maxima: int = 100
@export var danio_por_golpe: int = 10
@export var cantidad_diablitos: int = 2
@export var intervalo_entre_diablitos: float = 0.65
@export var tiempo_esperando: float = 4.0
@export var tiempo_respaldo_muerte: float = 1.2
@export var punto_spawn: Marker2D
@export var invertir_mirada: bool = false
@export var sprite_mira_izquierda_por_defecto: bool = true

var estado: Estado = Estado.DIALOGO
var vida_actual: int = 0
var esta_muerto: bool = false
var _ciclo_activo: bool = false
var _cantuna_ya_golpeo_en_espera: bool = false
var _muerte_finalizada: bool = false

@onready var anim: AnimatedSprite2D = $AnimatedSprite2D
@onready var audio_ataque: AudioStreamPlayer = get_node_or_null("AudioAtaque") as AudioStreamPlayer
@onready var audio_muerte: AudioStreamPlayer = get_node_or_null("AudioMuerte") as AudioStreamPlayer

func _ready() -> void:
	if vida_maxima <= 0:
		vida_maxima = 100
	vida_actual = vida_maxima
	esta_muerto = false
	_muerte_finalizada = false
	estado = Estado.DIALOGO

	if anim != null and not anim.animation_finished.is_connected(_on_anim_finished):
		anim.animation_finished.connect(_on_anim_finished)

	_actualizar_mirada()
	_reproducir_anim_segura("quieto")
	vida_cambiada.emit(vida_actual, vida_maxima)
	vulnerable_cambiado.emit(false)

func _physics_process(_delta: float) -> void:
	_actualizar_mirada()

func _actualizar_mirada() -> void:
	if anim == null or cantuna == null or esta_muerto:
		return

	var cantuna_a_la_izquierda: bool = cantuna.global_position.x < global_position.x
	var debe_mirar_izquierda: bool = cantuna_a_la_izquierda

	var flip: bool = not debe_mirar_izquierda if sprite_mira_izquierda_por_defecto else debe_mirar_izquierda
	if invertir_mirada:
		flip = not flip

	anim.flip_h = flip

func iniciar_pelea() -> void:
	if esta_muerto or _ciclo_activo:
		return
	_ciclo_activo = true
	_iniciar_ataque()

func esta_vulnerable() -> bool:
	return estado == Estado.ESPERANDO and not esta_muerto and not _cantuna_ya_golpeo_en_espera

func recibir_golpe_de_cantuna(cantidad: int = -1) -> void:
	if esta_muerto or estado != Estado.ESPERANDO or _cantuna_ya_golpeo_en_espera:
		return

	_cantuna_ya_golpeo_en_espera = true
	var golpe: int = danio_por_golpe if cantidad <= 0 else cantidad
	vida_actual = maxi(0, vida_actual - golpe)
	vida_cambiada.emit(vida_actual, vida_maxima)
	vulnerable_cambiado.emit(false)
	print("Diablo recibió golpe de Cantuña -> daño:", golpe, " | vida_actual:", vida_actual)

	if vida_actual <= 0:
		_morir()
		return

	estado = Estado.HERIDO
	_reproducir_anim_segura("herido")

func _iniciar_ataque() -> void:
	if esta_muerto:
		return
	estado = Estado.ATACANDO
	_cantuna_ya_golpeo_en_espera = false
	vulnerable_cambiado.emit(false)
	_reproducir_audio(audio_ataque)
	_actualizar_mirada()
	_reproducir_anim_segura("atacando")
	_invocar_diablitos()

func _invocar_diablitos() -> void:
	if escena_diablito == null or esta_muerto:
		return

	var total_spawn: int = maxi(1, cantidad_diablitos)
	for i in range(total_spawn):
		if esta_muerto or estado != Estado.ATACANDO:
			return
		_spawnear_un_diablito()
		if i < total_spawn - 1:
			await get_tree().create_timer(intervalo_entre_diablitos).timeout

func _spawnear_un_diablito() -> void:
	if escena_diablito == null or esta_muerto:
		return

	var diablito: Node = escena_diablito.instantiate()
	var origen: Vector2 = punto_spawn.global_position if punto_spawn != null else global_position

	var dir_x: float = -1.0
	if cantuna != null:
		dir_x = -1.0 if cantuna.global_position.x < origen.x else 1.0

	if diablito.has_method("configurar_direccion"):
		diablito.call("configurar_direccion", dir_x)
	elif diablito.has_method("configurar_objetivo"):
		diablito.call("configurar_objetivo", cantuna, dir_x)

	diablito.add_to_group("diablitos")

	var padre: Node = get_parent() if get_parent() != null else self
	padre.add_child(diablito)

	if diablito is Node2D:
		(diablito as Node2D).global_position = origen

func _entrar_en_espera() -> void:
	if esta_muerto:
		return
	estado = Estado.ESPERANDO
	_cantuna_ya_golpeo_en_espera = false
	vulnerable_cambiado.emit(true)
	_actualizar_mirada()
	_reproducir_anim_segura("esperando")

	await get_tree().create_timer(tiempo_esperando).timeout

	if esta_muerto or estado != Estado.ESPERANDO:
		return

	vulnerable_cambiado.emit(false)
	_iniciar_ataque()

func _morir() -> void:
	if esta_muerto:
		return
	esta_muerto = true
	_ciclo_activo = false
	estado = Estado.MURIENDO
	vulnerable_cambiado.emit(false)
	_reproducir_audio(audio_muerte)
	_reproducir_anim_segura("muriendo")

	await get_tree().create_timer(tiempo_respaldo_muerte).timeout
	if is_inside_tree() and esta_muerto:
		_finalizar_muerte()

func _finalizar_muerte() -> void:
	if _muerte_finalizada or not is_inside_tree():
		return
	_muerte_finalizada = true
	get_tree().call_group("diablitos", "queue_free")
	diablo_derrotado.emit()
	queue_free()

func _reproducir_audio(reproductor: AudioStreamPlayer) -> void:
	if reproductor != null and reproductor.stream != null:
		reproductor.play()

func _on_anim_finished() -> void:
	if anim == null:
		return

	if anim.animation == "atacando" and estado == Estado.ATACANDO and not esta_muerto:
		_entrar_en_espera()
	elif anim.animation == "herido" and estado == Estado.HERIDO and not esta_muerto:
		_iniciar_ataque()
	elif anim.animation == "muriendo" and esta_muerto:
		_finalizar_muerte()

func _reproducir_anim_segura(nombre_anim: String) -> void:
	if anim == null or anim.sprite_frames == null:
		return
	if anim.sprite_frames.has_animation(nombre_anim):
		anim.play(nombre_anim)
	elif anim.sprite_frames.has_animation("quieto"):
		anim.play("quieto")

func _on_dialogo_pelea_dialogo_terminado() -> void:
	if not esta_muerto:
		iniciar_pelea()
