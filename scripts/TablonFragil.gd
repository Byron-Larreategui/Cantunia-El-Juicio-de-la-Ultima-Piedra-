extends AnimatableBody2D

@export var tiempo_antes_caer: float = 0.75
@export var tiempo_reaparecer: float = 3.5
@export var gravedad_caida: float = 650.0

# Coordenadas (Rect2) de cada tablón en tiles_parkour_extra.png:
# Rect2(x_inicio, y_inicio, ancho, alto)
@export var region_sana: Rect2 = Rect2(0, 0, 128, 64)
@export var region_agrietada: Rect2 = Rect2(128, 0, 128, 64)
@export var region_rota: Rect2 = Rect2(256, 0, 128, 64)

@onready var sprite: Sprite2D = $SpriteTabla
@onready var colision: CollisionShape2D = $CollisionShape2D
@onready var detector: Area2D = $"Detector de pisada"

var pos_inicial: Vector2
var estado: int = 0 # 0 = sano, 1 = agrietado/temblando, 2 = cayendo, 3 = oculto
var vel_y: float = 0.0
var cronometro: float = 0.0

func _ready() -> void:
	pos_inicial = position
	sprite.region_enabled = true
	sprite.region_rect = region_sana
	detector.body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node2D) -> void:
	if estado == 0 and body.name == "Cantuna":
		estado = 1
		cronometro = 0.0
		sprite.region_rect = region_agrietada

func _physics_process(delta: float) -> void:
	if estado == 1:
		cronometro += delta
		# Tiembla mientras se agrieta antes de romperse
		position.x = pos_inicial.x + sin(Time.get_ticks_msec() * 0.06) * 2.5
		if cronometro >= tiempo_antes_caer:
			position.x = pos_inicial.x
			estado = 2
			vel_y = 60.0
			sprite.region_rect = region_rota
			colision.set_deferred("disabled", true)

	elif estado == 2:
		# Cae hacia abajo mostrando el tablón roto
		vel_y += gravedad_caida * delta
		position.y += vel_y * delta
		if position.y > pos_inicial.y + 450.0:
			estado = 3
			cronometro = 0.0
			visible = false

	elif estado == 3:
		# Espera y reaparece sano en su posición original
		cronometro += delta
		if cronometro >= tiempo_reaparecer:
			position = pos_inicial
			vel_y = 0.0
			sprite.region_rect = region_sana
			colision.set_deferred("disabled", false)
			visible = true
			estado = 0
