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
	game.act("restart")
	game.set_language(false)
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
	game.set_language(true)
	game.data.points = 584
	game.data.tier = 5
	game.career.prepare_gate()
	game.change("home")
	await snap("en_home")
	game.act("queue")
	game.elapsed=1.2
	await snap("en_guard")
	game.start_round()
	game.elapsed=.9
	await snap("en_guard_arena")
	game.act("shop")
	await snap("en_tank_shop")
	game._typed(game.career.phrase())
	game.act("queue")
	game.start_round()
	game.change("battle")
	game.elapsed=1.1
	await snap("tanks")
	game.set_language(false)
	game.career.opponent.name=game.career.name_for(game.career.opponent.id)
	game.career.opponent.tier=0
	game.start_round()
	game.change("battle")
	game.elapsed=1.1
	game.attack_buffer=.15
	for i in 36: game._physics_process(1./120)
	await snap("cannon")
	game.data.purchases=[[1,125,3],[2,234,6],[3,398,9],[4,591,10],[5,666,13],[6,886,16]]
	game.data.first=125
	game.data.first_losses=3
	game.data.paid=3108
	game.data.seconds=900
	game.data.wins=23
	game.data.losses=16
	game.data.denied=6
	game.score=[2,1]
	game.finish_match()
	for i in 3:
		game.elapsed=i*4.+1.
		await snap("recap"+str(i))
	game.set_language(true)
	await snap("en_bill")
	game.change("help")
	await snap("en_help")
	game.change("stats")
	await snap("en_stats")
	quit()
