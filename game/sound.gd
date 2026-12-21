extends Node
var sounds := {}
var players := []
var index := 0
var enabled := true

func _ready():
	for i in 7:
		var p := AudioStreamPlayer.new()
		add_child(p)
		players.append(p)
	make("select",600,930,.075,0.,.18)
	make("ready",365,365,.16,.01,.35)
	make("bell",930,930,.45,0.,.4)
	make("dash",420,80,.17,.65,.32)
	make("swing",170,42,.155,.47,.32)
	make("hit",190,31,.28,.24,.91)
	make("heavy",117,27,.52,.36,1.)
	make("cannon",270,38,.37,.32,1.)
	make("blast",145,21,.86,.68,1.)
	make("rescue",200,1500,.37,.08,.44)
	make("out",530,56,.58,.1,.58)
	make("win",1,1,.84,0.,.45,[392,494,587,784,988,1175])
	make("lose",1,1,.9,0.,.4,[294,277,247,147])
	make("cash",1,1,.66,0.,.47,[784,988,1175,1568,1976,2349])

func make(id, a: float, b: float, duration: float, noise: float, gain: float, notes:=[]):
	var wave := AudioStreamWAV.new()
	wave.mix_rate = 22050
	wave.format = AudioStreamWAV.FORMAT_16_BITS
	var data := PackedByteArray()
	var count := int(wave.mix_rate*duration)
	data.resize(count*2)
	var phase := 0.
	var hiss := 0.
	for i in count:
		var t := float(i)/count
		var f := lerpf(a,b,sqrt(t))
		var envelope := (1.-t)**2
		if notes.size():
			f = notes[int(t*notes.size())]
			envelope = (1.-fmod(t*notes.size(),1.))**0.6
		phase += TAU*f/wave.mix_rate
		hiss = lerpf(hiss,randf_range(-1,1),.64)
		var sample := (sin(phase)*.62+sin(2.01*phase)*.21+sin(3*phase)*.15)*(1.-noise)+hiss*noise
		data.encode_s16(i*2,int(sample*envelope*gain*31000))
	wave.data = data
	sounds[id] = wave

func play(id: String):
	if not enabled: return
	var p = players[index]
	index = (index+1)%players.size()
	p.stream = sounds[id]
	p.play()
