extends Area2D

@export_file("*.tscn") var escena_mundo_normal: String = ""
@export var escena_pantalla_carga: PackedScene
@export var tiempo_en_portal: float = 1.8
@export var solo_si_gano_pelea: bool = false
@export var hud_vida: Node

var _activado: bool = false
var _pelea_ganada: bool = true

func _ready() -> void:
	if solo_si_gano_pelea:
		_pelea_ganada = false
		if hud_vida != null and hud_vida.has_signal("escape_del_infierno_iniciado"):
			if not hud_vida.escape_del_infierno_iniciado.is_connected(_marcar_pelea_ganada):
				hud_vida.escape_del_infierno_iniciado.connect(_marcar_pelea_ganada)
		elif hud_vida != null and hud_vida.get("diablo") != null and hud_vida.diablo.has_signal("diablo_derrotado"):
			if not hud_vida.diablo.diablo_derrotado.is_connected(_marcar_pelea_ganada):
				hud_vida.diablo.diablo_derrotado.connect(_marcar_pelea_ganada)

	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)

func _marcar_pelea_ganada() -> void:
	_pelea_ganada = true

func _on_body_entered(body: Node) -> void:
	if _activado or not _pelea_ganada:
		return
	if body.name != "Cantuna" and not body.is_in_group("jugador"):
		return

	_activado = true
	_viajar_al_mundo_normal(body)

func _viajar_al_mundo_normal(jugador: Node) -> void:
	if "puede_moverse" in jugador:
		jugador.puede_moverse = false
	if jugador is CharacterBody2D:
		(jugador as CharacterBody2D).velocity = Vector2.ZERO

	var pantalla: Node = null
	if escena_pantalla_carga != null:
		pantalla = escena_pantalla_carga.instantiate()
		get_tree().root.add_child(pantalla)

	if tiempo_en_portal > 0.0:
		await get_tree().create_timer(tiempo_en_portal).timeout

	if pantalla != null and is_instance_valid(pantalla):
		if pantalla.has_method("programar_cierre_tras_cambio"):
			pantalla.call("programar_cierre_tras_cambio")

	if escena_mundo_normal != "":
		get_tree().change_scene_to_file(escena_mundo_normal)
