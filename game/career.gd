extends RefCounted
const Duel = preload("res://game/duel.gd")
const RANKS = ["青铜","白银","黄金","铂金","钻石","王者"]
const NAMES = ["今晚不吃鱼","椰子拿铁","路过的橘座","阿布不加班","半糖去冰","再输就睡","薄荷味键盘","我只充了六块","绒毛球球","喵喵锤你","周五限定","三文鱼刺身","键盘有点烫","给我整不会了","奶盖七分甜","一拳一个罐头","大虾米","小王今天赢了吗","陈皮乌龙","橘子汽水77","别碰我尾巴","不服来单挑","稳住我能送","全服第九帅"]
const WIN_LINES = ["这木棍哪里领的？","你差点就赢了！","刚才手滑了。","承让承让，纯靠技术。"]
const LOSE_LINES = ["这也行？？？","我截图了。","等我打几个字再来。","你这装备多少拿的？"]
const PATH = "user://rank_v1.json"
var data := {
	"tier":0, "points":0, "wins":0, "losses":0, "streak":0,
	"history":[], "seconds":0.0, "first":-1, "bonus":0, "visits":0,
	"paid":0, "sound":true, "previous":-1, "best":0, "free_best":0
}
var opponent := {}
var rng := RandomNumberGenerator.new()

func _init():
	rng.randomize()

func load_game():
	for path in [PATH, PATH+".bak"]:
		if not FileAccess.file_exists(path): continue
		var content = JSON.parse_string(FileAccess.get_file_as_string(path))
		if not content is Dictionary: continue
		for key in data:
			if content.has(key):
				if data[key] is int and (content[key] is float or content[key] is int):
					data[key] = int(content[key])
				elif typeof(content[key]) == typeof(data[key]):
					data[key] = content[key]
		data.tier = clampi(data.tier,0,5)
		data.points = clampi(data.points,0,500)
		break

func save_game() -> bool:
	var f := FileAccess.open(PATH+".tmp",FileAccess.WRITE)
	if f == null: return false
	f.store_string(JSON.stringify(data))
	f.flush()
	var ok := f.get_error() == OK
	f.close()
	if not ok: return false
	var dir := DirAccess.open("user://")
	if dir.file_exists(PATH):
		if dir.file_exists(PATH+".bak"): dir.remove(PATH+".bak")
		if dir.rename(PATH, PATH+".bak") != OK: return false
	return dir.rename(PATH+".tmp", PATH) == OK

func rank_name(points: int) -> String:
	return RANKS[clampi(points/100,0,5)]

func upgrade(text: String) -> bool:
	if data.tier >= 5 or text != Duel.PRAISE[data.tier+1]: return false
	if data.tier == 0: data.first = int(data.seconds)
	data.tier += 1
	data.paid += Duel.COST[data.tier]
	data.bonus = 2
	return true

func queue_match():
	var id := rng.randi_range(0,NAMES.size()-1)
	if id == data.previous: id = (id+1)%NAMES.size()
	var t: int = data.tier
	var roll := rng.randf()
	var level := t
	var count: int = data.wins+data.losses
	if data.bonus > 0:
		level = 0 if data.bonus == 2 else maxi(0,t-1)
	elif count == 0:
		level = 0
	elif count == 1 and t == 0:
		level = 1
	elif roll < (0.46 if t < 5 else 0.0):
		level = t+1
	elif roll > 0.76 or (t==5 and roll < 0.55):
		level = maxi(0,t-1)
	opponent = {"id":id, "name":NAMES[id], "tier":level, "style":id%4,
		"skill":clampf(0.18+data.points*0.0012 + rng.randf_range(-0.12,0.12),0.06,0.94)}

func reaction(won: bool, score: Array) -> String:
	if won and data.tier > opponent.tier:
		return ["不是，凭什么你的锤子这么大？","我也去打六个字，等我。","有本事换木棍再来！","第一次见把人打出屏幕的……"][opponent.style] if opponent.tier==0 else ["我花的钱都白花了？","这装备哪里领？","我先去趟商城。","等我升级再来！"][opponent.style]
	if not won and data.tier < opponent.tier:
		return ["这叫操作，懂吗？","没充多少，真没充多少。","差一点你就赢了。","这锤子送的，真的。"][opponent.style]
	if won and data.tier < opponent.tier: return "客服在吗？我要退钱！"
	if not won and data.tier > opponent.tier: return "谢谢老板送分！"
	if score.min()==1: return "好险，手心都出汗了。"
	return (LOSE_LINES if won else WIN_LINES)[opponent.style]

func settle(won: bool, score: String) -> int:
	var old: int = data.points
	data.previous = opponent.id
	data.bonus = maxi(0,data.bonus-1)
	data.streak = data.streak+1 if won else 0
	data.wins += int(won)
	data.losses += int(not won)
	var delta := (28 if data.streak < 3 else 35) if won else -12
	data.points = clampi(old+delta,0,500)
	data.best = maxi(data.best,data.points)
	if data.tier == 0: data.free_best = maxi(data.free_best,data.points)
	data.history.push_front([opponent.name, opponent.tier, score, data.points-old, won, data.tier])
	if data.history.size() > 8: data.history.pop_back()
	return data.points-old
