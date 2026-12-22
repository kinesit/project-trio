extends Node2D
## Planche des attitudes des héros : -- <image>

func _ready() -> void:
	var f := ColorRect.new()
	f.color = Color("4a5078")
	f.size = Vector2(1280, 720)
	add_child(f)
	var y := 0
	for c in ["roi_des_cartes", "mage", "chevalier_mage"]:
		var x := 0
		for p in [{}, {"angle_a": 1.5, "angle_b": 0.0, "buste": -0.12, "flexion": 20}, {"angle_a": -0.28, "buste": 0.2, "flexion": 40}, {"angle_b": -1.0, "buste": 0.15}, {"angle_a": 0.7, "angle_b": -0.7, "buste": -0.08}]:
			var h := Heros2D.creer(c, 225)
			h.position = Vector2(130 + x * 255, 235 + y * 240)
			add_child(h)
			h.pose.merge(p, true)
			x += 1
		y += 1
	await get_tree().create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
	get_tree().quit()
