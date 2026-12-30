extends RefCounted
## Score a private solo challenge from the local practice simulation.
## No privileges, physics changes, extra network fields or board rewards.
const C=preload("res://core/config.gd")
const Games=preload("res://arenas/contest.gd")
const Mine=Games.Mine
const Ride=Games.Ride
const Roof=Games.Roof
const TITLES=[
	"Exit package","Return to sender","Floor trader","Perfect attendance",
	"Rush order","Break the bank","Gold standard","Star employee",
	"Mileage claim","No claims bonus","Toll collector","Double shift"
]
const UNITS=[
	"Knockouts","Counters","Ring points","Best streak",
	"Walls","Locks","Gold","Stars",
	"Laps","Clean laps","Gates","Pairs"
]
const GOALS=[
	"Knock rivals off the roof. Hits alone don’t count.",
	"Reflect shoves with Counter. Blocking the safe keeps you up but earns no points.",
	"Collect points in the moving gold ring. Each half second inside is worth one.",
	"Chain ring points. Missing a scoring beat breaks the streak. Watch the safe!",
	"Clear walls and reach the gem before your rival. Beat your best time to the gem.",
	"Blast red vault locks. Mine striped crates for extra dynamite. Open lanes don’t count.",
	"Earn gold for clearing rows. Dig the stars by hand and sprint for the exit bonus.",
	"Dig as many gold stars as you can. Blasting a star destroys it.",
	"Put the most laps you can on the clock. Take the inside line and use Turbo.",
	"Drive the longest stretch without getting stunned. Turbo through vans or pulse to protect yourself.",
	"Pass through gold gates. Alternate between the inside and outside lanes.",
	"Pair each gate with a hit on a rival. Both crew members contribute. Take the gun halfway."
]
const TIPS=[
	"Let your rival come close to the edge, then turn and shove.",
	"Watch the gold arc. Press Counter just before the briefcase lands.",
	"The ring starts in the center. Move with it and shove rivals away.",
	"Guard before the safe hits. It can knock you clear of the ring.",
	"Follow low numbers. Blasting hard blocks saves precious seconds.",
	"Start with %d charges. Dig striped blocks and save every blast for a lock."%Mine.START_BLASTS,
	"Gold stars add %d. Reaching the gem adds another %d."%[Mine.SEAM_BONUS,Mine.EXIT_BONUS],
	"Stay on the star until the block gives way. Skip expensive detours.",
	"Steer into bends early. Boost out of them and pulse to stop rivals.",
	"Your best stretch stays on the board after a crash. Start another.",
	"Gold arches give a speed boost. A missed gate can’t be collected in reverse.",
	"Drive the gold gates first. After the swap, aim at rivals and hold Fire."
]
const RANKS=["No medal","Bronze","Silver","Gold"]
const NEXT_MS=1000
const GEM=Mine.ROWS+1
const COUNT=12
var id=-1
var value=0
var chain=0
var pairs=Vector2i.ZERO
var last_points=0
var last_row=0
var last_t=0.0
var line=0
var played=false
var finished=false
var before=-1
var best=-1

static func course(k: int) -> String:
	return C.course(k/4,k%2==1,k%4>=2)

static func medal(k: int,score: int) -> int:
	var grade=0
	for goal in C.TRIAL_TARGETS[k]:
		if score>=goal:grade+=1
	return grade

static func score_text(k: int,n: int) -> String:
	if n<0:return "—"
	if k==4 and n>=GEM:
		if n==GEM:return "Gem"
		return "%.3f s"%(C.DURATION[1]-(n-GEM-1)/float(NEXT_MS))
	if k==3:return "%.1f s"%(n*Roof.ZONE_PERIOD)
	if k in [8,9]:return "%.3f"%(n/float(Ride.LAP_WEIGHT))
	return str(n)

func begin(k: int) -> void:
	id=k
	value=0
	chain=0
	pairs=Vector2i.ZERO
	last_points=0
	last_row=0
	last_t=0.0
	line=0
	played=false
	finished=false
	before=-1
	best=-1

func grade() -> int:
	return medal(id,value) if played and id>=0 else 0

func note_input(moves: Dictionary) -> void:
	if id<0 or played or not moves.has(0):return
	var m=moves[0]
	played=m.a or m.b or m.dir.length_squared()>0.09

func advance(a: Dictionary) -> void:
	if id<0 or finished or a.t<=last_t:return
	last_t=a.t
	var player=a.actors[0]
	match id:
		0:value=player.kos
		1:value=player.parries
		2:value=player.score
		3:
			if roundi(a.t/C.TICK)%roundi(Roof.ZONE_PERIOD/C.TICK)==0:
				chain=chain+1 if player.score>last_points else 0
				value=maxi(value,chain)
				last_points=player.score
		4:
			# Higher remains better, including after a first clear.
			value=player.score
			if player.finish>0.0:value=GEM+1+roundi((a.duration-player.finish)*NEXT_MS)
		5:
			if player.score>last_row:
				if player.score-1 in Mine.GATES and player.boom>0:value+=1
				last_row=player.score
		6:value=player.gold
		7:
			var bonus=Mine.EXIT_BONUS if player.finish>0.0 else 0
			value=(player.gold-bonus-player.score*Mine.ROW_GOLD)/Mine.SEAM_BONUS
		8:value=maxi(0,Ride.distance_units(a.cars[0]))
		9:
			var car=a.cars[0]
			var mark=Ride.distance_units(car)
			if car.stun>0.0:line=mark
			chain=maxi(0,mark-line)
			value=maxi(value,chain)
		10:value=a.cars[0].stamps
		11:
			var car=a.cars[0]
			pairs=Vector2i(car.stamps,car.hits)
			value=mini(pairs.x,pairs.y)
