extends SceneTree
const Career = preload("res://game/career.gd")
const Duel = preload("res://game/duel.gd")
var g
var failed := false

func _initialize():
	call_deferred("run")

func verify(ok: bool, msg: String):
	if not ok:
		failed = true
		push_error(msg)

func run():
	if not OS.get_user_data_dir().replace("\\","/").contains("/.work/"):
		push_error("Please run via build.ps1 -Test to isolate test saves.")
		quit(2)
		return
	g = load("res://game/main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.act("restart")
	g.act("queue")
	verify(g.career.opponent.tier==0,"first opponent")
	g._process(1.8)
	verify(g.screen=="ready","queue")
	g.pause_game()
	g._process(3.)
	verify(g.screen=="pause","pause")
	g.pause_game()
	g._process(1.5)
	verify(g.screen=="battle","ready")
	var dash := InputEventKey.new()
	dash.keycode = KEY_SPACE
	dash.pressed = true
	g._input(dash)
	g._physics_process(1./120)
	verify(g.duel.a.dash>0,"dash input")
	for i in 12500:
		if g.screen=="result": break
		g._physics_process(1./120)
		g._process(1./120)
	verify(g.screen=="result" and g.score.max()==2,"full match")
	verify(g.data.wins+g.data.losses==1,"one settlement")
	g.act("queue")
	verify(g.career.opponent.tier==1,"first paywall")
	g.act("home")
	g.data.seconds = 37.
	for t in range(1,6):
		g.act("shop")
		verify(g.entry.visible,"shop entry")
		g.entry.insert_text_at_caret("错误")
		verify(g.data.tier==t-1,"invalid phrase")
		g.entry.clear()
		for ch in Duel.PRAISE[t]:
			var key := InputEventKey.new()
			key.unicode = ch.unicode_at(0)
			key.pressed = true
			root.push_input(key)
		await process_frame
		if g.screen != "reward": print(g.entry.text," screen ",g.screen," tier ",g.data.tier)
		verify(g.screen=="reward" and g.data.tier==t,"Chinese input %d"%t)
		g.act("queue")
		verify(g.career.opponent.tier==0,"post purchase match")
		g._process(2.)
		g._process(2.)
		g.duel.a.p.x = -40
		g.duel.b.p.x = 40
		g.duel.b.brain_time = 1.0
		g.attack_buffer = .15
		for i in 38:
			g._physics_process(1./120)
			g._process(1./120)
		verify(g.duel.a.hits==1,"hit at tier %d"%t)
		g.pause_game()
		g.act("surrender")
		verify(g.screen=="result" and g.data.bonus==1,"surrender")
		g.act("queue")
		verify(g.career.opponent.tier==t-1,"second bonus")
		g.act("home")
	var c := Career.new()
	c.load_game()
	verify(c.data.tier==5 and c.data.paid==1110 and c.data.first==37,"save/load")
	verify(c.data.history.size()==6,"history")
	for i in 24:
		c.queue_match()
		c.settle(true,"2 - 0")
	verify(c.data.points==500 and c.rank_name(c.data.points)=="王者" and c.data.history.size()==8,"rank cap")
	var d := Duel.new(5,0,23)
	var idle := [Vector2.ZERO,false,false]
	for n in 3:
		d.a.p.x = -500
		d.step(1./120,idle,idle)
		verify(d.winner==(1 if n==2 else -1),"rescue %d"%n)
	g.act("restart")
	verify(g.data.tier==0 and g.data.history.is_empty(),"reset")
	g.act("shop")
	g._typed(Duel.PRAISE[1])
	g.act("queue")
	var key_j := InputEventKey.new()
	key_j.keycode = KEY_J
	key_j.pressed = true
	Input.parse_input_event(key_j)
	Input.flush_buffered_events()
	for i in 12500:
		if g.screen=="result": break
		g._physics_process(1./120)
		g._process(1./120)
	var release_j := InputEventKey.new()
	release_j.keycode = KEY_J
	release_j.pressed = false
	Input.parse_input_event(release_j)
	verify(g.screen=="result" and g.data.history.size()==1,"held attack match")
	g.act("restart")
	print("Smoke: ", "FAILED" if failed else "PASS")
	quit(1 if failed else 0)
