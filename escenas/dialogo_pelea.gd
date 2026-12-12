extends CanvasLayer

signal dialogo_iniciado
signal dialogo_terminado

@onready var caja: Control = $MarcoDialogo
@onready var texto_label: RichTextLabel = $MarcoDialogo/TextoDialogo
@onready var flecha: Control = $MarcoDialogo/FlechaContinuar

@export var velocidad_letra: float = 0.03

var lineas: Array[String] = [
	"[b][color=#f5c542]Diablo:[/color][/b] ¡Creíste que ibas a burlarte de mí con una piedra faltante, Cantuña? ¡El trato estaba claro!",
	"[b][color=#f7b267]Cantuña:[/color][/b] La obra quedó terminada antes del amanecer. ¡Ya cumplí con mi parte!",
	"[b][color=#f5c542]Diablo:[/color][/b] ¡Hiciste trampa y lo sabes! Si no me entregas tu alma por las buenas... ¡la tomaré a la fuerza aquí mismo!",
	"[b][color=#f7b267]Cantuña:[/color][/b] ¡Ven por ella entonces, que no pienso rendirme!"
]

var indice: int = 0
var dialogo_activo: bool = true
var escribiendo: bool = false
var _token_escritura: int = 0

func _ready() -> void:
	caja.visible = true
	if texto_label != null:
		texto_label.bbcode_enabled = true
	dialogo_iniciado.emit()
	_iniciar_linea(0)

func _iniciar_linea(idx: int) -> void:
	_token_escritura += 1
	var token_actual := _token_escritura
	escribiendo = true
	if flecha != null:
		flecha.visible = false

	texto_label.text = lineas[idx]
	texto_label.visible_characters = 0
	var total := texto_label.get_total_character_count()

	for i in range(total):
		if token_actual != _token_escritura:
			return
		texto_label.visible_characters = i + 1
		await get_tree().create_timer(velocidad_letra).timeout

	if token_actual == _token_escritura:
		_terminar_linea()

func _terminar_linea() -> void:
	escribiendo = false
	texto_label.visible_characters = -1
	if flecha != null:
		flecha.visible = true

func _unhandled_input(event: InputEvent) -> void:
	if not dialogo_activo:
		return
	if event.is_action_pressed("ui_accept"):
		if escribiendo:
			_token_escritura += 1
			_terminar_linea()
		else:
			indice += 1
			if indice < lineas.size():
				_iniciar_linea(indice)
			else:
				caja.visible = false
				if flecha != null:
					flecha.visible = false
				dialogo_activo = false
				dialogo_terminado.emit()
