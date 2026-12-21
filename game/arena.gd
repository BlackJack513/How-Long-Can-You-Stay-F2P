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
	if c.tier==Duel.TANK: return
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

func fighter(c: Duel.Cat, col: Color, out: float, is_you: bool, entry_time: float):
	var pos := floor_point(c.p)
	var dir := 1. if c.aim.x>=0 else -1.
	var sc := 1.
	if c.tier==Duel.TANK:
		pos.x -= dir*210*pow(maxf(0,1.-entry_time/.63),2)
		sc = .93
	if out>0:
		pos += c.p.normalized()*FLAT*out*210 + Vector2(0,out*out*420-240*out)
		sc = maxf(.04,1-out)
	var move := clampf(c.v.length()/310,0,1)*sin(clock*23.)
	cat(pos,c.tier,dir,col,{"walk":move,"swing":c.swing*4.87,"wind":1.-c.wind/Duel.GEAR[c.tier][4] if c.wind>0 else 0.,"hurt":c.stun>0 or out>0,"rot":dir*(out*9+c.dash*1.7-c.stun*.65),"scale":sc})
	if out>0: return
	var mark := pos-Vector2(0,186 if c.tier==Duel.TANK else (116 if c.tier==0 else 137)*Duel.GEAR[c.tier][7]+6)
	if mark.y>105:
		poly([mark.x-9,mark.y-10,mark.x+9,mark.y-10,mark.x,mark.y],col,2)
		if is_you: label(loc("我","YOU"),mark.x,mark.y-15,17,MILK,true,5)
	if c.cd>0:
		var gear: Array = Duel.GEAR[c.tier]
		bar(pos.x-25,pos.y+20,50,5,INK,1)
		bar(pos.x-25,pos.y+20,maxf(2,50*(1-c.cd/(gear[4]+gear[5]))),5,col,1)

func header(c: Duel.Cat, col: Color, x: float, side: int, who: String, points: int):
	bar(x,20,374,71,INK)
	bar(x+5,20,371,4,col,1)
	bar(x+11,31,83,50,col,8)
	label(loc("零氪","F2P") if c.tier==0 else "VIP%d"%c.tier,x+53,64,22,INK,true)
	label(who,x+107,54,23,MILK)
	var perk := loc("  救援 ×%d","  Saves x%d")%c.rescues if c.tier>=4 else ""
	if c.protected_rank: perk=loc("  无限救援","  Infinite saves")
	fit(gear_name(c.tier)+perk,x+107,79,16,250,col,false)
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
		if not falling or (t<.83 and not d.exploded):
			fighter(c,BLUE if c==d.a else RED, t*1.19 if falling else 0., c==d.a, t if state=="ready" else 1.)
	if d.shooter!=null:
		cannon_fx(d,t)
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
	header(d.a,BLUE,44,-1,loc("我","YOU"),scores[0])
	header(d.b,RED,862,1,opponent,scores[1])
	bar(551,16,178,80,INK,14)
	label(loc("第 %d 回合","ROUND %d")%mini(3,1+scores[0]+scores[1]-int(state=="round")),640,51,24,GOLD,true)
	label((loc("缩圈中！","Shrinking!") if d.age>14 else loc("%d 秒后缩圈","Shrinks in %ds")%ceili(14.-d.age)),640,78,17,RED if d.age>14 else MILK,true)
	bar(194,656,898,50,INK)
	label(loc("WASD   移动","WASD   Move"),295,688,19,MILK,true)
	label(loc("J   长按攻击","J   Hold to hit"),486,688,19,MILK,true)
	label(loc("空格   闪避","Space   Dash"),669,688,19,BLUE if d.a.dash_cd<=0 else GREY,true)
	bar(740,673,119,13,Color("494d63"),5)
	var fraction := 1.-d.a.dash_cd/Duel.DASH_CD
	if fraction>.05: bar(740,673,119*fraction,13,BLUE,5)
	label(loc("Esc   暂停","Esc   Pause"),969,688,19,MILK,true)
	if state=="ready":
		var tip := loc("把对手打出圈！","Knock them out!")
		if d.b.protected_rank: tip=loc("对手享有无限救援","Rival has infinite saves")
		if d.a.tier==Duel.TANK: tip=loc("按住 J 开炮！","Hold J to fire!")
		fit(tip,640,183,38,475,GOLD,true,9)
	elif state=="battle" and t<.46:
		label(loc("开打！","FIGHT!"),640,182,65,GOLD,true,10)
	elif state=="round" and t>.26:
		bar(394,291,492,131,INK,34)
		label(loc("击 飞 ！","K.O.!") if d.winner==0 else loc("出 局 ！","OUT!"),640,375,61,GOLD if d.winner==0 else RED,true,6)
		label("%d    :    %d"%scores,640,474,52,MILK,true,9)

func cannon_fx(d: Duel,t: float):
	var target := d.b if d.shooter==d.a else d.a
	var end := floor_point(target.p)-Vector2(0,64)
	if d.exploded:
		if t>.58: return
		var r := 135.*(1.-t/.58)
		star(end,r*1.7,Color("fc542d"),15,.56,t)
		star(end,r*1.25,GOLD,11,.61,-t)
		star(end,r,MILK,8,.54,t)
		ring(end,78+t*346,8,Color(MILK,1-t/.58))
	else:
		var side := 1. if d.shooter.aim.x>=0 else -1.
		var recoil := d.shooter.swing*4.87
		var start := floor_point(d.shooter.p)+Vector2(side*(188.-35*recoil),-99.+4*recoil)*.93
		var p := start.lerp(end,1.-d.shell_time/d.shell_duration)
		draw_line(start,p,RED,21,true)
		draw_line(start,p,GOLD,10,true)
		star(start,42,GOLD,9)
		star(start,29,MILK,6)
		draw_circle(p,15,INK)
		draw_circle(p,11,GOLD)
		draw_circle(p,6,MILK)
