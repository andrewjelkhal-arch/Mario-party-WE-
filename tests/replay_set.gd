extends RefCounted
const Match=preload("res://core/match.gd")
const C=Match.C
const Reel=preload("res://replay/highlights.gd")

# Public cuts from a real board finale, including online-style sampling.
static func plays(first: int,number: int) -> Array:
	var out=[]
	for k in range(first,first+number):
		var g=Match.new()
		g.start(8,k%4==0,C.ROUNDS,40183+k*924,[])
		var s=g.s
		s.round=k%C.ROUNDS+1
		var mode=(k/3)%4
		g._prepare(k%3,g._groups(k%3,mode),true,-1,-1,[],0,1,mode)
		g._brief()
		g._stage("live",s.arena.duration)
		var take=Reel.new()
		while s.phase=="live":
			take.record(s,0,[k%8])
			for step in 6:
				g.tick(C.TICK,[],{})
				if s.phase!="live":break
			if k%4==2 and s.arena.t>=4.4 and take.marked.is_empty():take.mark(k%8)
		take.record(s,0,[k%8])
		out.append(take.collection[0])
	return out
