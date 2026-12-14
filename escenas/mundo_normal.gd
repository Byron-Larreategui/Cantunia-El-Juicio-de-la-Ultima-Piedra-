extends Node2D

@export var espera_inicial: float = 5.0
@export var duracion_desvanecer_entrada: float = 0.8
@export var duracion_visible: float = 5.0
@export var duracion_desvanecer_salida: float = 1.2

@onready var win_final: CanvasLayer = $WinFinal
@onready var fondo_final: ColorRect = $WinFinal/ColorRect
@onready var cartel_final: TextureRect = $WinFinal/TextureRect

var _secuencia_iniciada: bool = false

func _ready() -> void:
	if win_final != null:
		win_final.visible = false
	_establecer_alfa_visual(0.0)
	_iniciar_secuencia_final()

func _establecer_alfa_visual(alfa: float) -> void:
	var a := clampf(alfa, 0.0, 1.0)
	if fondo_final != null:
		fondo_final.modulate.a = a
	if cartel_final != null:
		cartel_final.modulate.a = a

func _iniciar_secuencia_final() -> void:
	if _secuencia_iniciada:
		return
	_secuencia_iniciada = true

	# 1. Espera 5 segundos desde que inicia MundoNormal
	await get_tree().create_timer(espera_inicial).timeout
	if not is_inside_tree():
		return

	# 2. Muestra WinFinal y hace fade-in suave
	if win_final != null:
		win_final.visible = true

	var tween_entrada := create_tween()
	if fondo_final != null:
		tween_entrada.parallel().tween_property(fondo_final, "modulate:a", 1.0, duracion_desvanecer_entrada)
	if cartel_final != null:
		tween_entrada.parallel().tween_property(cartel_final, "modulate:a", 1.0, duracion_desvanecer_entrada)
	await tween_entrada.finished

	if not is_inside_tree():
		return

	# 3. Mantiene la pantalla final visible durante 5 segundos
	await get_tree().create_timer(duracion_visible).timeout
	if not is_inside_tree():
		return

	# 4. Desvanece la pantalla y pasa a la escena de Créditos
	var tween_salida := create_tween()
	if fondo_final != null:
		tween_salida.parallel().tween_property(fondo_final, "modulate:a", 0.0, duracion_desvanecer_salida)
	if cartel_final != null:
		tween_salida.parallel().tween_property(cartel_final, "modulate:a", 0.0, duracion_desvanecer_salida)
	await tween_salida.finished

	if not is_inside_tree():
		return

	if win_final != null:
		win_final.visible = false

	if Global.has_method("completar_nivel"):
		Global.completar_nivel(3)
	get_tree().change_scene_to_file("res://escenas/Creditos.tscn")
