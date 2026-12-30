extends "res://../tests/position.gd"
## Compare rotation at smaller free-for-all tables without modifying the dice.
var policy="live"

class Trial:
	extends "res://core/match.gd"
	var rule="live"
	func _turn() -> void:
		if s.number==0 and not s.duo and s.seats.size()<8:
			var count=s.seats.size()
			var pair=(s.round-1)/2
			var order=range(count)
			if rule=="old":
				order=[]
				for j in count:order.append(posmod(j-2*pair,count))
			elif pair>0 and rule!="live":
				var openers=range(count-2,0,-1)
				if rule!="fixed":
					TurnOrder._shuffle(openers,0,rng.seed^0x792012e6)
				openers=[0,count-1]+openers
				var offset=pair*2%count
				var front=openers[offset]
				var back=openers[(offset+1)%count]
				if rule=="flip" and pair*2>=count and count%2==0:
					var stage=pair*2/count
					front=(front+stage)%count
					back=(back+stage)%count
				if rule=="split" and pair==1 and front<back:
					# Keep all remaining starters unique, reversing only
					# these two endpoints when they are in the first cycle.
					var swap=front
					front=back
					back=swap
				order.erase(front)
				order.erase(back)
				if pair==1 and rule in ["split","reverse"]:order.reverse()
				else:TurnOrder._shuffle(order,0,rng.seed^(0x28dcd4cf+pair*34133))
				order=[front]+order+[back]
			if rule!="live":
				if s.round%2==0:order.reverse()
				for j in count:s.round_order[j]=s.priority[order[j]]
		super._turn()

func make_match():
	var m=Trial.new()
	m.rule=policy
	return m

func _initialize() -> void:
	var args=OS.get_cmdline_user_args()
	policy=args[5] if args.size()>5 else "live"
	super._initialize()
