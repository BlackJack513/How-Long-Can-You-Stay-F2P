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
	verify(Career.NAMES.size()==Career.NAMES_EN.size(),"opponent names exist in both languages")
	g = load("res://game/main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.act("restart")
	g.set_language(false)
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
	verify(c.data.first_losses==1 and c.data.purchases.size()==5,"milestones")
	check_ladder()
	check_early_upgrades()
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
	check_final()
	g.act("restart")
	print("Smoke: ", "FAILED" if failed else "PASS")
	quit(1 if failed else 0)

func check_ladder():
	var c := Career.new()
	for rank_index in range(1,7):
		for i in 5:
			c.queue_match()
			if c.opponent.promo: break
			c.settle(true,"2 - 0")
		verify(c.opponent.promo and c.opponent.tier==rank_index,"promotion before crossing")
		var keeper: int = c.opponent.id
		var pts: int = c.data.points
		c.settle(false,"0 - 2")
		c.queue_match()
		verify(c.opponent.id==keeper and c.opponent.tier==rank_index and c.data.points==pts,"retry locks guard")
		c.data.seconds+=13
		c.data.en=rank_index%2==0
		verify(c.upgrade(c.phrase()),"bilingual upgrade")
		c.queue_match()
		verify(c.opponent.promo and c.opponent.tier==rank_index and c.opponent.id==keeper,"guard trumps bonus")
		c.settle(true,"2 - 1")
		verify(c.data.points==100*rank_index and c.data.bonus==2,"promotion award")
	verify(c.data.finish.first_losses==1 and c.data.finish.denied==6 and c.data.finish.paid==3108,"recap facts")
	verify(c.data.points==600 and c.rank_name(600)=="High King" and c.data.history.size()==8,"rank cap")
	c.queue_match()
	c.settle(false,"0 - 2")
	verify(c.data.points==600 and c.data.finish.losses==6,"immutable first finish")
	var shot := Duel.new(6,5,52)
	shot.b.guard=3
	for n in 85: shot.step(1./120,[Vector2.ZERO,true,false],[Vector2.ZERO,false,false])
	verify(shot.exploded and shot.winner==0 and shot.a.hits==1 and shot.b.rescues==0,"one shot")

func check_early_upgrades():
	var idle := [Vector2.ZERO,false,false]
	for tier in range(Duel.TANK+1):
		g.act("restart")
		for i in tier:
			g.career.upgrade(g.career.phrase())
		for target in range(1,7):
			for i in 5:
				g.career.queue_match()
				if g.career.opponent.promo: break
				g.career.settle(true,"2 - 0")
			verify(g.career.opponent.promo and g.career.opponent.tier==target,"VIP %d, target %d"%[tier,target])
			g.start_round()
			var saves: int = [0,0,0,1,2,2][target-1]
			verify(g.duel.b.rescues==saves,"only gear grants saves")
			for n in range(saves+1):
				g.duel.b.p.x=500
				g.duel.step(1./120,idle,idle)
				verify(g.duel.winner==(-1 if n<saves else 0),"guard can be knocked out")
			g.career.settle(true,"2 - 0")
			verify(g.data.points==target*100,"promotion regardless of VIP")
	print("Promotion matrix: 7 player tiers x 6 ranks")

func check_final():
	# Reproduce a 0.1 save without per-purchase history.
	var old := FileAccess.open(Career.PATH, FileAccess.WRITE)
	old.store_string(JSON.stringify({"tier":4,"points":500,"first":71,"losses":11,"paid":462}))
	old.close()
	g.career=Career.new()
	g.data=g.career.data
	g.career.load_game()
	verify(g.data.points==500 and g.data.tier==4 and g.data.first_losses==-1,"legacy save")
	g.act("language")
	g.data.points=584
	g.act("queue")
	verify(g.career.opponent.tier==6,"VIP4 cannot skip tank")
	for t in [5,6]:
		g.act("shop")
		g._typed(Duel.EN_PRAISE[t])
		g.act("queue")
		verify(g.career.opponent.tier==6 and g.career.opponent.promo,"guard after upgrade")
	g._process(2.)
	for tick in 1400:
		g.attack_buffer=.15
		g._physics_process(1./120)
		g._process(1./120)
		if g.screen=="recap": break
	verify(g.screen=="recap" and g.score[0]==2,"tank mirror win and automatic recap")
	var saved := Career.new()
	saved.load_game()
	verify(saved.data.en and saved.data.pending and saved.data.finish.first==71 and saved.data.finish.first_losses==-1,"legacy recap")
	g.act("close_recap")
	g.act("replay")
	verify(g.screen=="recap" and not g.data.pending,"replay")
	g.set_language(false)
