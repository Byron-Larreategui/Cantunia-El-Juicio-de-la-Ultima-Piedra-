extends Control



func _on_btn_jugar_pressed() -> void:
	get_tree().change_scene_to_file("res://escenas/Nivel1.tscn")


func _on_btn_niveles_pressed() -> void:
	get_tree().change_scene_to_file("res://escenas/SelectorNiveles.tscn")


func _on_btn_creditos_pressed() -> void:
	get_tree().change_scene_to_file("res://escenas/Creditos.tscn")
	
