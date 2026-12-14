extends Control

# 1. Obtiene la referencia de los 3 botones de nivel
@onready var btn_nivel_1 = $VBoxContainer/BtnNivel1
@onready var btn_nivel_2 = $VBoxContainer/BtnNivel2
@onready var btn_nivel_3 = $VBoxContainer/BtnNivel3

# 2. Al abrir esta pantalla, desactiva los niveles aún no alcanzados
func _ready() -> void:
	if Global.nivel_desbloqueado < 2:
		btn_nivel_2.disabled = false
	if Global.nivel_desbloqueado < 3:
		btn_nivel_3.disabled = false

func _on_btn_nivel_1_pressed() -> void:
	get_tree().change_scene_to_file("res://escenas/Nivel1.tscn")

func _on_btn_nivel_2_pressed() -> void:
	get_tree().change_scene_to_file("res://escenas/Nivel2.tscn")

func _on_btn_nivel_3_pressed() -> void:
	get_tree().change_scene_to_file("res://escenas/Nivel3.tscn")

func _on_btn_volver_pressed() -> void:
	get_tree().change_scene_to_file("res://escenas/MenuPrincipal.tscn")
