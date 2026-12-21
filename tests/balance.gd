extends SceneTree
const Duel = preload("res://game/duel.gd")
func _init():
	for pair in [[0,0],[1,0],[2,1],[3,2],[4,3],[5,4],[5,0]]:
		var wins := 0
		var seconds := 0.0
		const N = 160
		for i in N:
			var d := Duel.new(pair[0],pair[1],i+5981)
			d.a.style = i%4
			d.b.style = (i/4)%4
			for tick in 3600:
				d.step(1./120, d.bot(d.a,d.b,1./120), d.bot(d.b,d.a,1./120))
				d.events.clear()
				if d.winner >= 0:
					break
			assert(d.winner >= 0)
			wins += int(d.winner == 0)
			seconds += d.age
		print("%d vs %d  %d / %d  %.1f%%  %.2fs"%[pair[0],pair[1],wins,N,100.0*wins/N,seconds/N])
	quit()
