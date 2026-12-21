extends "res://game/painter.gd"
const BOWL = preload("res://art/bowl.png")

func ground_fx(c: Duel.Cat, col: Color, ready: bool):
	var pos := floor_point(c.p)
	var gear: Array = Duel.GEAR[c.tier]
	var r: float = gear[1]
	var aim := c.aim.angle()
	var arc: float = gear[6]
	var strike := c.wind>0 or c.swing>0
	oval(pos,49,15,Color("0a0a1a9f"))
	oval(pos,44,14,Color("0a0a1a50"),4,col)
	if c.guard > 0: oval(pos-Vector2(0,61),75,88,Color("fff89040"),4,GOLD)
	if strike or ready:
		draw_set_transform(pos,0,FLAT)
		var pts := PackedVector2Array([Vector2.ZERO])
		for i in 65:
			pts.append(Vector2.from_angle(aim-arc+arc*2*i/64)*r)
		var glow := Color(col,.12 if ready else .3)
		if c.swing>0: glow = Color(MILK,c.swing*1.4)
		if arc>=PI: draw_circle(Vector2.ZERO,r,glow)
		else: draw_colored_polygon(pts,glow)
		ring(Vector2.ZERO,r,6 if strike else 3,Color(col,.94 if strike else .51),aim-arc,aim+arc)
		if c.swing>0:
			ring(Vector2.ZERO,r*(1.0-c.swing),c.swing*68,MILK,aim-arc,aim+arc)
		draw_set_transform(Vector2.ZERO,0)

func fighter(c: Duel.Cat, col: Color, out: float, is_you: bool):
	var pos := floor_point(c.p)
	var dir := 1. if c.aim.x>=0 else -1.
	var sc := 1.
	if out>0:
		pos += c.p.normalized()*FLAT*out*210 + Vector2(0,out*out*420-240*out)
		sc = maxf(.04,1-out)
	var move := clampf(c.v.length()/310,0,1)*sin(clock*23.)
	cat(pos,c.tier,dir,col,{"walk":move,"swing":c.swing*4.87,"wind":1.-c.wind/Duel.GEAR[c.tier][4] if c.wind>0 else 0.,"hurt":c.stun>0 or out>0,"rot":dir*(out*9+c.dash*1.7-c.stun*.65),"scale":sc})
	if out>0: return
	var mark := pos-Vector2(0,(116 if c.tier==0 else 137)*Duel.GEAR[c.tier][7]+6)
	if mark.y>105:
		poly([mark.x-9,mark.y-10,mark.x+9,mark.y-10,mark.x,mark.y],col,2)
		if is_you: label("我",mark.x,mark.y-15,17,MILK,true,5)
	if c.cd>0:
		var gear: Array = Duel.GEAR[c.tier]
		bar(pos.x-25,pos.y+20,50,5,INK,1)
		bar(pos.x-25,pos.y+20,maxf(2,50*(1-c.cd/(gear[4]+gear[5]))),5,col,1)

func header(c: Duel.Cat, col: Color, x: float, side: int, who: String, points: int):
	bar(x,20,374,71,INK)
	bar(x+5,20,371,4,col,1)
	bar(x+11,31,83,50,col,8)
	label("零氪" if c.tier==0 else "VIP%d"%c.tier,x+53,64,22,INK,true)
	label(who,x+107,54,23,MILK)
	label(Duel.GEAR[c.tier][0]+("   救援 ×%d"%c.rescues if c.tier>=4 else ""),x+107,79,16,col)
	for i in 2:
		var p := Vector2(640+side*(114+i*48),55)
		star(p,24,INK,5,.57)
		star(p,19,GOLD if i<points else Color("5c6078"),5,.57)

func paint_match(d: Duel, state: String, t: float, scores: Array, opponent: String, effects: Array):
	draw_texture_rect(BOWL,Rect2(0,0,1280,720),false)
	platform(d.radius)
	for c in [d.a,d.b]:
		ground_fx(c,BLUE if c==d.a else RED,state=="ready")
	var order := [d.a,d.b] if d.a.p.y<d.b.p.y else [d.b,d.a]
	for c in order:
		var falling: bool = state=="round" and ((d.winner==0 and c==d.b) or (d.winner==1 and c==d.a))
		if not falling or t<.83: fighter(c,BLUE if c==d.a else RED, t*1.19 if falling else 0., c==d.a)
	for e in effects:
		if e.text=="coin":
			var w := 3.+absf(sin(e.life*18))*10
			oval(e.p,w,14,GOLD,3)
			oval(e.p,w*.58,10,Color("ef8623"))
			star(e.p-Vector2(2,8),6,MILK)
		elif e.text=="":
			line(e.p.x,e.p.y,e.p.x-e.v.x*.052,e.p.y-e.v.y*.052,e.color,maxf(e.life*12,1))
		else:
			label(e.text,e.p.x,e.p.y,36,e.color,true,9)
	header(d.a,BLUE,44,-1,"我",scores[0])
	header(d.b,RED,862,1,opponent,scores[1])
	bar(551,16,178,80,INK,14)
	label("第 %d 回合"%mini(3,1+scores[0]+scores[1]-int(state=="round")),640,51,24,GOLD,true)
	label(("缩圈中！" if d.age>14 else "%d 秒后缩圈"%ceili(14.-d.age)),640,78,17,RED if d.age>14 else MILK,true)
	bar(194,656,898,50,INK)
	label("WASD   移动",295,688,19,MILK,true)
	label("J   长按挥击",486,688,19,MILK,true)
	label("空格   闪避",669,688,19,BLUE if d.a.dash_cd<=0 else GREY,true)
	bar(740,673,119,13,Color("494d63"),5)
	var fraction := 1.-d.a.dash_cd/Duel.DASH_CD
	if fraction>.05: bar(740,673,119*fraction,13,BLUE,5)
	label("Esc   暂停",969,688,19,MILK,true)
	if state=="ready":
		label("把对手打出圈！",640,220,43,GOLD,true,10)
	elif state=="battle" and t<.46:
		label("开打！",640,222,65,GOLD,true,10)
	elif state=="round" and t>.26:
		bar(394,291,492,131,INK,34)
		label("击 飞 ！" if d.winner==0 else "出 局 ！",640,375,61,GOLD if d.winner==0 else RED,true,6)
		label("%d    :    %d"%scores,640,474,52,MILK,true,9)
