extends "res://game/arena.gd"
const Career = preload("res://game/career.gd")
const COVER = preload("res://art/cover.png")
const FULL = Rect2(0,0,1280,720)
var career := Career.new()
var data := career.data
var audio := preload("res://game/sound.gd").new()
var entry := LineEdit.new()
var buttons := []
var focus := 0
var screen := "home"
var elapsed := 0.
var back_to := "home"
var held_time := 0.
var suspended := ""
var duel: Duel
var score := [0,0]
var freeze := 0.
var shake := 0.
var effects := []
var gain := 0
var quote := ""
var save_failed := false

func button(id: String, title: String, x: int,y: int,w: int,h: int,col:=PANEL, sz:=23):
	var active := focus==buttons.size()
	buttons.append([Rect2(x,y,w,h),id])
	var ink := INK if col==GOLD or col==MILK else MILK
	var offset := 4 if active else 0
	x += offset
	y -= offset
	bar(x+3,y+6,w,h,INK)
	bar(x-2,y-2,w+4,h+4,MILK if active else Color("646783"))
	bar(x,y,w,h,col.lightened(.09) if active else col)
	if active:
		poly([x-22,y+h*.5-10,x-9,y+h*.5,x-26,y+h*.5+10],GOLD)
	fit(title,x+w*.5,y+h*.5+sz*.34,sz,w-28,ink)

func tier(t: int) -> String:
	return loc("零氪","F2P") if t==0 else "VIP %d"%t

func duration(s: int) -> String:
	return "%02d:%02d"%[s/60,s%60]

func meter(x,y,w,pts):
	var color: Color = ACCENTS[clampi(pts/100,0,5)]
	bar(x,y,w,10,Color("4a4c65"),3)
	if pts%100>0 or pts==Career.CAP:
		bar(x,y,w*(pts%100)/100. if pts<Career.CAP else w,10,color,3)

func _draw():
	buttons.clear()
	if screen=="home":
		menu()
	elif screen in ["ready","round","pause","battle"]:
		position = Vector2(randf_range(-shake,shake),randf_range(-shake,shake)) if shake>0 and screen!="pause" else Vector2.ZERO
		paint_match(duel,screen,elapsed,score,career.opponent.name,effects)
		if screen=="pause":
			panel(loc("暂停比赛","Paused"),570,386)
			label(loc("中途认输会计入排位战绩","Surrender counts as a loss."),640,307,19,GREY,true)
			button("pause",loc("继续比赛","Resume"),462,349,356,61,GOLD,26)
			button("surrender",loc("认输并结算","Surrender"),462,434,356,53)
	else:
		draw_texture_rect(BOWL,FULL,false)
		draw_rect(FULL,Color("0608188a"))
		match screen:
			"queue": versus()
			"recap": recap()
			"reward","shop": store_screen()
			"stats": history()
			"result": results()
			"help": help_screen()
			"reset","exit":
				var reset := screen=="reset"
				panel(loc("重开挑战？","Start over?") if reset else loc("退出游戏？","Leave the arena?"),600,330)
				label(loc("将清空当前段位、战绩和全部虚拟充值。","This clears your rank, history and all upgrades.") if reset else loc("当前进度将保存在这台电脑上。","Your progress will be saved locally."),640,345,21,GREY,true)
				button("stats" if reset else "home",loc("取消","Cancel"),429,396,190,58,GOLD)
				button("restart" if reset else "quit",loc("确认重开","Reset") if reset else loc("保存退出","Save & quit"),658,396,190,58,RED)
	if save_failed: label(loc("存档写入失败，请检查磁盘空间","Save failed. Check your disk space."),640,704,18,RED,true,6)

func panel(title: String,w:=840,h:=560):
	var x := 640.-w*.5
	var y := 360.-h*.5
	draw_rect(FULL,Color("0506198c"))
	bar(x+6,y+10,w,h,INK,22)
	bar(x-2,y-2,w+4,h+4,Color("737590"),22)
	bar(x,y,w,h,PANEL,22)
	bar(x+12,y+4,w-16,90,INK,10)
	bar(x+20,y+91,w-29,4,GOLD,2)
	fit(title,640,y+64,42,w-180,GOLD)
	for i in [-1,1]:
		for j in 3:
			bar(640+i*(w*.5-47-j*17)-10,y+27,18,45,GOLD if j==0 else Color("5b5163"),10)

func menu():
	draw_texture_rect(COVER,FULL,false)
	for i in 5:
		var v: Vector2 = [Vector2(603,82),Vector2(1032,67),Vector2(861,252),Vector2(1176,510),Vector2(669,391)][i]
		star(v,2+14*pow(maxf(0,sin(clock*3+i*5)),5),MILK)
	draw_set_transform(Vector2(55,80),-.063)
	bar(18,-17,260,31,GOLD,9)
	label(loc("F 2 P   /   猫 咪 擂 台 赛","F 2 P   /   CAT ARENA"),148,5,16,INK,true)
	var first := loc("你能坚持","HOW LONG")
	var second := loc("多久不充值？","CAN YOU STAY F2P?")
	for shadow in [true,false]:
		fit(first,12,104 if shadow else 98,84,431,Color("ba4021") if shadow else MILK,false,10)
		fit(second,-4,199 if shadow else 191,80,462,Color("b73818") if shadow else GOLD,false,10)
	poly([4,212,427,203,327,212,76,220],GOLD)
	draw_set_transform(Vector2.ZERO,0)
	var rank_text := career.rank_name(data.points)
	var gate: bool = data.gate>0
	fit(rank_text+"   "+str(data.points),69,337,24,165,ACCENTS[mini(5,data.points/100)],false)
	fit(tier(data.tier)+"  /  "+gear_name(data.tier),252,337,19,208,GREY,false)
	meter(68,349,393,data.points)
	var target := career.rank_name(career.next_rank())
	var hint := loc("下一段位  %s   /   %d 分","Next   %s   /   %d pts")%[target,career.next_rank()]
	if gate: hint = loc("%s晋级赛    守门人 VIP %d","%s qualifier   /   VIP %d guard")%[target,data.gate]
	if data.points==Career.CAP: hint = loc("已登顶   /   战绩中可重看回顾","Peak reached   /   Replay in Records")
	fit(hint,69,381,16,397,GOLD if gate else GREY,false)
	button("queue",loc("挑战晋级赛   >>","Qualify   >>") if gate else loc("开始排位     >>","Play ranked   >>"),63,402,398,71,GOLD,32)
	var price := "  ¥ %d"%Duel.COST[data.tier+1] if data.tier<Duel.TANK else "  MAX"
	button("shop",loc("虚拟充值   ","Mock Top-Up   ")+price,63,491,398,59,Color("de303f"),25)
	button("stats",loc("我的战绩","Records"),63,568,193,51,PANEL,20)
	button("help",loc("玩法与设置","How to play"),269,568,192,51,PANEL,20)
	button("language",loc("English","简体中文"),63,643,132,39,PANEL,16)
	fit(loc("单机匹配   /   实际支付 ¥ 0","Offline AI   /   No real payment"),215,669,16,261,GREY,false)
	var hint_esc := loc("Esc  保存","Esc  Save") if OS.has_feature("web") else loc("Esc  退出","Esc  Quit")
	label(hint_esc+"     v0.2.1",1178,694,15,MILK,true,4)

func versus():
	var foe := career.opponent
	var title := loc("排 位 赛     /     三 局 两 胜","RANKED   /   BEST OF THREE")
	if foe.promo: title = loc("晋级赛   /   冲击%s","PROMOTION   /   %s")%career.rank_name(career.next_rank())
	label(title,640,114,31,GOLD if foe.promo else MILK,true,7)
	for i in 2:
		var t: int = data.tier if i==0 else foe.tier
		var x := 327+626*i
		var color := BLUE if i==0 else RED
		bar(x-190,452,380,6,color,3)
		if i==1 and elapsed<.51:
			label(loc("匹配中","Searching")+".".repeat(int(elapsed*8)%4),x,368,36,MILK,true)
			continue
		cat(Vector2(x,407),t,1-i*2,color,{"scale":1.28 if t==Duel.TANK else 1.63/Duel.GEAR[t][7]})
		label(loc("我","YOU") if i==0 else foe.name,x,512,34,color,true,6)
		label(tier(t)+"    "+gear_name(t),x,554,23,MILK,true,6)
	label("VS",640,383,106,GOLD,true,12)
	var notice := loc("把对手打出圈，先拿两分！","Two knockouts win the match!")
	if foe.promo: notice = loc("击败守门人即可晋级，落败不扣分。","Beat the guard to advance. No points lost on defeat.")
	label(notice,640,647,23,MILK,true,6)

func store_screen():
	var bought := screen=="reward"
	var full: bool = data.tier==Duel.TANK and not bought
	var t: int = data.tier if bought or full else data.tier+1
	panel(loc("恭喜，实力大增！","Skill unlocked!") if bought else (loc("尊贵的董事长","Tank Commander") if full else loc("虚拟充值  /  VIP %d","Mock Top-Up  /  VIP %d")%t),860,614)
	cat(Vector2(401 if t==Duel.TANK else 426,338),t,1,BLUE,{"scale":.86 if t==Duel.TANK else .97/Duel.GEAR[t][7]})
	fit(gear_name(t),592,232,39,400,GOLD,false)
	label(loc("虚拟 ¥ %d    /    实付 ¥ 0","Virtual ¥%d    /    Real ¥0")%Duel.COST[t],595,274,24)
	fit(loc("射程 %d    击飞 %d    重量 %.2f","Reach %d   Force %d   Mass %.2f")%[Duel.GEAR[t][1],Duel.GEAR[t][2],Duel.GEAR[t][3]],595,316,18,410,GREY,false)
	line(274,362,1006,362,Color("51536b"),2)
	var perk: String = Duel.EN_PERK[t] if english else ("一炮出局。无视闪避、霸体与场外救援。" if t==Duel.TANK else Duel.PERK[t])
	if full or bought:
		label(perk,640,418,26,MILK,true)
		label(loc("您已解锁全套公平竞技服务。","Fairness package complete.") if full else loc("已自动装备。现在最难的是憋笑。","Equipped. Good luck keeping a straight face."),640,477,23,GOLD,true)
		button("queue",loc("开始排位","Play ranked"),364,554,260,64,GOLD,27)
		button("home",loc("返回大厅","Home"),655,554,260,64)
	else:
		fit(loc("输入「%s」即刻到账","Type   “%s”")%career.phrase(),640,419,26,760,GOLD)
		label(perk,640,539,21,MILK,true)
		button("back",loc("算了，我靠技术   [Esc]","I'll rely on skill   [Esc]"),473,573,334,51,PANEL,19)
	label(loc("纯虚拟道具  /  无真实支付  /  升级后持续生效，重开挑战可清空","No real payment. Upgrades last until you reset your run."),640,699,16,MILK,true,4)


func results():
	var won: bool = score[0]==2
	var foe := career.opponent
	var title := loc("胜 利 ！","Victory!") if won else loc("惜 败 ...","Defeat")
	if foe.promo: title = loc("晋级成功！","Promoted!") if won else loc("晋级失败","Promotion denied")
	panel(title,796,583)
	label(loc("我","YOU"),421,239,30,BLUE,true)
	label("%d   :   %d"%score,640,253,65,MILK,true)
	fit(foe.name,857,239,26,219,RED,true,1)
	label(gear_name(data.tier),421,278,20,GREY,true)
	label(gear_name(foe.tier),857,278,20,GREY,true)
	bar(339,306,602,87,INK)
	label(career.rank_name(data.points)+"   "+str(data.points),501,353,25,GOLD,true)
	label(loc("%+d    /    %d 连胜","%+d   /   Streak %d")%[gain,data.streak],806,353,23,BLUE if won else RED,true)
	meter(367,369,540,data.points)
	fit(foe.name+"  >  “"+quote+"”",640,452,22,710,MILK)
	var s := loc("系统判定双方实力相当，比赛绝对公平。","Our system confirms a perfectly fair match.") if won else loc("温馨提示，您还有很大的付费空间。","You still have plenty of room to spend.")
	if data.tier<foe.tier and won: s=loc("未检测到作弊行为，已向 VIP 发放安慰金。","No cheats found. VIP compensation sent.")
	if data.gate>0: s=loc("下一场晋级赛   /   守门人 VIP %d","Next up: VIP %d promotion guard")%data.gate
	fit(s,640,499,20,700,GREY)
	button("queue",loc("挑战晋级赛","Qualify") if data.gate else loc("再来一把","Play again"),318,551,222,59,GOLD,25)
	button("shop",loc("虚拟充值","Mock Top-Up"),560,551,192,59,RED)
	button("home",loc("返回大厅","Home"),774,551,186,59)

func history():
	panel(loc("我的战绩","Records"),902,646)
	fit(loc("%s   %d 分     /     %d 胜   %d 负     /     零氪最高 %d 分","%s   %d pts   /   %d W   %d L   /   F2P best   %d")%[career.rank_name(data.points),data.points,data.wins,data.losses,data.free_best],640,181,24,792)
	var time_text := duration(data.first) if data.first>=0 else duration(int(data.seconds))+loc("  仍在坚持"," and counting")
	fit(loc("零氪 %s    |    打开商城 %d 次    |    虚拟 ¥ %d    |    赞美 %d 次","F2P %s   |   Shop visits %d   |   Virtual ¥%d   |   Praise x%d")%[time_text,data.visits,data.paid,data.tier],640,224,18,789,GOLD)
	bar(250,251,780,38,INK)
	var titles := ["Score","My gear","Rival","Rival gear","Points"] if english else ["结果","我的装备","对手","对方装备","排位分"]
	for i in 5:
		label(titles[i],[305,449,632,815,969][i],277,17,GREY,true)
	if data.history.is_empty(): label(loc("打完第一场排位赛，战绩就会出现在这里。","Play your first match to see results."),640,427,22,GREY,true)
	for i in data.history.size():
		var row = data.history[i]
		var y: int = 317+i*34
		var id := Career.NAMES.find(row[0]) if row[0] is String else int(row[0])
		label(row[2],305,y,19,BLUE if row[4] else RED,true)
		fit(gear_name(int(row[5])),449,y,17,160)
		fit(career.name_for(id) if id>=0 else str(row[0]),632,y,17,165)
		fit(gear_name(int(row[1])),815,y,17,160)
		label("%+d"%int(row[3]),969,y,19,GOLD,true)
	button("home",loc("返回大厅","Home"),283,597,209,52,GOLD)
	if not data.finish.is_empty(): button("replay",loc("登顶回顾","Replay recap"),516,597,239,52,RED)
	button("reset",loc("重开挑战","Reset run"),780,597,211,52)

func help_screen():
	panel(loc("玩法与设置","How to play"),876,616)
	var rows = [
		["Win","Knock your rival out twice. The ring shrinks after 14s."],
		["Move","WASD or arrows. Aim is automatic."],
		["Attack","J or left click. Hold to attack in range."],
		["Dash","Space or right click. Tank shells cannot be dodged."],
		["Rank","Win +28, streak +35, loss -12. Reach High King at 600."],
		["Guards","Each rank has a fixed VIP rival. Beat them to advance."],
		["Offline","AI rivals. Esc pauses. F11 toggles fullscreen. Autosave."]
	] if english else [
		["胜负","先把对手打出圈两次就赢。14 秒后擂台会缩小。"],
		["移动","W A S D 或方向键。角色会自动朝向对手。"],
		["攻击","J 或鼠标左键。单击立刻出手，长按进入射程就打。"],
		["闪避","空格或鼠标右键。短暂无敌，坦克炮弹除外。"],
		["排位","胜 +28，三连胜起 +35，负 −12。600 分登顶最强王者。"],
		["晋级","守门人档位由目标段位决定。打赢晋级，失败不扣分。"],
		["单机","全员 AI 对手。Esc 暂停，F11 切换全屏。自动保存。"]]
	for i in rows.size():
		label(rows[i][0],290,205+i*52,21,GOLD)
		fit(rows[i][1],383,205+i*52,21,628,MILK,false)
	button("home",loc("返回大厅","Home"),295,572,205,54,GOLD)
	button("sound",loc("音效   ","Sound   ")+(loc("开","On") if data.sound else loc("关","Off")),532,572,205,54)
	button("language",loc("English","简体中文"),767,572,213,54)

func recap():
	var f: Dictionary = data.finish
	var page := mini(2,int(elapsed/4))
	var t := elapsed-page*4.
	var title := [loc("最强王者","HIGH KING"),loc("第一次低头","The first top-up"),loc("您的公平竞技账单","Your fair play bill")][page] as String
	panel(title,908,642)
	for i in 3:
		bar(334+i*207,154,198,6,Color("3b4058"),2)
		var pct := clampf((elapsed-4*i)/4,0.,1.)
		if pct>.01: bar(334+i*207,154,198*pct,6,GOLD,2)
	if page<2:
		var first := page==0
		var level: int = f.tier if first else 0
		cat(Vector2(613,396),level,1,BLUE,{"scale":.98 if level==6 else 1.35/Duel.GEAR[level][7]})
		for i in 15:
			var x := 316+i*46
			var y := 193+fmod(i*47.+clock*73,202.)
			if absf(x-640)>170: star(Vector2(x,y),8+sin(i+t*5)*4,GOLD,4,.33,t)
		if first:
			fit(loc("%d 胜   %d 负     /     耗时 %s","%d wins   %d losses   /   %s to the top")%[f.wins,f.losses,duration(int(f.seconds))],640,468,34,804,GOLD)
			label(loc("晋级赛被拦下 %d 次。系统坚称匹配非常公平。","Denied promotion %d times. Absolutely fair, says the system.")%f.denied,640,528,22,MILK,true)
		elif f.first<0:
			label(loc("全程零氪登顶！","F2P all the way!"),640,468,35,GOLD,true)
			label(loc("商业化策划已被开除。","The monetization team has been fired."),640,528,22,MILK,true)
		else:
			label(loc("零氪坚持了  %s","You stayed F2P for  %s")%duration(int(f.first)),640,468,35,GOLD,true)
			var line2 := loc("首充前输了 %d 场，终于夸了开发者。","After %d losses, you finally praised the dev.")%f.first_losses
			if f.first_losses<0: line2=loc("旧版存档没有记录首充前的败场数。","Your old save did not record losses before the first top-up.")
			label(line2,640,528,22,MILK,true)
		button("skip",loc("跳至账单","Skip to bill"),517,590,246,53,GOLD,21)
	else:
		var heads := ["VIP","Elapsed","Losses so far","Virtual"] if english else ["档位","充值时刻","当时累计败场","虚拟金额"]
		for i in 4: label(heads[i],350+i*192,205,18,GREY,true)
		for level in range(1,int(f.tier)+1):
			var y := 212+level*38
			var when := duration(int(f.first)) if level==1 else "—"
			var losses := "—"
			for row in f.purchases:
				if int(row[0])==level:
					when = duration(int(row[1]))
					losses = str(int(row[2]))
			if level%2==0: bar(275,y-27,729,36,INK,5)
			label("VIP %d"%level,350,y,21,GOLD,true)
			label(when,542,y,21,MILK,true)
			label(losses,734,y,21,MILK,true)
			label("¥ %d"%Duel.COST[level],926,y,21,MILK,true)
		fit(loc("累计虚拟 ¥ %d     /     实付 ¥ 0     /     赞美 %d 次","Virtual ¥%d    /    Paid ¥0    /    Praised the dev %d times")%[f.paid,f.tier],640,496,25,785,GOLD)
		fit(loc("“我充值之后，玩这个游戏最难的是憋笑。”","“After I topped up, the hardest part was keeping a straight face.”"),640,549,22,795)
		button("close_recap",loc("返回大厅","Home"),517,590,246,53,GOLD,21)
