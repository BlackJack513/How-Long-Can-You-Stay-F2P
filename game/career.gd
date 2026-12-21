extends RefCounted
const Duel = preload("res://game/duel.gd")
const RANKS = ["青铜","白银","黄金","铂金","钻石","王者","最强王者"]
const CAP = 600
const RANKS_EN = ["Bronze","Silver","Gold","Platinum","Diamond","King","High King"]
const NAMES_EN = ["NoFishTonight","CocoLatte","GingerBoss","OffAtSix","HalfSugar","OneLastLoss","MintKeys","OnlySix","Fuzzball","BonkCat","FridayOnly","Sashimi","HotKeys","MilkFoam","CanOpener","BigShrimp","DidIWin","Tangerine","OrangePop77","NotMyTail","FightMe","FreePoints","Handsome9"]
const NAMES = ["今晚不吃鱼","椰子拿铁","路过的橘座","阿布不加班","半糖去冰","再输就睡","薄荷味键盘","我只充了六块","绒毛球球","喵喵锤你","周五限定","三文鱼刺身","键盘有点烫","给我整不会了","奶盖七分甜","一拳一个罐头","大虾米","小王今天赢了吗","陈皮乌龙","橘子汽水77","别碰我尾巴","不服来单挑","稳住我能送","全服第九帅"]
const WIN_LINES = ["这木棍哪里领的？","你差点就赢了！","刚才手滑了。","承让承让，纯靠技术。"]
const LOSE_LINES = ["这也行？？？","我截图了。","等我打几个字再来。","你这装备多少拿的？"]
const PATH = "user://rank_v1.json"
var data := {
	"tier":0, "points":0, "wins":0, "losses":0, "streak":0,
	"history":[], "seconds":0.0, "first":-1, "bonus":0, "visits":0,
	"paid":0, "sound":true, "previous":-1, "best":0, "free_best":0,
	"en":false, "gate":0, "keeper":-1, "denied":0, "first_losses":-1,
	"purchases":[], "finish":{}, "pending":false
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
		data.tier = clampi(data.tier,0,Duel.TANK)
		data.points = clampi(data.points,0,CAP)
		prepare_gate()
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
	return (RANKS_EN if data.en else RANKS)[clampi(points/100,0,6)]

func name_for(id: int) -> String:
	return (NAMES_EN if data.en else NAMES)[id]

func phrase() -> String:
	return (Duel.EN_PRAISE if data.en else Duel.PRAISE)[data.tier+1]

func upgrade(text: String) -> bool:
	if data.tier >= Duel.TANK or text.to_lower() != phrase().to_lower(): return false
	if data.tier == 0:
		data.first = int(data.seconds)
		data.first_losses = data.losses
	data.tier += 1
	data.paid += Duel.COST[data.tier]
	data.bonus = 2
	data.purchases.append([data.tier,int(data.seconds),data.losses])
	return true

func next_rank() -> int:
	return mini(CAP,(int(data.points)/100+1)*100)

func win_points() -> int:
	return 35 if data.streak>=2 else 28

# Lock the opponent before opening the shop. A retry cannot raise the price or reroll.
func prepare_gate():
	if data.points>=CAP or data.gate>0: return
	if data.points + win_points() >= next_rank():
		data.gate = mini(Duel.TANK, maxi(data.tier+1,next_rank()/100))
		data.keeper = rng.randi_range(0,NAMES.size()-1)

func queue_match():
	prepare_gate()
	var id := rng.randi_range(0,NAMES.size()-1)
	if id == data.previous: id = (id+1)%NAMES.size()
	var t: int = data.tier
	var roll := rng.randf()
	var level := t
	var count: int = data.wins+data.losses
	var gate: bool = data.gate>0
	if gate:
		id = data.keeper
		level = data.gate
	elif data.bonus > 0:
		level = 0 if data.bonus == 2 else maxi(0,t-1)
	elif count == 0:
		level = 0
	elif count == 1 and t == 0:
		level = 1
	elif t == Duel.TANK:
		level = rng.randi_range(0,5)
	elif roll < 0.46:
		level = t+1
	elif roll > 0.76:
		level = maxi(0,t-1)
	opponent = {"id":id, "name":name_for(id), "tier":level, "style":id%4,
		"promo":gate, "protected":gate and t<level,
		"skill":0.99 if gate else clampf(0.18+data.points*0.0012 + rng.randf_range(-0.12,0.12),0.06,0.94)}

func reaction(won: bool, score: Array) -> String:
	if won and data.tier==Duel.TANK:
		return "Who let a tank into a cat fight?!" if data.en else "猫咪擂台赛怎么还有装甲部队？！"
	if opponent.protected:
		return "The shop is right over there." if data.en else "商城在那边，你懂的。"
	if data.en:
		if won and data.tier>opponent.tier:
			return ["Where did you get THAT?","BRB, typing something.","Try that with a stick!","Was that even legal?"][opponent.style]
		if not won and data.tier<opponent.tier:
			return ["Pure skill.","I barely spent a thing.","So close!","It was a gift."][opponent.style]
		if won and data.tier<opponent.tier: return "Support? I want a refund!"
		if not won and data.tier>opponent.tier: return "Thanks for the points!"
		if score.min()==1: return "That was close."
		return "Rematch?" if won else "Good game!"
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
	if not opponent.promo: data.bonus = maxi(0,data.bonus-1)
	var step := win_points()
	data.streak = data.streak+1 if won else 0
	data.wins += int(won)
	data.losses += int(not won)
	if opponent.promo:
		if won:
			data.points = next_rank()
			data.gate = 0
			data.keeper = -1
		else:
			data.denied += 1
	elif old < CAP:
		data.points = mini(old+step,next_rank()-1) if won else maxi(old-12,old/100*100)
	data.best = maxi(data.best,data.points)
	if data.tier == 0: data.free_best = maxi(data.free_best,data.points)
	data.history.push_front([opponent.id, opponent.tier, score, data.points-old, won, data.tier])
	if data.history.size() > 8: data.history.pop_back()
	if data.points==CAP and old<CAP:
		for key in ["wins","losses","paid","visits","denied","seconds","first","first_losses","tier","free_best"]:
			data.finish[key] = data[key]
		data.finish.purchases = data.purchases.duplicate(true)
		data.pending = true
	prepare_gate()
	return data.points-old
