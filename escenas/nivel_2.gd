extends Node2D

@export var velocidad_escritura: float = 28.0
@export var escena_selector: String = "res://escenas/SelectorNiveles.tscn"
@export var requerir_derrotar_diablitos: bool = false

# Límites de cámara para no salir de la imagen del nivel
@export var limitar_camara_automaticamente: bool = true
@export var limite_camara_izquierda: int = 0
@export var limite_camara_derecha: int = 2400
@export var limite_camara_superior: int = 0
@export var limite_camara_inferior: int = 720

var dialogos_intro: Array[String] = [
	"[b][color=#f5c542]Cantuña:[/color][/b] ¡Los diablillos rondan por el atrio! Avancemos con cuidado y recojamos el bloque."
]

var dialogos_combate_1: Array[String] = [
	"[b][color=#ff4d4d]Diablillo:[/color][/b] ¡Por aquí no pasas, albañil!"
]

var dialogos_combate_2: Array[String] = [
	"[b][color=#ff4d4d]Diablillo:[/color][/b] ¡Otro más se une al alboroto!"
]

var dialogos_bloque_conseguido: Array[String] = [
	"[b][color=#f5c542]Cantuña:[/color][/b] ¡Conseguí el bloque! Con esto avanzamos un paso más en la obra."
]

var dialogos_actuales: Array[String] = []
var indice_dialogo: int = 0
var dialogo_activo: bool = false
var escribiendo: bool = false
var caracteres_mostrados: float = 0.0
var zona_1_vista: bool = false
var zona_2_vista: bool = false
var nivel_completado: bool = false
var diablitos_vivos: int = 0
var diablitos_eliminados: Array[Node] = []

@onready var cantuna: CharacterBody2D = get_node_or_null("Cantuna")
@onready var camara: Camera2D = get_node_or_null("Cantuna/Camera2D2")
@onready var fondo_atrio: Node = get_node_or_null("Parallax2D/AtrioConstruccion")
@onready var diablito_1: Node = get_node_or_null("Diablito 1")
@onready var diablito_2: Node = get_node_or_null("Diablito 2")
@onready var zona_combate_1: Area2D = get_node_or_null("Combate diablitos")
@onready var zona_combate_2: Area2D = get_node_or_null("C_d2")
@onready var zona_final_1: Area2D = get_node_or_null("Final")
@onready var zona_final_2: Area2D = get_node_or_null("Final2")
@onready var caja_dialogo: CanvasLayer = get_node_or_null("CajaDialogo")
@onready var texto_dialogo: RichTextLabel = get_node_or_null("CajaDialogo/MarcoDialogo/TextoDialogo")
@onready var flecha_continuar: Label = get_node_or_null("CajaDialogo/MarcoDialogo/FlechaContinuar")
@onready var audio_dialogo: AudioStreamPlayer = get_node_or_null("AudioDialogo")

func _ready() -> void:
	if caja_dialogo != null:
		caja_dialogo.visible = false
	if flecha_continuar != null:
		flecha_continuar.visible = false

	_configurar_limites_camara()
	_registrar_diablitos()
	_conectar_zonas()

	if cantuna != null and cantuna.has_signal("cantuna_derrotado"):
		if not cantuna.cantuna_derrotado.is_connected(_al_perder_cantuna):
			cantuna.cantuna_derrotado.connect(_al_perder_cantuna)

	if dialogos_intro.size() > 0:
		iniciar_dialogo(dialogos_intro)

func _configurar_limites_camara() -> void:
	if camara == null:
		return

	var izq: int = limite_camara_izquierda
	var der: int = limite_camara_derecha
	var sup: int = limite_camara_superior
	var inf: int = limite_camara_inferior

	if limitar_camara_automaticamente and fondo_atrio != null:
		if fondo_atrio is Sprite2D:
			var spr: Sprite2D = fondo_atrio as Sprite2D
			if spr.texture != null:
				var tam_spr: Vector2 = spr.texture.get_size() * spr.global_scale
				izq = int(spr.global_position.x - tam_spr.x * 0.5) if spr.centered else int(spr.global_position.x)
				der = izq + int(tam_spr.x)
				sup = int(spr.global_position.y - tam_spr.y * 0.5) if spr.centered else int(spr.global_position.y)
				inf = sup + int(tam_spr.y)
		elif fondo_atrio is TextureRect:
			var rect: TextureRect = fondo_atrio as TextureRect
			var tam_rect: Vector2 = rect.size * rect.global_scale
			izq = int(rect.global_position.x)
			der = izq + int(tam_rect.x)
			sup = int(rect.global_position.y)
			inf = sup + int(tam_rect.y)

	camara.limit_left = izq
	camara.limit_right = der
	camara.limit_top = sup
	camara.limit_bottom = inf
	camara.limit_smoothed = true

func _registrar_diablitos() -> void:
	diablitos_vivos = 0
	for d in [diablito_1, diablito_2]:
		if d != null and d.has_signal("eliminado"):
			diablitos_vivos += 1
			if not d.eliminado.is_connected(_al_eliminar_diablito):
				d.eliminado.connect(_al_eliminar_diablito)

func _conectar_zonas() -> void:
	if zona_combate_1 != null and not zona_combate_1.body_entered.is_connected(_al_entrar_zona_1):
		zona_combate_1.body_entered.connect(_al_entrar_zona_1)
	if zona_combate_2 != null and not zona_combate_2.body_entered.is_connected(_al_entrar_zona_2):
		zona_combate_2.body_entered.connect(_al_entrar_zona_2)
	if zona_final_1 != null and not zona_final_1.body_entered.is_connected(_al_entrar_zona_final.bind(zona_final_1)):
		zona_final_1.body_entered.connect(_al_entrar_zona_final.bind(zona_final_1))
	if zona_final_2 != null and not zona_final_2.body_entered.is_connected(_al_entrar_zona_final.bind(zona_final_2)):
		zona_final_2.body_entered.connect(_al_entrar_zona_final.bind(zona_final_2))

func _al_eliminar_diablito(nodo: Node) -> void:
	if nodo != null and not diablitos_eliminados.has(nodo):
		diablitos_eliminados.append(nodo)
	diablitos_vivos = max(0, diablitos_vivos - 1)

func _pausar_diablitos(pausar: bool) -> void:
	for d in [diablito_1, diablito_2]:
		if is_instance_valid(d) and not diablitos_eliminados.has(d):
			if pausar and "velocity" in d:
				d.velocity = Vector2.ZERO
			d.set_physics_process(not pausar)
			d.set_process(not pausar)

func _al_entrar_zona_1(cuerpo: Node2D) -> void:
	if cuerpo != cantuna or zona_1_vista:
		return
	zona_1_vista = true
	if diablito_1 != null and diablito_1.has_method("activar_alerta_zona"):
		diablito_1.activar_alerta_zona(true)
	if not dialogo_activo and dialogos_combate_1.size() > 0:
		iniciar_dialogo(dialogos_combate_1)

func _al_entrar_zona_2(cuerpo: Node2D) -> void:
	if cuerpo != cantuna or zona_2_vista:
		return
	zona_2_vista = true
	if diablito_2 != null and diablito_2.has_method("activar_alerta_zona"):
		diablito_2.activar_alerta_zona(true)
	if not dialogo_activo and dialogos_combate_2.size() > 0:
		iniciar_dialogo(dialogos_combate_2)

func _al_entrar_zona_final(cuerpo: Node2D, zona: Area2D) -> void:
	if cuerpo != cantuna or nivel_completado:
		return
	if requerir_derrotar_diablitos and diablitos_vivos > 0:
		return

	nivel_completado = true
	if zona != null:
		zona.set_deferred("monitoring", false)

	if cantuna != null and cantuna.has_method("entrar_zona_victoria"):
		cantuna.entrar_zona_victoria(zona)

	if dialogos_bloque_conseguido.size() > 0:
		iniciar_dialogo(dialogos_bloque_conseguido)
	else:
		_completar_y_volver_selector()

func _process(delta: float) -> void:
	if not dialogo_activo or texto_dialogo == null:
		return

	if escribiendo:
		caracteres_mostrados += velocidad_escritura * delta
		var total: int = texto_dialogo.get_total_character_count()
		if int(caracteres_mostrados) >= total and total > 0:
			texto_dialogo.visible_characters = -1
			escribiendo = false
			if audio_dialogo != null:
				audio_dialogo.stop()
		else:
			texto_dialogo.visible_characters = int(caracteres_mostrados)
			if audio_dialogo != null and not audio_dialogo.playing:
				audio_dialogo.play()

		if flecha_continuar != null:
			flecha_continuar.visible = false
	elif flecha_continuar != null:
		flecha_continuar.visible = sin(Time.get_ticks_msec() * 0.008) > 0.0

func iniciar_dialogo(lineas: Array[String]) -> void:
	if texto_dialogo == null or caja_dialogo == null:
		return
	dialogos_actuales = lineas
	indice_dialogo = 0
	dialogo_activo = true
	caja_dialogo.visible = true

	if cantuna != null:
		cantuna.velocity = Vector2.ZERO
		if cantuna.has_method("bloquear_movimiento"):
			cantuna.bloquear_movimiento()
		else:
			cantuna.set_physics_process(false)

	_pausar_diablitos(true)
	_mostrar_linea_actual()

func _mostrar_linea_actual() -> void:
	texto_dialogo.text = dialogos_actuales[indice_dialogo]
	texto_dialogo.visible_characters = 0
	caracteres_mostrados = 0.0
	escribiendo = true
	if flecha_continuar != null:
		flecha_continuar.visible = false

func _unhandled_input(event: InputEvent) -> void:
	if not dialogo_activo:
		return

	if event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		if escribiendo:
			return

		indice_dialogo += 1
		if indice_dialogo < dialogos_actuales.size():
			_mostrar_linea_actual()
		else:
			dialogo_activo = false
			if caja_dialogo != null:
				caja_dialogo.visible = false
			if flecha_continuar != null:
				flecha_continuar.visible = false
			if audio_dialogo != null:
				audio_dialogo.stop()

			if dialogos_actuales == dialogos_bloque_conseguido:
				_completar_y_volver_selector()
			else:
				_pausar_diablitos(false)
				if cantuna != null:
					if cantuna.has_method("desbloquear_movimiento"):
						cantuna.desbloquear_movimiento()
					else:
						cantuna.set_physics_process(true)

func _completar_y_volver_selector() -> void:
	var global_nodo: Node = null
	if Engine.has_singleton("Global"):
		global_nodo = Engine.get_singleton("Global")
	elif get_tree().root.has_node("Global"):
		global_nodo = get_tree().root.get_node("Global")

	if global_nodo != null:
		if global_nodo.has_method("completar_nivel"):
			global_nodo.completar_nivel(2)
		if global_nodo.has_method("desbloquear_nivel"):
			global_nodo.desbloquear_nivel(3)

	if escena_selector != "":
		get_tree().change_scene_to_file(escena_selector)

func _al_perder_cantuna() -> void:
	await get_tree().create_timer(1.0).timeout
	get_tree().reload_current_scene()
