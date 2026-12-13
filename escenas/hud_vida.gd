extends CanvasLayer

signal escape_del_infierno_iniciado

@export var cantuna: Node
@export var diablo: Node
@export var duracion_mensaje_victoria: float = 3.0
@export var retraso_pregunta_reintentar: float = 1.0

@onready var barra_cantuna: ProgressBar = $BarraVidaCantuna
@onready var text_cantuna: Control = $BarraVidaCantuna/textCantuna
@onready var barra_diablo: ProgressBar = $BarraVidaDiablo
@onready var text_diablo: Control = $BarraVidaDiablo/textDiablo
@onready var label_atacar_ahora: Label = $LabelAtacarAhora

@onready var panel_derrota: Control = $PanelDerrota
@onready var label_derrota: Label = $PanelDerrota/Label

@onready var panel_victoria: Control = $PanelVictoria
@onready var label_victoria: Label = $PanelVictoria/LabelVictoria

var _boton_reintentar: Button = null

func _ready() -> void:
	if label_atacar_ahora != null:
		label_atacar_ahora.visible = false

	if panel_derrota != null:
		panel_derrota.visible = false
		_configurar_boton_reintentar()

	if panel_victoria != null:
		panel_victoria.visible = false

	if label_derrota != null:
		label_derrota.text = "El diablo ganó, ahora el alma de Cantuña le pertenece"

	if label_victoria != null:
		label_victoria.text = "Ganaste! ahora escapa del infierno y vuelve al mundo"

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

func _configurar_boton_reintentar() -> void:
	if panel_derrota == null:
		return

	var existente := panel_derrota.get_node_or_null("BotonReintentar") as Button
	if existente != null:
		_boton_reintentar = existente
	else:
		_boton_reintentar = Button.new()
		_boton_reintentar.name = "BotonReintentar"
		_boton_reintentar.text = "¿Deseas reintentar el nivel?"
		_boton_reintentar.position = Vector2(20, 90)
		panel_derrota.add_child(_boton_reintentar)

	_boton_reintentar.text = "¿Deseas reintentar el nivel?"
	_boton_reintentar.visible = false
	if not _boton_reintentar.pressed.is_connected(_on_boton_reintentar_pressed):
		_boton_reintentar.pressed.connect(_on_boton_reintentar_pressed)

func _ocultar_elementos_pelea() -> void:
	if barra_cantuna != null:
		barra_cantuna.visible = false
	if text_cantuna != null:
		text_cantuna.visible = false
	if barra_diablo != null:
		barra_diablo.visible = false
	if text_diablo != null:
		text_diablo.visible = false
	if label_atacar_ahora != null:
		label_atacar_ahora.visible = false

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
	_ocultar_elementos_pelea()
	if panel_victoria != null:
		panel_victoria.visible = false
	if _boton_reintentar != null:
		_boton_reintentar.visible = false
	if panel_derrota != null:
		panel_derrota.visible = true

	await get_tree().create_timer(retraso_pregunta_reintentar).timeout

	if panel_derrota != null and panel_derrota.visible and _boton_reintentar != null:
		_boton_reintentar.visible = true

func _on_diablo_derrotado() -> void:
	_ocultar_elementos_pelea()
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
