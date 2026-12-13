extends CanvasLayer

@export var tiempo_fade: float = 0.35
@export var espera_tras_cargar: float = 0.35

@onready var fondo: CanvasItem = $FondoPortal

var _cerrando: bool = false

func _ready() -> void:
	layer = 100
	if fondo != null:
		fondo.modulate.a = 0.0
		var tween := create_tween()
		tween.tween_property(fondo, "modulate:a", 1.0, tiempo_fade)

func programar_cierre_tras_cambio() -> void:
	if _cerrando:
		return
	var arbol := get_tree()
	if arbol == null:
		queue_free()
		return

	await arbol.process_frame
	if espera_tras_cargar > 0.0:
		arbol = get_tree()
		if arbol != null:
			await arbol.create_timer(espera_tras_cargar).timeout

	await cerrar_y_destruir()

func cerrar_y_destruir() -> void:
	if _cerrando:
		return
	_cerrando = true

	if fondo != null and is_inside_tree():
		var tween := create_tween()
		tween.tween_property(fondo, "modulate:a", 0.0, tiempo_fade)
		await tween.finished

	queue_free()
