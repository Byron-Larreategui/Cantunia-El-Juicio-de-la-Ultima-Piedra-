extends CanvasLayer

signal escape_del_infierno_iniciado

@export var cantuna: Node
@export var diablo: Node
@export var duracion_mensaje_victoria: float = 3.0

@onready var barra_cantuna: ProgressBar = $BarraVidaCantuna
@onready var barra_diablo: ProgressBar = $BarraVidaDiablo
@onready var label_atacar_ahora: Label = $LabelAtacarAhora

@onready var panel_derrota: Control = $PanelDerrota
@onready var label_derrota: Label = $PanelDerrota/LabelDerrota
@onready var boton_reintentar: Button = $PanelDerrota/BotonReintentar

@onready var panel_victoria: Control = $PanelVictoria
@onready var label_victoria: Label = $PanelVictoria/LabelVictoria

func _ready() -> void:
	if label_atacar_ahora != null:
		label_atacar_ahora.visible = false

	if panel_derrota != null:
		panel_derrota.visible = false

	if panel_victoria != null:
		panel_victoria.visible = false

	if label_derrota != null:
		label_derrota.text = "El diablo ganó, ahora el alma de Cantuña le pertenece"

	if label_victoria != null:
		label_victoria.text = "Ganaste! ahora escapa del infierno y vuelve al mundo"

	if boton_reintentar != null and not boton_reintentar.pressed.is_connected(_on_boton_reintentar_pressed):
		boton_reintentar.pressed.connect(_on_boton_reintentar_pressed)

	if cantuna != null:
		if cantuna.has_signal("vida_cantuna_cambiada"):
			if not cantuna.vida_cantuna_cambiada.is_connected(_on_vida_cantuna_cambiada):
				cantuna.vida_cantuna_cambiada.connect(_on_vida_cantuna_cambiada)
		if "vida_maxima" in cantuna and "vida_actual" in cantuna:
			_on_vida_cantuna_cambiada(int(cantuna.vida_actual), int(cantuna.vida_maxima))

		if cantuna.has_signal("cantuna_derrotado"):
			if not cantuna.cantuna_derrotado.is_connected(_on_cantuna_derrotado):
				cantuna.cantuna_derrotado.connect(_on_cantuna_derrotado)

	if diablo != null:
		if diablo.has_signal("vida_cambiada"):
			if not diablo.vida_cambiada.is_connected(_on_vida_diablo_cambiada):
				diablo.vida_cambiada.connect(_on_vida_diablo_cambiada)
		if "vida_maxima" in diablo and "vida_actual" in diablo:
			_on_vida_diablo_cambiada(int(diablo.vida_actual), int(diablo.vida_maxima))

		if diablo.has_signal("vulnerable_cambiado"):
			if not diablo.vulnerable_cambiado.is_connected(_on_vulnerable_cambiado):
				diablo.vulnerable_cambiado.connect(_on_vulnerable_cambiado)
			if diablo.has_method("esta_vulnerable"):
				_on_vulnerable_cambiado(bool(diablo.call("esta_vulnerable")))

		if diablo.has_signal("diablo_derrotado"):
			if not diablo.diablo_derrotado.is_connected(_on_diablo_derrotado):
				diablo.diablo_derrotado.connect(_on_diablo_derrotado)

func _on_vida_cantuna_cambiada(vida_actual: int, vida_maxima: int) -> void:
	if barra_cantuna == null:
		return
	barra_cantuna.max_value = max(1, vida_maxima)
	barra_cantuna.value = clamp(vida_actual, 0, vida_maxima)

func _on_vida_diablo_cambiada(vida_actual: int, vida_maxima: int) -> void:
	if barra_diablo == null:
		return
	barra_diablo.max_value = max(1, vida_maxima)
	barra_diablo.value = clamp(vida_actual, 0, vida_maxima)

func _on_vulnerable_cambiado(es_vulnerable: bool) -> void:
	if label_atacar_ahora != null:
		label_atacar_ahora.visible = es_vulnerable

func _on_cantuna_derrotado() -> void:
	if label_atacar_ahora != null:
		label_atacar_ahora.visible = false
	if panel_victoria != null:
		panel_victoria.visible = false
	if panel_derrota != null:
		panel_derrota.visible = true

func _on_diablo_derrotado() -> void:
	if label_atacar_ahora != null:
		label_atacar_ahora.visible = false
	if panel_derrota != null:
		panel_derrota.visible = false
	if panel_victoria != null:
		panel_victoria.visible = true

	await get_tree().create_timer(duracion_mensaje_victoria).timeout

	if panel_victoria != null:
		panel_victoria.visible = false

	escape_del_infierno_iniciado.emit()

func _on_boton_reintentar_pressed() -> void:
	get_tree().reload_current_scene()
