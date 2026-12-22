extends Node
func _ready() -> void:
	_go.call_deferred()
func _go() -> void:
	var a := OS.get_cmdline_user_args()
	get_tree().current_scene = null
	get_tree().change_scene_to_file("res://scenes/%s.tscn" % a[0])
	await get_tree().create_timer(float(a[2]) if a.size() > 2 else 0.6).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(a[1])
	get_tree().quit()
