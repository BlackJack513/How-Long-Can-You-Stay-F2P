extends "res://game/screens.gd"

var attack_buffer := 0.
var dash_buffer := 0.
var save_timer := 0.

func _ready():
	setup_fonts()
	data.en = OS.get_locale_language()=="en"
	career.load_game()
	audio.enabled = data.sound
	add_child(audio)
	add_child(entry)
	entry.position = Vector2(403,444)
	entry.size = Vector2(474,54)
	entry.alignment = HORIZONTAL_ALIGNMENT_CENTER
	entry.add_theme_font_override("font",heavy)
	entry.add_theme_font_size_override("font_size",24)
	set_language(data.en)
	entry.context_menu_enabled = true
	entry.visible = false
	entry.text_changed.connect(_typed)
	get_window().min_size = Vector2i(800,450)
	get_window().focus_exited.connect(_focus_out)
	get_tree().auto_accept_quit = false
	if data.pending and not data.finish.is_empty(): change("recap")

func set_language(en: bool):
	data.en = en
	english = en
	get_window().title = loc("你能坚持多久不充值？","How Long Can You Stay F2P?")
	entry.placeholder_text = loc("在这里输入上方文字","Type the line above")
	entry.add_theme_font_size_override("font_size",21 if en else 24)

func end_recap():
	data.pending = false
	persist()
	change("home")

func _notification(what):
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		persist()
		get_tree().quit()

func persist():
	save_failed = not career.save_game()
	save_timer = 0.

func _focus_out():
	if screen in ["battle","ready"]: pause_game()
	persist()

func change(next: String):
	screen = next
	position = Vector2.ZERO
	elapsed = 0.
	buttons.clear()
	focus = 0
	attack_buffer = 0
	dash_buffer = 0
	entry.visible = screen == "shop" and data.tier<Duel.TANK
	if entry.visible:
		entry.clear()
		entry.grab_focus()
	else:
		entry.release_focus()
	queue_redraw()

func _typed(value: String):
	if screen == "shop" and career.upgrade(value.strip_edges()):
		audio.play("cash")
		persist()
		change("reward")

func pause_game():
	if screen in ["battle","ready"]:
		suspended = screen
		held_time = elapsed
		change("pause")
	elif screen == "pause":
		change(suspended)
		elapsed = held_time

func act(id: String):
	audio.play("select")
	match id:
		"language":
			set_language(not english)
			persist()
		"replay": change("recap")
		"skip": elapsed = 8.1
		"close_recap": end_recap()
		"queue":
			career.queue_match()
			if career.opponent.promo: persist()
			score = [0,0]
			change("queue")
		"shop":
			back_to = screen
			if data.tier < Duel.TANK: data.visits += 1
			change("shop")
		"back": change(back_to)
		"home": change("home")
		"stats","help","reset","exit": change(id)
		"pause": pause_game()
		"surrender":
			score[1]=2
			finish_match()
		"restart":
			var sound_enabled: bool = data.sound
			career = Career.new()
			data = career.data
			data.sound = sound_enabled
			data.en = english
			persist()
			change("home")
		"sound":
			data.sound = not data.sound
			audio.enabled = data.sound
			persist()
		"quit":
			persist()
			get_tree().quit()

func _input(ev):
	if ev is InputEventMouseMotion:
		for i in buttons.size():
			if buttons[i][0].has_point(get_local_mouse_position()):
				if focus != i: audio.play("select")
				focus = i
				break
	if ev is InputEventMouseButton and ev.pressed and ev.button_index==MOUSE_BUTTON_LEFT:
		for b in buttons:
			if b[0].has_point(get_local_mouse_position()):
				act(b[1])
				get_viewport().set_input_as_handled()
				return
		if screen=="battle": attack_buffer=.15
	if ev is InputEventMouseButton and ev.pressed and ev.button_index==MOUSE_BUTTON_RIGHT and screen=="battle":
		dash_buffer = .15
	if ev is InputEventKey and ev.pressed and not ev.echo:
		var key = ev.keycode
		if key == KEY_F11:
			var win := get_window()
			win.mode = Window.MODE_FULLSCREEN if win.mode == Window.MODE_WINDOWED else Window.MODE_WINDOWED
			return
		if key == KEY_ESCAPE:
			match screen:
				"ready","battle","pause": pause_game()
				"shop": change(back_to)
				"recap": end_recap()
				"home": change("exit")
				"reset": change("stats")
				"round": pass
				_: change("home")
			get_viewport().set_input_as_handled()
			return
		if entry.visible: return
		if screen == "battle":
			if key in [KEY_J,KEY_Z]: attack_buffer = .15
			if key in [KEY_SPACE,KEY_K,KEY_X]: dash_buffer = .15
			return
		if not buttons.is_empty():
			if key in [KEY_DOWN,KEY_RIGHT,KEY_S,KEY_UP,KEY_LEFT,KEY_W,KEY_TAB]:
				var step := -1 if key in [KEY_UP,KEY_LEFT,KEY_W] else 1
				focus = posmod(focus+step,buttons.size())
				audio.play("select")
			if key in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:
				act(buttons[focus][1])

func start_round():
	duel = Duel.new(data.tier,career.opponent.tier,randi())
	duel.b.style = career.opponent.style
	duel.b.skill = career.opponent.skill
	duel.b.protected_rank = career.opponent.protected
	effects.clear()
	freeze = 0
	shake = 0
	change("ready")
	audio.play("ready")

func finish_match():
	var won: bool = score[0]==2
	gain = career.settle(won,"%d - %d"%score)
	quote = career.reaction(won,score)
	persist()
	audio.play("win" if won else "lose")
	change("recap" if data.pending else "result")

func _physics_process(dt):
	if screen != "battle" or freeze>0: return
	var move := Vector2(
		int(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))-int(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)),
		int(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))-int(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)))
	var held := Input.is_key_pressed(KEY_J) or Input.is_key_pressed(KEY_Z) or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	# A tap always commits. Holding waits for a target instead of swinging at air.
	var reachable: bool = duel.a.p.distance_to(duel.b.p) <= Duel.GEAR[duel.a.tier][1]
	var hit := attack_buffer>0 or (held and reachable)
	var dodge := dash_buffer>0
	attack_buffer -= dt
	dash_buffer -= dt
	duel.step(dt,[move,hit,dodge],duel.bot(duel.b,duel.a,dt))
	if duel.a.dash>0: dash_buffer = 0
	if duel.a.wind>0: attack_buffer = 0
	for event in duel.events:
		var c = event[1]
		var at := floor_point(c.p)
		match event[0]:
			"cannon":
				audio.play("cannon")
				shake = 10
			"blast":
				audio.play("blast")
				shake = 26
				burst(at-Vector2(0,64),GOLD,60)
				floating(at,loc("绝对公平！","FAIR PLAY!"),GOLD)
			"hit","armor":
				var big: bool = event[2]>1150
				freeze = .102 if big else .058
				shake = 15 if big else 7
				audio.play("heavy" if big else "hit")
				burst(at-Vector2(0,46),GOLD if big else MILK,24 if big else 13)
				if big:
					for i in 8:
						effects.append({"p":at-Vector2(0,46),"v":Vector2(randf_range(-425,425),randf_range(-570,-155)),"life":randf_range(.43,.79),"color":GOLD,"text":"coin"})
				floating(at, loc("霸体！","ARMOR!") if event[0]=="armor" else (loc("轰！！","BOOM!") if big else loc("啪！","POW!")),GOLD if big else MILK)
			"rescue":
				audio.play("rescue")
				burst(at,GOLD,32)
				floating(at,loc("无限救援！","VIP FOREVER!") if c.protected_rank else loc("VIP 救援！","VIP SAVE!"),GOLD)
			"dash":
				audio.play("dash")
				burst(at,BLUE if c==duel.a else RED,9)
			"swing": audio.play("swing")
	duel.events.clear()
	if duel.winner >= 0:
		score[duel.winner] += 1
		audio.play("out")
		change("round")

func _process(dt):
	clock += dt
	var before := elapsed
	elapsed += dt
	if screen=="recap" and elapsed<9 and int(before/4)!=int(elapsed/4): audio.play("cash")
	if screen != "pause" and get_window().has_focus():
		data.seconds += dt
		save_timer += dt
		if save_timer>15: persist()
	if screen != "pause":
		freeze = maxf(0,freeze-dt)
		shake = maxf(0,shake-dt*64)
		for i in range(effects.size()-1,-1,-1):
			var e = effects[i]
			e.life -= dt
			e.p += e.v*dt
			if e.text in ["","coin"]: e.v.y += 920*dt
			if e.life <= 0: effects.remove_at(i)
	match screen:
		"queue":
			if elapsed>1.65: start_round()
		"ready":
			if elapsed>1.25:
				change("battle")
				audio.play("bell")
		"round":
			if elapsed>1.48:
				if score.max() >= 2: finish_match()
				else: start_round()
	queue_redraw()

func burst(at: Vector2,col: Color,n: int):
	for i in n:
		effects.append({"p":at,"v":Vector2.from_angle(randf()*TAU)*randf_range(110,565),"life":randf_range(.18,.53),"color":col,"text":""})

func floating(at: Vector2,s: String,col: Color):
	effects.append({"p":at-Vector2(0,112),"v":Vector2(0,-93),"life":.56,"color":col,"text":s})
