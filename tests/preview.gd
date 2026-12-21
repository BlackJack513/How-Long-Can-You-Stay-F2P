extends SceneTree
var game
func _initialize():
	call_deferred("run")

func snap(id):
	game.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	var im = root.get_texture().get_image()
	im.save_png("res://.work/"+id+".png")
	print("captured ",id)

func run():
	if not OS.get_user_data_dir().replace("\\","/").contains("/.work/"):
		push_error("Isolate test saves by setting APPDATA under .work/")
		quit(2)
		return
	game = load("res://game/main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	game.data.tier = 0
	game.data.points = 0
	game.clock = 1.3
	await snap("home")
	game.act("queue")
	game.career.opponent.tier=1
	game.elapsed=1.1
	await snap("queue")
	game.start_round()
	await snap("ready")
	game.change("battle")
	game.elapsed=2.
	game.duel.a.p.x=-114
	game.duel.b.p.x=114
	game.duel.b.wind=.126
	await snap("battle")
	game.data.tier=5
	game.start_round()
	game.change("battle")
	game.elapsed=2.
	await snap("whale")
	game.score=[2,1]
	game.gain=game.career.settle(true,"2 - 1")
	game.quote=game.career.reaction(true,game.score)
	game.change("result")
	await snap("result")
	game.data.tier=0
	game.act("shop")
	await snap("shop")
	game.data.tier=4
	await snap("top")
	game.change("help")
	await snap("help")
	game.change("stats")
	await snap("stats")
	quit()
