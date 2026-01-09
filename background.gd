extends Node2D

class_name StarBackground

# Einstellungen für den Hintergrund
var stars = []
var parallax_layers = 3  # Mehrere Tiefenebenen
var star_count = 60      # Nicht zu viele Sterne
var star_colors = [
	Color(1.0, 1.0, 1.0, 0.8),    # Weiß
	Color(0.9, 0.9, 1.0, 0.6),    # Bläulich
	Color(1.0, 0.95, 0.9, 0.4)    # Warm weiß
]
var twinkle_speed = 0.5  # Sehr langsam

func _ready():
	randomize()
	generate_stars()

func generate_stars():
	stars.clear()
	var screen_size = get_viewport_rect().size
	
	for layer in range(parallax_layers):
		var layer_count = star_count / (layer + 1)
		var layer_parallax = 0.2 + (layer * 0.3)  # 0.2, 0.5, 0.8
		
		for i in range(layer_count):
			var star = {
				"position": Vector2(
					randf_range(0, screen_size.x),
					randf_range(0, screen_size.y)
				),
				"layer": layer,
				"parallax_factor": layer_parallax,
				"size": randf_range(0.5, 1.5 + layer * 0.5),
				"base_color": star_colors[layer % star_colors.size()],
				"twinkle_offset": randf_range(0, TAU),
				"twinkle_speed": randf_range(0.3, 1.0)
			}
			stars.append(star)

func _process(delta):
	queue_redraw()

func _draw():
	var time = Time.get_ticks_msec() / 1000.0
	
	for star in stars:
		# Sehr subtiles Flackern
		var twinkle = sin(time * star.twinkle_speed + star.twinkle_offset) * 0.2 + 0.8
		var alpha = star.base_color.a * twinkle * 0.7  # Extra transparent
		
		var star_color = Color(
			star.base_color.r,
			star.base_color.g,
			star.base_color.b,
			alpha
		)
		
		# Parallax-Effekt basierend auf Kamera-Position
		var parallax_offset = Vector2.ZERO
		if get_parent() and get_parent().has_method("get_camera_offset"):
			var camera_offset = get_parent().get_camera_offset()
			parallax_offset = camera_offset * star.parallax_factor * -0.5
		
		draw_circle(star.position + parallax_offset, star.size, star_color)
	
	# Sehr dezente Nebelwolken in dunklen Farbtönen
	draw_nebulae()

func draw_nebulae():
	# Nur in den Ecken sehr subtile Nebelwolken
	var screen_size = get_viewport_rect().size
	var time = Time.get_ticks_msec() / 10000.0  # Sehr langsam
	
	# 1-2 sehr subtile, fast unsichtbare Nebelflecken
	for i in range(2):
		var offset = Vector2(
			sin(time * 0.3 + i) * 50,
			cos(time * 0.4 + i) * 30
		)
		
		var nebula_pos = Vector2(
			screen_size.x * (0.2 + i * 0.6),
			screen_size.y * (0.3 + i * 0.4)
		) + offset
		
		# Extrem transparente Farben
		var nebula_color
		if i == 0:
			nebula_color = Color(0.1, 0.1, 0.2, 0.03)  # Fast schwarz, bläulich
		else:
			nebula_color = Color(0.15, 0.1, 0.05, 0.02)  # Fast schwarz, rötlich
		
		# Weicher Gradient-Kreis
		var radius = 100 + sin(time * 0.5 + i) * 20
		draw_circle(nebula_pos, radius, nebula_color)
