extends Node

# 1. Define el progreso inicial del jugador
var nivel_desbloqueado = 1

# 2. Función para desbloquear el siguiente nivel al ganar
func completar_nivel(nivel_actual):
	if nivel_actual == nivel_desbloqueado:
		nivel_desbloqueado += 1 
