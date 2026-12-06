extends Node2D

func _on_btn_ganar_pressed() -> void:
	Global.completar_nivel(2)
	get_tree().change_scene_to_file("res://escenas/SelectorNiveles.tscn")
