extends Node2D

# 1. Configuración de velocidad y diálogos de la escena
@export var velocidad_escritura: float = 28.0

var dialogos_frayle: Array[String] = [
	"[b][color=#f5c542]Frayle:[/color][/b] Cantuña, te contrato para levantar el atrio de San Francisco. Si no está listo antes del amanecer, irás a prisión.",
	"[b][color=#f5c542]Cantuña:[/color][/b] ¡Cumpliré, padre!... (Horas después) Ya es medianoche y mis obreros huyeron. ¡Debo cruzar los andamios en busca de ayuda!"
]

var dialogos_albanil: Array[String] = [
	"[b][color=#f5c542]Cantuña:[/color][/b] ¡Maestro albañil! Qué alivio hallarlo despierto. Si no termino el atrio antes del alba iré a prisión... ¿podría ayudarme esta noche?",
	"[b][color=#e89f58]Albañil:[/color][/b] Lo siento mucho, don Cantuña. Llevo todo el día cargando piedra y esa obra es imposible en una sola noche. Ningún hombre podría acabarla a tiempo.",
	"[b][color=#f5c542]Cantuña:[/color][/b] Lo comprendo, amigo. Muchas gracias de todos modos, descanse tranquilo... Tendré que subir por la escalera y buscar ayuda más adelante."
]

var dialogos_letrero: Array[String] = [
	"[b][color=#f5c542]Letrero:[/color][/b] ¡Cuidado! Estas tablas de madera están viejas y se caen poco después de pisarlas. ¡Salta rápido sin detenerte!"
]

var dialogos_diablo: Array[String] = [
	"[b][color=#ff4d4d]Diablo:[/color][/b] ¡Vaya, vaya! Qué noche tan fría y tan larga para un pobre albañil. Te vi sudar cruzando esos andamios destartalados...",
	"[b][color=#f5c542]Cantuña:[/color][/b] ¿Quién anda ahí? Con esta oscuridad apenas te distingo... Espera, ¿por qué llevas casco y chaleco de obra? ¡Y esos cuernos!",
	"[b][color=#ff4d4d]Diablo:[/color][/b] Jajaja, ¡buen ojo, Cantuña! Soy el mismísimo Diablo, pero hoy vengo en modo contratista. Escuché que los padres franciscanos te tienen contra las cuerdas.",
	"[b][color=#f5c542]Cantuña:[/color][/b] ¡Aléjate de mí! No quiero nada contigo... Aunque ya pasó la medianoche, mis obreros huyeron y si el atrio no está listo al alba, iré a prisión.",
	"[b][color=#ff4d4d]Diablo:[/color][/b] Exacto. Ningún mortal podría levantar tantas piedras en unas horas... Pero mis miles de diablillos trabajan más rápido que el rayo.",
	"[b][color=#ff4d4d]Diablo:[/color][/b] Te propongo un negocio limpio: nosotros terminamos el atrio de San Francisco antes de que asome el primer rayo de sol... a cambio de tu alma.",
	"[b][color=#f5c542]Cantuña:[/color][/b] (Si me niego, me pudriré en la cárcel... pero si acepto, tendré que encontrar la forma de engañarlo antes del amanecer...)",
	"[b][color=#f5c542]Cantuña:[/color][/b] ¡Está bien, acepto tu trato! Pero escucha mi condición: si al salir el sol falta siquiera una sola piedra, el pacto queda anulado.",
	"[b][color=#ff4d4d]Diablo:[/color][/b] ¡Jajaja, trato hecho! ¿Una sola piedra? A mis diablillos jamás se les escapa nada. ¡Muchachos, a las herramientas! ¡Suban a las torres!",
	"[b][color=#f5c542]Cantuña:[/color][/b] (¡Qué he hecho! Ya empezaron a invadir la obra... Debo subir tras ellos y vigilar cada rincón si quiero salvar mi alma.)"
]

var dialogos_actuales: Array[String] = []
var indice_dialogo: int = 0
var dialogo_activo: bool = false
var dialogo_frayle_completado: bool = false
var dialogo_albanil_completado: bool = false
var dialogo_letrero_completado: bool = false
var dialogo_diablo_completado: bool = false

var escribiendo: bool = false
var caracteres_mostrados: float = 0.0

@onready var caja_dialogo: CanvasLayer = $CajaDialogo
@onready var texto_dialogo: RichTextLabel = $CajaDialogo/MarcoDialogo/TextoDialogo
@onready var flecha_continuar: Label = $CajaDialogo/MarcoDialogo/FlechaContinuar
@onready var cantuna: CharacterBody2D = $Cantuna
@onready var zona_frayle: Area2D = $ZonaFrayle
@onready var zona_albanil: Area2D = $ZonaAlbanil
@onready var zona_letrero: Area2D = $ZonaLetrero
@onready var zona_diablo: Area2D = $ZonaDiablo
@onready var audio_dialogo: AudioStreamPlayer = $AudioDialogo

func _ready() -> void:
	caja_dialogo.visible = false
	flecha_continuar.visible = false
	zona_frayle.body_entered.connect(_on_zona_frayle_body_entered)
	zona_albanil.body_entered.connect(_on_zona_albanil_body_entered)
	zona_letrero.body_entered.connect(_on_zona_letrero_body_entered)
	zona_diablo.body_entered.connect(_on_zona_diablo_body_entered)

# 2. Escribe letra por letra con audio sincronizado y parpadea la flecha al terminar
func _process(delta: float) -> void:
	if not dialogo_activo:
		return

	if escribiendo:
		caracteres_mostrados += velocidad_escritura * delta
		var total_caracteres: int = texto_dialogo.get_total_character_count()

		if int(caracteres_mostrados) >= total_caracteres and total_caracteres > 0:
			texto_dialogo.visible_characters = -1
			escribiendo = false
			audio_dialogo.stop()
		else:
			texto_dialogo.visible_characters = int(caracteres_mostrados)
			if not audio_dialogo.playing:
				audio_dialogo.play()

		flecha_continuar.visible = false
	else:
		flecha_continuar.visible = sin(Time.get_ticks_msec() * 0.008) > 0

# Función reutilizable para cualquier NPC o cartel del nivel
func iniciar_dialogo(lineas: Array[String]) -> void:
	dialogos_actuales = lineas
	indice_dialogo = 0
	dialogo_activo = true
	caja_dialogo.visible = true

	cantuna.velocity = Vector2.ZERO
	var sprite_cantuna: AnimatedSprite2D = cantuna.get("animacion") as AnimatedSprite2D
	if sprite_cantuna == null:
		sprite_cantuna = cantuna.get("anim") as AnimatedSprite2D
	if sprite_cantuna == null:
		sprite_cantuna = cantuna.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D

	if sprite_cantuna != null and sprite_cantuna.sprite_frames != null:
		if sprite_cantuna.sprite_frames.has_animation("quieto"):
			sprite_cantuna.play("quieto")
		elif sprite_cantuna.sprite_frames.has_animation("idle"):
			sprite_cantuna.play("idle")

	cantuna.set_physics_process(false)

	mostrar_linea_actual()

func mostrar_linea_actual() -> void:
	texto_dialogo.text = dialogos_actuales[indice_dialogo]
	texto_dialogo.visible_characters = 0
	caracteres_mostrados = 0.0
	escribiendo = true
	flecha_continuar.visible = false

func _on_zona_frayle_body_entered(body: Node2D) -> void:
	if body == cantuna and not dialogo_frayle_completado and not dialogo_activo:
		dialogo_frayle_completado = true
		iniciar_dialogo(dialogos_frayle)

func _on_zona_albanil_body_entered(body: Node2D) -> void:
	if body == cantuna and not dialogo_albanil_completado and not dialogo_activo:
		dialogo_albanil_completado = true
		iniciar_dialogo(dialogos_albanil)

func _on_zona_letrero_body_entered(body: Node2D) -> void:
	if body == cantuna and not dialogo_letrero_completado and not dialogo_activo:
		dialogo_letrero_completado = true
		iniciar_dialogo(dialogos_letrero)

func _on_zona_diablo_body_entered(body: Node2D) -> void:
	if body == cantuna and not dialogo_diablo_completado and not dialogo_activo:
		dialogo_diablo_completado = true
		iniciar_dialogo(dialogos_diablo)

# 3. Solo permite avanzar con Espacio/Enter cuando la frase terminó de escribirse
func _unhandled_input(event: InputEvent) -> void:
	if not dialogo_activo:
		return

	if event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()

		if escribiendo:
			return

		indice_dialogo += 1

		if indice_dialogo < dialogos_actuales.size():
			mostrar_linea_actual()
		else:
			dialogo_activo = false
			caja_dialogo.visible = false
			flecha_continuar.visible = false
			audio_dialogo.stop()

			# Si terminó el diálogo del Diablo, completa el Nivel 1 y desbloquea el Nivel 2
			if dialogos_actuales == dialogos_diablo:
				Global.completar_nivel(1)
				get_tree().change_scene_to_file("res://escenas/SelectorNiveles.tscn")
			else:
				cantuna.set_physics_process(true)
