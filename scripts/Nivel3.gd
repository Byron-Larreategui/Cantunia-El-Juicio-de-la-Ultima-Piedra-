extends Node2D

func _on_btn_ganar_pressed() -> void:
	# 1. Desbloquea el Nivel 4 en la memoria global
	Global.completar_nivel(3)
	# 2. Regresa al selector de niveles
	get_tree().change_scene_to_file("res://escenas/Creditos.tscn")
