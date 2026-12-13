extends Node2D

signal cantuna_entro_al_obby

@export var hud_vida: Node
@export var diablo: Node
@export var abrir_al_derrotar_diablo: bool = true
@onready var zona_cruce: Area2D = get_node_or_null("ZonaCruceObby") as Area2D
@onready var colision_muro: CollisionShape2D = $MuroInvisible/ColisionMuro


var _paso_abierto: bool = false

func _ready() -> void:
	_cerrar_paso()

	if zona_cruce != null and not zona_cruce.body_entered.is_connected(_on_zona_cruce_body_entered):
		zona_cruce.body_entered.connect(_on_zona_cruce_body_entered)

	# Conecta tanto a la señal de escape del HUD como a la derrota del Diablo por seguridad
	if abrir_al_derrotar_diablo:
		if hud_vida != null and hud_vida.has_signal("escape_del_infierno_iniciado"):
			if not hud_vida.escape_del_infierno_iniciado.is_connected(abrir_paso):
				hud_vida.escape_del_infierno_iniciado.connect(abrir_paso)

		if diablo != null and diablo.has_signal("diablo_derrotado"):
			if not diablo.diablo_derrotado.is_connected(abrir_paso):
				diablo.diablo_derrotado.connect(abrir_paso)

func _cerrar_paso() -> void:
	_paso_abierto = false
	if colision_muro != null:
		colision_muro.set_deferred("disabled", false)

func abrir_paso() -> void:
	if _paso_abierto:
		return
	_paso_abierto = true
	if colision_muro != null:
		colision_muro.set_deferred("disabled", true)
	print("¡Barrera del mini obby abierta!")

func _on_zona_cruce_body_entered(body: Node) -> void:
	if not _paso_abierto:
		return
	if body.name == "Cantuna" or body.is_in_group("jugador"):
		cantuna_entro_al_obby.emit()
		print("Cantuña cruzó hacia el mini obby")
