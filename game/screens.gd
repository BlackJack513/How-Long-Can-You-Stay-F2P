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
	label(title,x+w*.5,y+h*.5+sz*.34,sz,ink,true)

func tier(t: int) -> String:
	return "零氪" if t==0 else "VIP %d"%t

func duration(s: int) -> String:
	return "%02d:%02d"%[s/60,s%60]

func meter(x,y,w,pts):
	var color: Color = ACCENTS[clampi(pts/100,0,5)]
	bar(x,y,w,10,Color("4a4c65"),3)
	if pts%100>0 or pts==500:
		bar(x,y,w*(pts%100)/100. if pts<500 else w,10,color,3)

func _draw():
	buttons.clear()
	if screen=="home":
		menu()
	elif screen in ["ready","round","pause","battle"]:
		position = Vector2(randf_range(-shake,shake),randf_range(-shake,shake)) if shake>0 and screen!="pause" else Vector2.ZERO
		paint_match(duel,screen,elapsed,score,career.opponent.name,effects)
		if screen=="pause":
			panel("暂停比赛",570,386)
			label("中途认输会计入排位战绩",640,307,19,GREY,true)
			button("pause","继续比赛",462,349,356,61,GOLD,26)
			button("surrender","认输并结算",462,434,356,53)
	else:
		draw_texture_rect(BOWL,FULL,false)
		draw_rect(FULL,Color("0608188a"))
		match screen:
			"queue": versus()
			"reward","shop": store_screen()
			"stats": history()
			"result": results()
			"help": help_screen()
			"reset","exit":
				var reset := screen=="reset"
				panel("重开挑战？" if reset else "退出游戏？",600,330)
				label("将清空当前段位、战绩和全部虚拟充值。" if reset else "当前进度将保存在这台电脑上。",640,345,21,GREY,true)
				button("stats" if reset else "home","取消",429,396,190,58,GOLD)
				button("restart" if reset else "quit","确认重开" if reset else "保存退出",658,396,190,58,RED)
	if save_failed: label("存档写入失败，请检查磁盘空间",640,704,18,RED,true,6)

func panel(title: String,w:=840,h:=560):
	var x := 640.-w*.5
	var y := 360.-h*.5
	draw_rect(FULL,Color("0506198c"))
	bar(x+6,y+10,w,h,INK,22)
	bar(x-2,y-2,w+4,h+4,Color("737590"),22)
	bar(x,y,w,h,PANEL,22)
	bar(x+12,y+4,w-16,90,INK,10)
	bar(x+20,y+91,w-29,4,GOLD,2)
	label(title,640,y+64,42,GOLD,true)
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
	label("F 2 P   /   猫 咪 擂 台 赛",148,5,16,INK,true)
	label("你能坚持",12,104,84,Color("ba4021"),false,12)
	label("你能坚持",12,98,84,MILK,false,10)
	label("多久不充值？",-4,199,80,Color("b73818"),false,14)
	label("多久不充值？",-4,191,80,GOLD,false,10)
	poly([4,212,427,203,327,212,76,220],GOLD)
	draw_set_transform(Vector2.ZERO,0)
	var rank_text := career.rank_name(data.points)
	label(rank_text,70,338,26,ACCENTS[data.points/100])
	label("%d 分"%data.points,143,337,21)
	label(tier(data.tier)+"   /   "+Duel.GEAR[data.tier][0],266,337,19,GREY)
	meter(68,355,393,data.points)
	button("queue","开始排位     >>",63,397,398,76,GOLD,34)
	button("shop","虚拟充值    "+("  ¥ %d"%Duel.COST[data.tier+1] if data.tier<5 else "  MAX"),63,491,398,59,Color("de303f"),25)
	button("stats","我的战绩",63,568,193,51,PANEL,20)
	button("help","玩法与设置",269,568,192,51,PANEL,20)
	label("单机模拟匹配    /    实际支付 ¥ 0",62,677,16,GREY)
	label("Esc  退出",377,677,16,GREY)
	label("v0.1.0",1219,697,14,MILK,true,4)

func versus():
	var foe := career.opponent
	label("排 位 赛     /     三 局 两 胜",640,119,25,MILK,true,7)
	for i in 2:
		var t: int = data.tier if i==0 else foe.tier
		var x := 327+626*i
		var color := BLUE if i==0 else RED
		bar(x-190,452,380,6,color,3)
		if i==1 and elapsed<.51:
			label("匹配中"+".".repeat(int(elapsed*8)%4),x,368,36,MILK,true)
			continue
		cat(Vector2(x,407),t,1-i*2,color,{"scale":1.63/Duel.GEAR[t][7]})
		label("我" if i==0 else foe.name,x,512,34,color,true,6)
		label(tier(t)+"    "+Duel.GEAR[t][0],x,554,23,MILK,true,6)
	label("VS",640,383,106,GOLD,true,12)
	label("把对手打出圈，先拿两分！",640,647,23,MILK,true,6)

func store_screen():
	var bought := screen=="reward"
	var full: bool = data.tier==5 and not bought
	var t: int = data.tier if bought or full else data.tier+1
	panel("恭喜，实力大增！" if bought else ("尊贵的董事长" if full else "虚拟充值  /  VIP %d"%t),860,614)
	cat(Vector2(426,338),t,1,BLUE,{"scale":.97/Duel.GEAR[t][7]})
	label(Duel.GEAR[t][0],592,232,39,GOLD)
	label("虚拟 ¥ %d    /    实付 ¥ 0"%Duel.COST[t],595,274,24)
	label("射程 %d    击飞 %d    重量 %.2f"%[Duel.GEAR[t][1],Duel.GEAR[t][2],Duel.GEAR[t][3]],595,316,18,GREY)
	line(274,362,1006,362,Color("51536b"),2)
	if full or bought:
		label(Duel.PERK[t],640,418,26,MILK,true)
		label("您已解锁全套公平竞技服务。" if full else "已自动装备。现在最难的是憋笑。",640,477,23,GOLD,true)
		button("queue","开始排位",364,554,260,64,GOLD,27)
		button("home","返回大厅",655,554,260,64)
	else:
		label("输入「"+Duel.PRAISE[t]+"」即刻到账",640,419,26,GOLD,true)
		label(Duel.PERK[t],640,539,21,MILK,true)
		button("back","算了，我靠技术   [Esc]",473,573,334,51,PANEL,19)
	label("纯虚拟道具  /  无真实支付  /  升级后持续生效，重开挑战可清空",640,699,16,MILK,true,4)

func results():
	var won: bool = score[0]==2
	var rank_now := career.rank_name(data.points)
	var promotion := gain>0 and rank_now != career.rank_name(data.points-gain)
	var title := ("零氪登顶！" if data.tier==0 else "王者登顶！") if data.points==500 and promotion else ("胜 利 ！" if won else "惜 败 ...")
	panel(title,796,583)
	label("我",421,239,30,BLUE,true)
	label("%d   :   %d"%score,640,253,65,MILK,true)
	label(career.opponent.name,857,239,26,RED,true)
	label(Duel.GEAR[data.tier][0],421,278,20,GREY,true)
	label(Duel.GEAR[career.opponent.tier][0],857,278,20,GREY,true)
	bar(339,306,602,87,INK)
	label(("晋级！ " if promotion else "")+rank_now+"   %d 分"%data.points,501,353,25,GOLD,true)
	label("%+d    /    %d 连胜"%[gain,data.streak],806,353,23,BLUE if won else RED,true)
	meter(367,369,540,data.points)
	label(career.opponent.name+"  >  “"+quote+"”",640,452,22,MILK,true)
	var s := "系统判定双方实力相当，比赛绝对公平。" if won else "温馨提示，您还有很大的付费空间。"
	if data.tier < career.opponent.tier and won: s = "未检测到作弊行为，已向 VIP 发放安慰金。"
	if data.tier==5 and not won: s = "您的对手可能偷偷练过。"
	if promotion and data.points==500: s = "商业化策划已被开除。" if data.tier==0 else "您是一位优秀的消费者。"
	label(s,640,499,20,GREY,true)
	button("queue","再来一把",318,551,222,59,GOLD,25)
	button("shop","虚拟充值",560,551,192,59,RED)
	button("home","返回大厅",774,551,186,59)

func history():
	panel("我的战绩",902,646)
	label("%s   %d 分     /     %d 胜   %d 负     /     零氪最高 %d 分"%[career.rank_name(data.points),data.points,data.wins,data.losses,data.free_best],640,181,24,MILK,true)
	var time_text := duration(data.first) if data.first>=0 else duration(int(data.seconds))+"  仍在坚持"
	label("零氪 %s    |    打开商城 %d 次    |    虚拟 ¥ %d    |    赞美 %d 次"%[time_text,data.visits,data.paid,data.tier],640,224,18,GOLD,true)
	bar(250,251,780,38,INK)
	for i in 5:
		label(["结果","我的装备","对手","对方装备","排位分"][i],[305,449,632,815,969][i],277,17,GREY,true)
	if data.history.is_empty(): label("打完第一场排位赛，战绩就会出现在这里。",640,427,22,GREY,true)
	for i in data.history.size():
		var row = data.history[i]
		var y: int = 317+i*34
		label(row[2],305,y,19,BLUE if row[4] else RED,true)
		label(Duel.GEAR[int(row[5])][0],449,y,17,MILK,true)
		label(row[0],632,y,17,MILK,true)
		label(Duel.GEAR[int(row[1])][0],815,y,17,MILK,true)
		label("%+d"%int(row[3]),969,y,19,GOLD,true)
	button("home","返回大厅",393,597,239,52,GOLD)
	button("reset","重开挑战",663,597,222,52)

func help_screen():
	panel("玩法与设置",876,616)
	var rows = [
		["胜负","先把对手打出圈两次就赢。14 秒后擂台会缩小。"],
		["移动","W A S D  或方向键。角色会自动朝向对手。"],
		["挥击","J 或鼠标左键。单击立刻出手，长按进入射程就打。"],
		["闪避","空格或鼠标右键。朝移动方向突进，短暂无敌。"],
		["排位","胜 +28，三连胜起 +35，负 −12。500 分登顶王者。"],
		["对手","全部由本地 AI 扮演，虚拟充值会影响匹配与装备。"],
		["窗口","Esc 暂停或返回，F11 切换全屏。进度自动保存。"]]
	for i in rows.size():
		label(rows[i][0],290,205+i*52,21,GOLD)
		label(rows[i][1],383,205+i*52,21,MILK)
	button("home","返回大厅",383,572,236,54,GOLD)
	button("sound","音效   "+("开" if data.sound else "关"),653,572,236,54)
