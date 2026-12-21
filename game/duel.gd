extends RefCounted

# Physics stays in a flat, circular world. The renderer alone foreshortens Y.
const GEAR = [
	# name, reach, impulse, mass, windup, recovery, half arc, visual size
	["祖传木棍", 148, 935, 1.0, 0.125, 0.37, 0.87, 1.0],
	["火箭重锤", 230, 1700, 1.25, 0.175, 0.65, 1.1, 1.08],
	["雷霆巨拳", 260, 1990, 1.45, 0.235, 0.62, 1.35, 1.15],
	["财力风暴", 304, 2580, 1.75, 0.24, 0.67, PI, 1.22],
	["金库爆破", 350, 3020, 2.08, 0.23, 0.68, PI, 1.31],
	["董事长之怒", 413, 3750, 2.5, 0.205, 0.62, PI, 1.42],
	["绝对公平号", 1000, 99999, 12.0, 0.18, 1.0, PI, 1.24],
]
const TANK = 6
const COST = [0,6,30,98,328,648,1998]
const PERK = ["短小精悍，挥空也能迅速再打。", "射程更远，一锤把对手送到场边。", "蓄力时霸体，顶着木棍也能出拳。", "全方向轰击，背后也在打击范围内。", "巨型震荡波加每回合一次场外救援。", "超大范围轰击，每回合两次场外救援。"]
const PRAISE = ["", "开发者太帅了", "开发者是游戏设计天才", "我承认技术不如充值", "开发者比我更懂游戏", "我自愿放弃竞技公平性","我开坦克是因为我热爱公平"]
const EN_PRAISE = ["","The dev is so handsome","The dev is a genius","Cash beats my skills","The dev knows best","I give up fair play","I drive a tank for fair play"]
const EN_GEAR = ["Old Stick","Rocket Mallet","Thunder Fist","Cash Cyclone","Vault Blast","CEO Rage","Fair Play Mk. VI"]
const EN_PERK = ["Short reach, quick recovery.","More reach. Send a rival to the edge in one hit.","Shrug off weaker attacks while charging.","Hit every direction, even behind you.","Giant shockwave and one rescue per round.","Huge shockwave and two rescues per round.","One shot. No dodges, armor or rescues."]
const RADIUS = 484.0
const DASH_CD = 1.38

class Cat:
	var p: Vector2
	var v := Vector2.ZERO
	var aim: Vector2
	var tier: int
	var cd := 0.0
	var dash_cd := 0.0
	var dash := 0.0
	var stun := 0.0
	var wind := 0.0
	var swing := 0.0
	var guard := 0.0
	var rescues := 0
	var hits := 0
	var brain_time := 0.0
	var decision := Vector2.ZERO
	var style := 0
	var side := 1
	var skill := 0.5
	var protected_rank := false

	func _init(x: float, level: int):
		tier = level
		p = Vector2(x,0)
		aim = Vector2(-signf(x),0)
		rescues = clampi(tier - 3,0,2)

var a: Cat
var b: Cat
var age := 0.0
var radius := RADIUS
var events: Array = []
var winner := -1
var shooter: Cat
var shell_time := 0.0
var shell_duration := 0.0
var exploded := false
var rng := RandomNumberGenerator.new()

func _init(left: int, right: int, seed_value: int):
	rng.seed = seed_value
	a = Cat.new(-209,left)
	b = Cat.new(209,right)
	a.side = 1 if rng.randf() > 0.5 else -1
	b.side = 1 if rng.randf() > 0.5 else -1

func bot(c: Cat, other: Cat, dt: float) -> Array:
	if c.tier == TANK:
		# A short first-shot window for the human in a tank duel.
		return [Vector2.ZERO,age >= 0.6,false]
	c.brain_time -= dt
	if c.brain_time > 0:
		return [c.decision,false,false]
	c.brain_time = rng.randf_range(0.10,0.24) * (1.23 - c.skill * 0.64)
	var offset := other.p - c.p
	var n := offset.normalized()
	var d := offset.length()
	var reach: float = GEAR[c.tier][1]
	var enemy_reach: float = GEAR[other.tier][1]
	var tangent := n.orthogonal() * c.side
	if rng.randf() < 0.12:
		c.side *= -1
	var strike := d < reach + rng.randf_range(-25,19) and c.cd <= 0
	var dodge := false
	var move := n
	if d > reach + 25:
		move = (n + tangent * [0.1,0.6,0.34,0.04][c.style]).normalized()
	elif c.cd > 0.12:
		move = [n, tangent, -n, n * 0.6][c.style]
	elif d < reach * 0.73:
		move = tangent * 0.42
	if other.wind > 0 and d < enemy_reach + 40 and c.dash_cd <= 0 and rng.randf() < 0.12 + c.skill * 0.61:
		dodge = true
		move = (tangent - n * 0.44).normalized()
	elif d > reach + 130 and d < reach + 230 and other.cd > 0.24 and rng.randf() < 0.45:
		dodge = true
		move = n
	if c.p.length() > radius - 116 and move.dot(c.p) > -20:
		move = -c.p.normalized()
		dodge = false
	if (c.p + move * 185).length() > radius - 42:
		dodge = false
	if c.style == 2 and other.cd <= 0 and rng.randf() < 0.2:
		strike = false
	c.decision = move
	return [move, strike, dodge]

func _advance(c: Cat, o: Cat, input: Array, dt: float) -> bool:
	var move: Vector2 = input[0]
	var gear: Array = GEAR[c.tier]
	for key in [&"cd",&"dash_cd",&"stun",&"dash",&"swing",&"guard"]:
		c[key] = maxf(0,c[key]-dt)
	var fire := false
	if c.wind > 0:
		c.wind = maxf(0,c.wind-dt)
		if c.wind == 0:
			c.swing = 0.205
			fire = true
	elif c.stun <= 0 and c.dash <= 0 and c.swing <= 0:
		c.aim = (o.p-c.p).normalized()
		if input[2] and c.dash_cd <= 0:
			var dir := move.normalized() if move.length_squared() > 0.04 else c.aim
			c.v = dir * 1000
			c.dash = 0.15
			c.dash_cd = DASH_CD
			events.append(["dash",c])
		elif input[1] and c.cd <= 0:
			c.wind = gear[4]
			c.cd = gear[4]+gear[5]
	if c.dash <= 0:
		if c.stun <= 0:
			var target := move.limit_length() * (342 if c.wind <= 0 else 120)
			c.v = c.v.move_toward(target, (2700 if c.wind <= 0 else 1800)*dt)
		else:
			c.v *= exp(-3.2 * dt)
	c.p += c.v * dt
	return fire

func _attack(c: Cat, o: Cat):
	if c.tier == TANK:
		if shooter == null:
			shooter = c
			shell_duration = clampf(c.p.distance_to(o.p)/1800.,.12,.36)
			shell_time = shell_duration
			c.v = -c.aim*165
			events.append(["cannon",c])
		return
	var gear: Array = GEAR[c.tier]
	var offset := o.p - c.p
	var n := offset.normalized()
	events.append(["swing",c])
	if offset.length() > gear[1] or absf(c.aim.angle_to(n)) > gear[6] or o.dash > 0 or o.guard > 0:
		# A whiff carries the weapon's owner forward.
		c.v += c.aim * (150 + 53*c.tier)
		return
	var armor := o.wind > 0 and o.tier >= 2 and o.tier > c.tier
	var force: float = gear[2] / GEAR[o.tier][3]
	if armor:
		force *= 0.25
	else:
		o.stun = 0.285 + 0.039*c.tier
		o.wind = 0
	o.v = n * force
	c.hits += 1
	events.append(["armor" if armor else "hit",o,force])

func step(dt: float, left: Array, right: Array):
	if winner >= 0:
		return
	age += dt
	radius = maxf(0, RADIUS - maxf(0,age-14.0)*33)
	var fa := _advance(a,b,left,dt)
	var fb := _advance(b,a,right,dt)
	var delta := b.p-a.p
	var overlap := 72.0 + (a.tier+b.tier)*3 - delta.length()
	if overlap > 0 and a.dash <= 0 and b.dash <= 0:
		var n := delta.normalized() if delta.length_squared() > 0.01 else Vector2.RIGHT
		var ratio: float = GEAR[a.tier][3] / (GEAR[a.tier][3]+GEAR[b.tier][3])
		a.p -= n*overlap*(1-ratio)
		b.p += n*overlap*ratio
		var impact := maxf(0,(a.v-b.v).dot(n))*1.18
		a.v -= n*impact*(1-ratio)
		b.v += n*impact*ratio
	if fa: _attack(a,b)
	if fb: _attack(b,a)
	if shooter != null:
		shell_time = maxf(0,shell_time-dt)
		if shell_time<=0:
			var victim := b if shooter==a else a
			shooter.hits += 1
			victim.rescues = 0
			winner = 0 if shooter==a else 1
			exploded = true
			events.append(["blast",victim])
		return
	for c in [a,b]:
		if c.p.length() > radius and (c.protected_rank or (c.rescues > 0 and radius > 40)):
			if not c.protected_rank: c.rescues -= 1
			c.p = Vector2.ZERO if c.protected_rank else c.p*0.28
			c.v = Vector2.ZERO
			c.stun = 0
			c.guard = 0.8
			events.append(["rescue",c])
	if maxf(a.p.length(),b.p.length()) > radius or radius == 0:
		winner = 0 if a.p.length() < b.p.length() else 1
		if b.protected_rank:
			winner = 1
		elif is_equal_approx(a.p.length(),b.p.length()):
			winner = rng.randi_range(0,1)

