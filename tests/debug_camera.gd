extends Node


func _ready() -> void:
	Run.start(Content.chapter("ch01"), 5)
	Economy.setup(Run.chapter, 0.0, 0.0)
	Run.roster["spear"] = {"count": 3, "route": "horde"}
	var battle: Node3D = load("res://scenes/battle/battle.tscn").instantiate()
	add_child(battle)
	await get_tree().create_timer(1.5).timeout
	var cam: Camera3D = battle.camera
	var hero: Node3D = battle.hero_unit
	print("camera pos=", cam.global_position, " rot=", cam.global_rotation_degrees)
	print("hero pos=", hero.global_position, " visible=", hero.visible, " dead=", hero.dead)
	print("unproject hero=", cam.unproject_position(hero.global_position + Vector3(0, 1, 0)))
	print("viewport=", get_viewport().get_visible_rect().size)
	print("wall top unproject=", cam.unproject_position(Vector3(0, 6, -20)))
	print("look=", battle._look_point)
	print("visual children=", hero.visual.get_child_count(), " vscale=", hero.visual.scale, " mesh_visible=", hero.visual.get_child(0).visible)
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var p2 := cam.unproject_position(hero.global_position + Vector3(0, 1, 0))
	print("pixel at hero=", img.get_pixel(int(p2.x), int(p2.y)))
	img.save_png("res://.screenshots/debug_camera.png")
	get_tree().quit(0)
