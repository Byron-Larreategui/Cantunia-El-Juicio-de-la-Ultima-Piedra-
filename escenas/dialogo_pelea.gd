extends CanvasLayer

signal dialogo_iniciado
signal dialogo_terminado

@onready var caja: Control = $MarcoDialogo
@onready var texto_label: RichTextLabel = $MarcoDialogo/TextoDialogo
@onready var flecha: Control = $MarcoDialogo/FlechaContinuar
@onready var audio_dialogo: AudioStreamPlayer = get_node_or_null("AudioDialogoPelea") as AudioStreamPlayer

@export var velocidad_letra: float = 0.03
@export var cada_cuantas_letras_sonar: int = 8
@export var variar_tono: bool = true
@export var pitch_minimo: float = 0.95
@export var pitch_maximo: float = 1.05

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
	var texto_plano := texto_label.get_parsed_text()
	var paso : int = max(1, cada_cuantas_letras_sonar)

	for i in range(total):
		if token_actual != _token_escritura:
			return
		texto_label.visible_characters = i + 1

		var caracter_actual := texto_plano.substr(i, 1) if i < texto_plano.length() else ""
		if i % paso == 0 and caracter_actual.strip_edges() != "":
			_reproducir_sonido_letra()

		await get_tree().create_timer(velocidad_letra).timeout

	if token_actual == _token_escritura:
		_terminar_linea()

func _reproducir_sonido_letra() -> void:
	if audio_dialogo == null or audio_dialogo.stream == null:
		return
	if variar_tono:
		audio_dialogo.pitch_scale = randf_range(pitch_minimo, pitch_maximo)
	else:
		audio_dialogo.pitch_scale = 1.0
	audio_dialogo.play()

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
