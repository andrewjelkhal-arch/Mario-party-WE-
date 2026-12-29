extends SceneTree
## Inspect actual compressed payloads before selecting a network strategy.
const Wire=preload("res://network/wire.gd")
const C=preload("res://core/config.gd")
const Match=preload("res://core/match.gd")

func _initialize() -> void:
	var checked=0
	for series in 12:
		var g=series%3
		var m=Match.new()
		m.start(8,false,12,43532,[],g,series%6>=3,C.NORMAL,series>=6)
		var s=m.s
		m._stage("live",s.arena.duration)
		var baseline=s.arena.duplicate(true)
		var sizes=[]
		var raw_sizes=[]
		var start=Time.get_ticks_usec()
		var micros=0
		for j in 1800:
			m.tick(C.TICK,[],{})
			if s.phase!="live":
				break
			if j%3>0:
				continue
			var before=Time.get_ticks_usec()
			var buf=var_to_bytes(["frame",1,s.epoch,j,s.timer,Wire.pack(s.arena)])
			raw_sizes.append(buf.size())
			sizes.append(buf.compress(FileAccess.COMPRESSION_ZSTD).size()+4)
			micros+=Time.get_ticks_usec()-before
			# Recreate from only the initial layout and one random-access update.
			assert(sizes.back()<=1200)
			var copy=baseline.duplicate(true)
			var msg=bytes_to_var(buf)
			assert(Wire.unpack(copy,msg[5]))
			assert(is_equal_approx(copy.t,s.arena.t))
			for i in s.seats.size():
				var source=s.arena.actors[i]
				var target=copy.actors[i]
				if g==1:
					assert(target.gold==source.gold and is_equal_approx(target.shine,source.shine))
					assert(is_equal_approx(target.z,source.z) and target.hp==source.hp and target.lane==source.lane)
				else:
					assert(target.p.is_equal_approx(source.p))
				assert(target.score==source.score)
				if g==2:
					assert(copy.cars[i].stamps==s.arena.cars[i].stamps and copy.cars[i].next_gate==s.arena.cars[i].next_gate)
					assert(is_equal_approx(copy.cars[i].dist,s.arena.cars[i].dist))
					assert(copy.cars[i].driver==s.arena.cars[i].driver and copy.shots.size()==s.arena.shots.size())
			if g==2 and s.arena.twist:
				for index in copy.props.size():
					assert(copy.props[index].p.distance_to(s.arena.props[index].p)<0.001)
			checked+=1
		sizes.sort()
		print(C.course(g,s.arena.twist,s.arena.special,C.TITLES[g])," bytes raw ",raw_sizes.max()," max ",sizes.max()," p95 ",sizes[floori(sizes.size()*0.95)]," p50 ",sizes[sizes.size()/2]," mean packet µs ",microseconds(micros,sizes.size())," mean tick µs ",microseconds(Time.get_ticks_usec()-start,sizes.size()*3))
	print("PASS wire ",checked," random-access frames")
	quit()

func microseconds(elapsed: int,n: int) -> float:
	return snappedf(elapsed/float(n),0.01)
