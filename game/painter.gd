extends Node2D

const Duel = preload("res://game/duel.gd")
const INK = Color("0b0c1b")
const GOLD = Color("ffcb24")
const MILK = Color("fff5dc")
const RED = Color("ff4944")
const BLUE = Color("47caff")
const GREY = Color("acb3cd")
const PANEL = Color("191c34")
const ORIGIN = Vector2(640,386)
const FLAT = Vector2(1,0.495)
const ACCENTS = [Color("fda773"),Color("dfecff"),Color("ffcc22"),Color("33f2e7"),Color("cf96ff"),Color("ff6068")]
var font: Font
var heavy: Font
var clock := 0.0
var english := false

func loc(zh: String,en: String) -> String:
	return en if english else zh

func gear_name(t: int) -> String:
	return Duel.EN_GEAR[t] if english else Duel.GEAR[t][0]

func fit(s: String, x: float, y: float, sz: int, width: float, col:=MILK, centered:=true, edge:=0):
	var actual := int(minf(sz,sz*width/maxf(1,heavy.get_string_size(s,0,-1,sz).x)))
	label(s,x,y,actual,col,centered,edge)

func setup_fonts():
	if OS.has_feature("web"):
		font = load("res://art/web-fonts/Regular.otf")
		heavy = load("res://art/web-fonts/Bold.otf")
		return
	var normal := SystemFont.new()
	normal.font_names = ["Microsoft YaHei","Noto Sans CJK SC","PingFang SC","SimHei"]
	var bold := SystemFont.new()
	bold.font_names = normal.font_names
	bold.font_weight = 900
	font = normal
	heavy = bold

func label(s: String,x: float,y: float,size: int, col: Color=MILK, center:=false, edge:=0, bold:=true):
	var f := heavy if bold else font
	var at := Vector2(x,y)
	if center: at.x -= f.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x/2
	if edge > 0: draw_string_outline(f,at,s,0,-1,size,edge,INK)
	draw_string(f,at,s,0,-1,size,col)

func poly(points: Array, c: Color, line:=0.0, stroke:=INK):
	var p := PackedVector2Array()
	for i in range(0,points.size(),2):
		p.append(Vector2(points[i],points[i+1]))
	draw_colored_polygon(p,c)
	if line > 0:
		p.append(p[0])
		draw_polyline(p,stroke,line,true)

func bar(x,y,w,h,color,skew:=12):
	poly([x+skew,y,x+w,y,x+w-skew,y+h,x,y+h],color)

func oval(p: Vector2,xr: float,yr: float, col: Color, border:=0.0, edge:=INK):
	var points := PackedVector2Array()
	for i in 40:
		points.append(p+Vector2.from_angle(i*TAU/40)*Vector2(xr,yr))
	draw_colored_polygon(points,col)
	if border > 0:
		points.append(points[0])
		draw_polyline(points,edge,border,true)

func star(p: Vector2,r: float, color: Color, n:=4, inner:=0.32, rot:=0.0):
	var pts := PackedVector2Array()
	for i in n*2:
		pts.append(p+Vector2.from_angle(i*PI/n+rot-PI/2)*r*(inner if i%2 else 1.0))
	draw_colored_polygon(pts,color)

func line(x,y,x2,y2,col,width):
	draw_line(Vector2(x,y),Vector2(x2,y2),col,width,true)

func ring(p: Vector2, r: float, width: float, color: Color, start:=0., end:=TAU):
	draw_arc(p,r,start,end,96,color,width,true)

func floor_point(p: Vector2) -> Vector2:
	return ORIGIN + p*FLAT

func platform(radius: float):
	var r := maxf(radius,5)
	var rim := GOLD if radius > 480 else RED.lerp(GOLD,0.5+0.5*sin(clock*17))
	draw_set_transform(ORIGIN+Vector2(0,28),0,FLAT)
	draw_circle(Vector2.ZERO,r+20,INK)
	ring(Vector2.ZERO,r+9,14,Color("484668"))
	for i in 36:
		ring(Vector2.ZERO,r+9,10,INK,i*TAU/36,i*TAU/36+0.053)
	draw_set_transform(ORIGIN,0,FLAT)
	draw_circle(Vector2.ZERO,r+18,INK)
	ring(Vector2.ZERO,r+6,16,rim)
	for i in 70:
		var a := i*TAU/70.
		ring(Vector2.ZERO,r+6,16,INK,a,a+0.043)
	draw_circle(Vector2.ZERO,r,Color("343957"))
	ring(Vector2.ZERO,r-1,5,MILK)
	# Concentric canvas markings and divided team corners.
	if r > 85:
		draw_circle(Vector2.ZERO,r-25,Color("414765"))
		ring(Vector2.ZERO,r-25,3,Color("6a718e"))
		for i in range(-8,9):
			var d := i*60.
			if absf(d) >= r-25: continue
			var t := sqrt((r-25)**2-d*d)
			line(d,-t,d,t,Color("ffffff10"),2)
			line(-t,d,t,d,Color("ffffff10"),2)
		for j in 2:
			var col := [RED,BLUE][j] as Color
			ring(Vector2.ZERO,r-15,16,col,j*PI-.53,j*PI+.53)
			if r > 340:
				for i in 3:
					var x := (r-62-i*27)*(1-j*2)
					var k := (1-j*2)*20
					poly([x,-48,x-k,0,x,48,x-k*.7,48,x-k*1.7,0,x-k*.7,-48],Color(col,0.45))
	if r > 180:
		var stamp := Color("303650")
		ring(Vector2.ZERO,158,9,stamp)
		ring(Vector2.ZERO,145,3,stamp)
		poly([-93,-85,-42,-61,0,-68,42,-61,93,-85,88,10,65,53,0,79,-65,53,-88,10],stamp)
		poly([-47,-10,-43,-42,0,-8,43,-42,47,-10,0,11],Color("515878"))
		star(Vector2(0,34),19,Color("515878"),5,.52)
		for i in [-1,1]:
			star(Vector2(i*118,0),15,stamp,5,.52)
	draw_set_transform(Vector2.ZERO,0)

func weapon(level: int, at: Vector2, angle: float, scale2: Vector2):
	draw_set_transform(at,angle,scale2)
	if level == 0:
		poly([-13,-6,66,-12,73,-9,74,7,66,11,-13,5],Color("bc6031"),4)
		poly([-6,-4,66,-10,70,-4,24,-1],Color("ffcb75"))
		line(40,5,64,3,Color("763322"),2)
		oval(Vector2(68,-1),6,10,Color("ffcd80"),2)
		for i in 3: line(13+i*5,-7,16+i*5,6,MILK,3)
	else:
		var accent: Color = [GOLD,GOLD,BLUE,Color("b787ff"),RED,Color("fff47d")][level]
		line(-18,0,83,0,INK,19)
		line(-18,0,83,0,Color("88432f"),11)
		for i in 6: line(9+i*8,-6,14+i*8,6,GOLD,3)
		if level == 2:
			oval(Vector2(83,0),35,29,accent,5)
			for i in 4:
				oval(Vector2(100,i*15-24),17,10,GOLD,3)
			oval(Vector2(76,-20),12,20,Color("fff18a"),4)
		else:
			poly([55,-36,67,-46,102,-46,114,-33,114,34,104,44,66,44,55,34],GOLD,5)
			poly([57,-31,111,-31,111,30,57,30],Color("c75a14"),2)
			poly([57,-23,111,-23,111,12,57,12],accent)
			for i in [-1,1]:
				line(54,33*i,115,33*i,INK,7)
				line(59,39*i,110,39*i,MILK,3)
			star(Vector2(85,-3),19,INK,5,.57)
			star(Vector2(85,-3),11,MILK,5,.57)
			if level == 1:
				for i in 3:
					var xx := 67+i*17
					poly([xx-7,-45,xx-5,-55,xx+5,-55,xx+7,-45],Color("9f562b"),2)
					star(Vector2(xx,-57),6+3*sin(clock*30+i),Color("ff7243"))
			if level >= 3:
				for i in 3:
					poly([112,i*23-34,137,i*23-22,112,i*23-12],accent,3)
				if level == 3:
					ring(Vector2(84,0),56,4,accent,clock*7,clock*7+4.9)
					star(Vector2(84,0)+Vector2.from_angle(clock*7)*56,11,MILK)
			if level >= 4:
				poly([67,-47,53,-72,80,-59,90,-78,98,-59,122,-72,106,-47],GOLD,4)
				draw_circle(Vector2(88,-57),6,RED)
				if level == 5:
					for i in [-1,1]:
						poly([65,i*13,16,i*23,35,i*33,12,i*49,46,i*45,32,i*60,63,i*49],MILK,3)
					star(Vector2(86,-3),23+4*sin(clock*7),RED,6,.62)
					star(Vector2(86,-3),13,MILK)
		for i in [-1,1]:
			line(64,i*32,104,i*32,accent,4)
	oval(Vector2(1,0),15,14,MILK,4)
	line(-4,-10,-4,-3,Color("db976b"),2)
	line(3,-10,3,-3,Color("db976b"),2)
	draw_set_transform(Vector2.ZERO,0)

func cat(p: Vector2, level: int, facing: float, team: Color, anim: Dictionary):
	if level==Duel.TANK:
		tank(p,facing,team,anim)
		return
	var vip := level>0
	var fur := Color("ff9b22") if vip else Color("fff6dd")
	var shade := Color("ce5222") if vip else Color("e3b88e")
	var band := GOLD if vip else team
	var sc: float = Duel.GEAR[level][7]*anim.get("scale",1.)
	var flip := Vector2(facing,1)*sc
	var hurt: bool = anim.get("hurt",false)
	var walk: float = anim.get("walk",0.)
	var swing: float = anim.get("swing",0.)
	var wind: float = anim.get("wind",0.)
	var rot: float = anim.get("rot",0.)
	var base := p+Vector2(0,absf(walk)*-4+sin(clock*4)*1.75+wind*6)
	draw_set_transform(base,rot,flip)
	# Tail and scarf, two feet, cape and belly.
	var tail := PackedVector2Array([Vector2(-17,-22),Vector2(-41,-20),Vector2(-54,-32),Vector2(-56,-47+sin(clock*6)*6)])
	draw_polyline(tail,INK,17,true)
	draw_polyline(tail,fur,10,true)
	if vip:
		poly([-24,-60,-66,-6,0,-17,18,-49],Color("db1834"),4)
	else:
		poly([-28,-70,-84,-78+walk*10,-67,-62,-86,-55+walk*7,-29,-53],team,4)
	for i in [-1,1]:
		oval(Vector2(i*18+walk*6*i,-5+walk*6*i),14,9,fur,4)
	oval(Vector2(0,-30),31,29,shade,5)
	oval(Vector2(3,-34),29,24,fur)
	oval(Vector2(5,-27),18,16,MILK)
	if vip:
		oval(Vector2(-27,-42),22,19,GOLD,4)
		star(Vector2(-29,-43),13,MILK)
		line(-20,-15,22,-15,INK,9)
		line(-8,-15,9,-15,GOLD,11)
	oval(Vector2(-28,-25),12,12,fur,4)
	# Cat head.
	for i in [-1,1]:
		poly([i*41,-68,i*37,-112,i*8,-89],fur,5)
		poly([i*34,-78,i*34,-102,i*17,-85],Color("ff7872"))
	oval(Vector2(0,-69),45,35,shade,5)
	oval(Vector2(1,-72),43,31,fur)
	if vip:
		for i in [-1,0,1]:
			poly([i*16-6,-98,i*16+6,-98,i*14,-79],shade)
		poly([-24,-95,-35,-122,-12,-110,1,-132,12,-110,34,-122,22,-95],GOLD,4)
		for v in [Vector2(-35,-122),Vector2(1,-132),Vector2(34,-122)]:
			draw_circle(v,5,INK)
			draw_circle(v,3,MILK)
		oval(Vector2(1,-107),6,8,RED,2)
	else:
		poly([-43,-88,0,-92,44,-88,43,-77,0,-81,-43,-76],band,3)
		line(-37,-86,7,-89,MILK,2)
	for i in [-1,1]:
		oval(Vector2(6+i*11,-55),14,11,MILK)
		var x: int = 6+i*18
		if hurt:
			line(x-6,-75,x+6,-62,INK,4)
			line(x+6,-75,x-6,-62,INK,4)
		elif vip:
			line(x-i*7,-67,x+i*6,-73,INK,5)
			line(x-i*7,-67,x+i*6,-65,INK,3)
		else:
			oval(Vector2(x,-68),6,9,INK)
			draw_circle(Vector2(x+2,-71),2,Color.WHITE)
			line(x-i*7,-74,x+i*9,-80,INK,4)
		for j in [-1,1]: line(i*33,-55+j*4,i*52,-55+j*9,INK,2)
	poly([1,-61,12,-61,7,-56],Color("e54641"),2)
	if vip or hurt:
		oval(Vector2(7,-48),11,8,INK)
		oval(Vector2(7,-45),7,3,Color("ff6d74"))
	else:
		line(1,-51,13,-51,INK,3)
	draw_set_transform(Vector2.ZERO,0)
	var angle := -0.78 - wind*0.85 + (1.2*swing if swing>0 else 0.)
	weapon(level,base+Vector2(31,-33).rotated(rot)*flip,angle+rot,flip)

func tank(p: Vector2, facing: float, team: Color, anim: Dictionary):
	var sc: float = anim.get("scale",1.)
	var recoil: float = anim.get("swing",0.)
	draw_set_transform(p,anim.get("rot",0.),Vector2(facing,1)*sc)
	# Articulated track, armored hull, cupola and a rather pleased driver.
	oval(Vector2.ZERO,116,17,Color("08071c77"))
	poly([-110,-44,-96,-65,84,-65,112,-43,93,-6,75,0,-79,0,-98,-10],Color("3a394d"),6)
	for i in range(-2,3):
		var hub := Vector2(i*38,-28)
		draw_circle(hub,21,INK)
		draw_circle(hub,15,Color("8d90ae"))
		draw_circle(hub,10,INK)
		star(hub,8,GOLD,5,.55,clock*anim.get("walk",0.))
	for i in 12:
		line(-86+i*15,-8,-92+i*15,1,INK,5)
	var bob := sin(clock*17)*1.6+recoil*4
	draw_set_transform(p+Vector2(0,bob*sc),0,Vector2(facing,1)*sc)
	poly([-125,-64,-96,-95,85,-95,120,-56,98,-42,-110,-42],Color("c56116"),5)
	poly([-119,-64,-94,-92,81,-92,105,-64],GOLD,3)
	poly([-108,-82,-72,-82,-86,-57,-122,-57],team,3)
	for i in 4: line(-61+i*13,-82,-67+i*13,-69,INK,6)
	poly([20,-89,82,-89,102,-65,10,-65],Color("fff4a3"),3)
	for x in [-94,-68,-42,-16,10,36,62,88]:
		draw_circle(Vector2(x,-53),4,INK)
	draw_circle(Vector2(94,-72),9,MILK)
	# Crown, ears and tabby head.
	poly([-72,-113,-77,-166,-47,-149,-22,-149,4,-170,0,-112],Color("ff9a19"),5)
	oval(Vector2(-37,-132),40,31,Color("ff9f24"),4)
	oval(Vector2(-29,-121),24,14,MILK)
	poly([-58,-154,-65,-180,-48,-169,-37,-188,-27,-169,-11,-181,-16,-154],GOLD,4)
	draw_circle(Vector2(-38,-165),6,RED)
	for i in [-1,1]:
		line(-30+i*8,-132,-30+i*24,-139,INK,5)
		line(-30+i*8,-132,-30+i*21,-130,INK,3)
	poly([-41,-125,-20,-125,-30,-113],INK)
	# Telescoping barrel and muzzle brake.
	var tip := 179.-recoil*35
	line(12,-99,tip,-99,INK,35)
	line(12,-99,tip,-99,GOLD,25)
	line(12,-105,tip,-105,MILK,5)
	for i in 3: line(tip-42-i*12,-115,tip-42-i*12,-83,INK,5)
	poly([tip-29,-121,tip+9,-121,tip+15,-77,tip-29,-77],Color("ea7422"),5)
	oval(Vector2(tip+9,-99),9,22,INK,3)
	oval(Vector2(tip+10,-99),4,14,RED if anim.get("wind",0.)>0 else Color("48415a"))
	poly([-90,-105,-65,-119,49,-119,75,-84,-86,-84],GOLD,5)
	line(-60,-110,32,-110,MILK,4)
	oval(Vector2(-7,-88),25,24,INK)
	draw_circle(Vector2(-7,-88),19,team)
	star(Vector2(-7,-88),16,MILK,5,.54)
	draw_set_transform(Vector2.ZERO,0)

