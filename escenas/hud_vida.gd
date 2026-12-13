extends CanvasLayer

@export var cantuna_path: NodePath
@export var diablo_path: NodePath
@export var escena_nivel3: String = "res://escenas/Nivel3.tscn"
@export var escena_siguiente: String = "res://escenas/MundoNormal.tscn"
@export var duracion_victoria: float = 3.0
@export var duracion_desvanecer_victoria: float = 0.8

@onready var barra_cantuna: ProgressBar = get_node_or_null("BarraVidaCantuna") as ProgressBar
@onready var text_cantuna: Label = get_node_or_null("BarraVidaCantuna/textCantuna") as Label

@onready var barra_diablo: ProgressBar = get_node_or_null("BarraVidaDiablo") as ProgressBar
@onready var text_diablo: Label = get_node_or_null("BarraVidaDiablo/textDiablo") as Label

@onready var cartel_atacar_ahora: TextureRect = get_node_or_null("LabelAtacarAhora") as TextureRect
@onready var panel_derrota: CanvasItem = get_node_or_null("PanelDerrota") as CanvasItem
@onready var cartel_derrota: TextureRect = get_node_or_null("PanelDerrota/Label") as TextureRect
@onready var boton_reintentar: BaseButton = get_node_or_null("PanelDerrota/BotonReintentar") as BaseButton

@onready var panel_victoria: CanvasItem = get_node_or_null("PanelVictoria") as CanvasItem
@onready var cartel_victoria: TextureRect = get_node_or_null("PanelVictoria/LabelVictoria") as TextureRect

var _cantuna: Node = null
var _diablo: Node = null
var _tween_victoria: Tween = null
var _victoria_mostrada: bool = false

func _ready() -> void:
	if cartel_atacar_ahora != null:
		cartel_atacar_ahora.visible = false
	if panel_derrota != null:
		panel_derrota.visible = false
	if cartel_derrota != null:
		cartel_derrota.visible = true
	if panel_victoria != null:
		panel_victoria.visible = false
		panel_victoria.modulate.a = 1.0
	if cartel_victoria != null:
		cartel_victoria.visible = true
		cartel_victoria.modulate.a = 1.0

	if boton_reintentar != null and not boton_reintentar.pressed.is_connected(_on_boton_reintentar_pressed):
		boton_reintentar.pressed.connect(_on_boton_reintentar_pressed)

	_conectar_personajes()

func _conectar_personajes() -> void:
	_cantuna = get_node_or_null(cantuna_path) if not cantuna_path.is_empty() else get_parent().get_node_or_null("Cantuna")
	_diablo = get_node_or_null(diablo_path) if not diablo_path.is_empty() else get_parent().get_node_or_null("Diablo")

	if _cantuna != null:
		if _cantuna.has_signal("vida_cantuna_cambiada") and not _cantuna.vida_cantuna_cambiada.is_connected(_on_vida_cantuna_cambiada):
			_cantuna.vida_cantuna_cambiada.connect(_on_vida_cantuna_cambiada)
		if _cantuna.has_signal("cantuna_derrotado") and not _cantuna.cantuna_derrotado.is_connected(_on_cantuna_derrotado):
			_cantuna.cantuna_derrotado.connect(_on_cantuna_derrotado)

		var vida_c: int = int(_cantuna.get("vida_actual")) if _cantuna.get("vida_actual") != null else 100
		var max_c: int = int(_cantuna.get("vida_maxima")) if _cantuna.get("vida_maxima") != null else 100
		_on_vida_cantuna_cambiada(vida_c, max_c)

	if _diablo != null:
		if _diablo.has_signal("vida_cambiada") and not _diablo.vida_cambiada.is_connected(_on_vida_diablo_cambiada):
			_diablo.vida_cambiada.connect(_on_vida_diablo_cambiada)
		if _diablo.has_signal("vulnerable_cambiado") and not _diablo.vulnerable_cambiado.is_connected(_on_vulnerable_cambiado):
			_diablo.vulnerable_cambiado.connect(_on_vulnerable_cambiado)
		if _diablo.has_signal("diablo_derrotado") and not _diablo.diablo_derrotado.is_connected(_on_diablo_derrotado):
			_diablo.diablo_derrotado.connect(_on_diablo_derrotado)

		var vida_d: int = int(_diablo.get("vida_actual")) if _diablo.get("vida_actual") != null else 100
		var max_d: int = int(_diablo.get("vida_maxima")) if _diablo.get("vida_maxima") != null else 100
		_on_vida_diablo_cambiada(vida_d, max_d)

func _on_vida_cantuna_cambiada(vida_actual: int, vida_maxima: int) -> void:
	if barra_cantuna != null:
		barra_cantuna.max_value = max(1, vida_maxima)
		barra_cantuna.value = clampi(vida_actual, 0, vida_maxima)
	if text_cantuna != null:
		text_cantuna.text = "%d / %d" % [vida_actual, vida_maxima]

func _on_vida_diablo_cambiada(vida_actual: int, vida_maxima: int) -> void:
	if barra_diablo != null:
		barra_diablo.max_value = max(1, vida_maxima)
		barra_diablo.value = clampi(vida_actual, 0, vida_maxima)
	if text_diablo != null:
		text_diablo.text = "%d / %d" % [vida_actual, vida_maxima]

func _on_vulnerable_cambiado(es_vulnerable: bool) -> void:
	if cartel_atacar_ahora != null:
		cartel_atacar_ahora.visible = es_vulnerable

func _on_cantuna_derrotado() -> void:
	if cartel_atacar_ahora != null:
		cartel_atacar_ahora.visible = false
	if panel_victoria != null:
		panel_victoria.visible = false
	if panel_derrota != null:
		panel_derrota.visible = true
	if cartel_derrota != null:
		cartel_derrota.visible = true

func _on_diablo_derrotado() -> void:
	if _victoria_mostrada:
		return
	_victoria_mostrada = true

	if cartel_atacar_ahora != null:
		cartel_atacar_ahora.visible = false
	if panel_derrota != null:
		panel_derrota.visible = false

	if panel_victoria != null:
		panel_victoria.visible = true
		panel_victoria.modulate.a = 1.0
	if cartel_victoria != null:
		cartel_victoria.visible = true
		cartel_victoria.modulate.a = 1.0

	# Espera 3 segundos visible
	await get_tree().create_timer(duracion_victoria).timeout
	if not is_inside_tree():
		return

	# Desvanece suavemente la pantalla de victoria y luego la oculta
	if _tween_victoria != null and _tween_victoria.is_valid():
		_tween_victoria.kill()

	_tween_victoria = create_tween()
	if panel_victoria != null:
		_tween_victoria.parallel().tween_property(panel_victoria, "modulate:a", 0.0, duracion_desvanecer_victoria)
	if cartel_victoria != null:
		_tween_victoria.parallel().tween_property(cartel_victoria, "modulate:a", 0.0, duracion_desvanecer_victoria)

	await _tween_victoria.finished
	if not is_inside_tree():
		return

	if panel_victoria != null:
		panel_victoria.visible = false
		panel_victoria.modulate.a = 1.0
	if cartel_victoria != null:
		cartel_victoria.modulate.a = 1.0

func _on_boton_reintentar_pressed() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()
