extends RefCounted
## Shared by the host, the forecast UI and every automated match.
## Integer chips only. Percentages below are whole percent.
const MIN_PLAYERS = 2
const MAX_PLAYERS = 8
const MAX_LOCAL = 4
const MIN_DUO = 4
# Get both solo and co-op drives in both layouts over four race finales.
const SHARED_RACES = [true, false, false, true]
const FULL_OPENERS = [0,7,4,3,6,5,2,1]
const ROUNDS = 12
# One decision budget per table, in seconds. Zero is reserved for local play.
const DECISION_SECONDS = 30
const DECISION_TIMES = [15, DECISION_SECONDS, 60]
const DECISION_PHASES = ["roll","buy","rent","upgrade","owner","sale","bet","market"]
const LONG_READING_SCALE = 2.0

static func next_clock(current: int,local: bool) -> int:
	if local and current==DECISION_TIMES.back():return 0
	return DECISION_TIMES[(DECISION_TIMES.find(current)+1)%DECISION_TIMES.size()]

static func online_clock(seconds: int) -> int:
	return seconds if seconds in DECISION_TIMES else DECISION_SECONDS

const QUICK = 4
const QUICK_TABLE = 4
const MIN_ROUNDS = 8
const MAX_ROUNDS = 15
const ROUND_OPTIONS = [QUICK, MIN_ROUNDS, ROUNDS, MAX_ROUNDS]
# Minutes at an active pace by round preset, then seats 2..8. Using
# every decision second can take much longer. See qa/setup.md.
const PLAN_MINUTES = {
	4: [[5,10],[5,15],[5,15],[10,20],[10,20],[10,20],[10,20]],
	8: [[10,20],[10,25],[15,25],[15,35],[15,35],[20,35],[20,40]],
	12: [[15,30],[20,35],[20,40],[25,50],[25,50],[25,55],[25,55]],
	15: [[20,35],[25,45],[25,50],[30,60],[30,60],[35,65],[35,70]],
}

static func planning_time(seats: int,rounds: int) -> String:
	var i=clampi(seats,MIN_PLAYERS,MAX_PLAYERS)-MIN_PLAYERS
	# The host protocol also accepts intervening lengths. Round outward.
	var shorter=QUICK
	var longer=MAX_ROUNDS
	for n in ROUND_OPTIONS:
		if n<=rounds:shorter=n
		if n>=rounds:longer=mini(longer,n)
	var mix=clampf((rounds-shorter)/float(maxi(1,longer-shorter)),0.0,1.0)
	var a=PLAN_MINUTES[shorter][i]
	var b=PLAN_MINUTES[longer][i]
	var low=floori(lerpf(a[0],b[0],mix)/5.0)*5
	var high=ceili(lerpf(a[1],b[1],mix)/5.0)*5
	return "Active play ~%d–%d min"%[low,high]

const START_CASH = 1500
const PAIR_CASH = 2250
const PAYDAY = 220
const AUDIT = 85
const BAILOUT = 170
const SPACES = 32
const SET_SIZE = 3
const DIE = 6
const MAX_LEVEL = 3
const PERMIT_ROUNDS = [3, 8, 13]
const BOT_BUILD_RESERVE = 220
const BUSY_APPROACH = 2
# At most one listing every two rounds. Keep the standard buy/pass flow
# at two-wallet tables and whenever fewer than two rivals can bid.
const AUCTIONS = true
const SALE_GAP = 2
const SALE_LISTING = 10
const SALE_RESERVE = 80
const SALE_LIMIT = 140
const SALE_STEP = 10
const SALE_REVEAL = 4.15
const SALE_BOT_CHANCE = 0.73
const SALE_BOT_PASS = 0.19
const UPGRADE_COST = [90, 130, 180]
const LEVEL_RENT = [0, 32, 83, 157]
const SET_MULTIPLIER = 2
const SET_CUT = 5
const HOUSE_BASE = 10
const HOUSE_LEVEL = 5
const HOUSE_LIMIT = 30
const HOST_GUARANTEE = 22
const CHALLENGE_MULT = 2
const OPENING_RENT = 65
const BOUNTY = 85
const FIRST_PRIZE = 155
const SECOND_PRIZE = 60
const MIN_STAKE = 10
const MAX_STAKE_PCT = 25
const STAKES = [10, 30, 60, 100, 150, 250, 400, 600]
const LOAN = 100
const INTEREST = 20
const BETRAYAL_BUDGET = 30
const PROP_COST = 20
const PROP_PAY = 40
const PROP_LINE = 11
const PROP_DICE = 3
const PAIR_DICE = 2
const EVENT_CRASH_PCT = 10
const EVENT_DIVIDEND = 25
const EVENT_EXPENSE = 55
const EVENT_GRANT = 95
const EVENT_AWARD = 75
const EVENT_TEAM = 65
const EVENT_CHARITY = 35

const AUTO_ROLL_SECONDS = 1.0
const MIN_MARKET_WINDOW = 1.6
const BOT_TIME_VARIATION = 0.55
const MOVE_START = 0.8
const DIE_REVEAL = 0.674
const MOVE_STEP = 0.19
const FULL_MOTION_FROM_ROUND = 3
const FULL_MOTION_SCALE = 0.75
const FULL_CLAIM_SECONDS = 1.30

static func motion_length(die: int) -> float:
	return MOVE_START+MOVE_STEP*die

# The clock stays on the authority. Every camera reads the actual phase
# duration, including a slow or previously saved roll on a full table.
static func motion_age(s: Dictionary) -> float:
	return (s.duration-s.timer)*motion_length(s.die)/maxf(s.duration,TICK)

const NOTICE_SECONDS = 2.45
const LARGE_TABLE = 6
# Only wait when an unserved landlord is actually in reach at a busy table.
const MAX_DUEL_WAIT = 2
const ROTATE_FROM_ROUND = 4
const TRAFFIC_PERMIT_FROM = 8
const BUSY_MIN_PLAYERS = 4

# Bound a repeat challenge by the remaining turns, never by extra time.
# Keep the short opening rule throughout Quick Match.
static func standby(count: int,round_no: int,rounds: int,mixed: bool) -> int:
	if count>=BUSY_MIN_PLAYERS and rounds>=MIN_ROUNDS and round_no>=ROTATE_FROM_ROUND:
		return count-1
	return MAX_DUEL_WAIT if count>=LARGE_TABLE or mixed else 0

const REPEAT_RESULTS_SECONDS = 5.0
const FULL_RESULTS_COUNT = 2
const FAST_NOTICE_FROM_ROUND = 3
const FAST_NOTICE_SECONDS = 1.9
const REPEAT_BRIEF_SECONDS = 2.85
const LONG_NOTICE = 3.5
const BRIEF_SECONDS = 5.0
const COUNTDOWN = 3.0
const RESULTS_SECONDS = 6.5
const PRACTICE_RESULTS_SECONDS = 1.75
const PRACTICE_SKIP_AFTER = 0.45
# Bot decision intervals (60 Hz ticks) and skill bands. These affect CPU
# choices only. A human's stats never depend on placement or the score.
const DIFFICULTY = ["Casual","Regular","Expert"]
const NORMAL = 1
const ROOF_REACTION = [18,15,6]
const MINE_REACTION = [14,12,4]
const DRIVING_REACTION = [14,8,4]
const DRIVER_BASE = [0.836,0.899,0.952]
const DRIVER_SPREAD = [0.011,0.006,0.0016]
const BOT_TIME = 0.85
const BOT_BUY = 0.91
const BOT_CHALLENGE = 0.60
const BOT_RIG = 0.53
const BOT_BET = 0.83
const BOT_RESERVE = 60
const GUARANTEE_ROUND = 2
const TICK = 1.0 / 60.0
const INPUT_EXPIRY = 0.35
const INPUT_INTERVAL = 1.0 / 30.0
const NET_HZ = 20
const CLOCK_TICKS = 15 # 4 Hz for board and decision clocks
const MAX_CLOCK_ALLOWANCE = 0.75 # avoid a stale latency sample erasing a whole choice
const NET_PORT = 26142
const PROTOCOL = 20

const WATCH_SPEED = 4
const CALL_TIMES = [2.0, 16.0]
const CALL_PICK = 5.0
const CALL_LENGTH = 6.0
const CALL_SHOW = 2.6

const CAST = ["Hampton", "Vix", "Cash", "Pip", "Chomp", "Penny", "Rocco", "Gus"]
const ROLES = ["Chief of Beef", "Risk & Reward", "Tax Evasion", "Growth Hacker",
	"Loan Shark", "Cold Storage", "Waste Manager", "Liquid Assets"]
const INK = ["ff6959", "33dcca", "ffcf47", "af91ff", "78c0ff", "ff84be", "9ce950", "ff993d"]
# Each quarter of the loop contains one civic stop and one event.
const DISTRICTS = [
	["Brass Quay", "eca742", 150, 38, ["Trust Pier", "Union Wharf", "Gold Coast"]],
	["Silicon Swamp", "38d0af", 175, 44, ["Cloud Nine", "Data Lake", "404 Plaza"]],
	["Panic Park", "e87592", 205, 50, ["Flash Mall", "Margin Mart", "Debt Plaza"]],
	["Velvet Row", "af93f5", 225, 56, ["Silk Street", "Fur Court", "VIP Lounge"]],
	["Oil Slick", "6398ec", 250, 63, ["Gas Works", "Well Street", "Crude Club"]],
	["Vanity Square", "fe8650", 270, 69, ["Billboard Bay", "Hype House", "Click Farm"]],
	["Greenwash", "8fc85d", 300, 76, ["Carbon Copy", "Tax Haven", "Eco Spire"]],
	["Old Money", "f3ca5a", 330, 85, ["Family Trust", "Silver Spoon", "Crown Vault"]]
]
const CIVIC = ["Payday", "Audit", "Market Floor", "Bailout"]
const EVENTS = [
	"Pump & Dump", "Expense Report", "Golden Hello", "Dividends",
	"Tax the Rich", "Hostile Merger", "Insider Tip", "Renovation Grant",
	"Take the Credit", "Pass the Blame"
]
const TITLES = ["Hostile Takeover","Gem Rush","Two-Seater"]
const VERBS = ["Brawl", "Dig", "Drive"]
const LESSONS = [
	"Score hits and knockouts. Most points wins.",
	"Cut through the mine and steal the giant gem first.",
	"Race the circuit. Blast traffic. Lead at the closing bell."
]
const RIG_REENTRY_FORCE = 23.0
const RIG_REENTRY_RANGE = 7.8
const RIG_MINE_START = 2
const RIG_VAULT_START=1
const RIG_VAULT_BLASTS=1
const RIG_SPEED_PERCENT = 2
# Objective duels use the same course as the full field. An owner must
# still enter the ring, mine a route, or steer through the toll gates.
const RIG_RING_TICKS=4
const RIG_START_GOLD=2
const RIG_GATE_CREDIT=1
const PERKS = [
	"Golden parachute • return with a shockwave",
	"Insider route • start %d rows ahead"%RIG_MINE_START,
	"Illegal engine • %d%% extra speed"%RIG_SPEED_PERCENT
]
const SPECIAL_PERKS=[
	"Double time • first %d ring scores count twice"%RIG_RING_TICKS,
	"Gold advance • %d rows ahead and %d gold"%[RIG_MINE_START,RIG_START_GOLD],
	"Express pass • start with %d gate credit"%RIG_GATE_CREDIT
]
const SHORT_PERKS=["Shockwave on first return","Start %d rows ahead"%RIG_MINE_START,"%d%% faster motor"%RIG_SPEED_PERCENT]
const SHORT_SPECIAL=["First %d ring scores ×2"%RIG_RING_TICKS,"+%d rows and +%d gold"%[RIG_MINE_START,RIG_START_GOLD],"+%d gate at the start"%RIG_GATE_CREDIT]

static func perk(game: int,twist: bool,special: bool,short: bool=false) -> String:
	if game==1 and twist and not special:
		var deal="+%d row and +%d blast"%[RIG_VAULT_START,RIG_VAULT_BLASTS]
		return deal if short else "Master key • "+deal
	if short:return SHORT_SPECIAL[game] if special else SHORT_PERKS[game]
	return SPECIAL_PERKS[game] if special else PERKS[game]

const TWISTS=["Wrecking crew","Vault lockdown","Rush hour"]
const TWIST_TIPS=[
	"Dodge the swinging safe. Counter on impact to hold your ground.",
	"Use the green gate or blast a locked door. A pick cannot open it.",
	"Avoid oncoming cash vans. Shoot, boost or pulse to clear them."
]
const SPECIALS=["Market share","Pay dirt","Express lane"]
const SPECIAL_HAZARDS=["Crane","Vault","Traffic"]
const OBJECTIVES=[
	"Stay in the moving gold ring. Score every half second inside.",
	"Collect the most gold. Dig starred blocks for extra gold.",
	"Drive through the most gold gates. Distance breaks ties."
]

static func course(game: int,twist: bool,special: bool,original: String="Standard") -> String:
	if special:return SPECIALS[game]+("  /  "+SPECIAL_HAZARDS[game] if twist else "")
	return TWISTS[game] if twist else original

const DURATION = [39.0, 48.0, 42.0]
# Local solo trials. Four courses per sport, in practice-menu order.
# Each attempt starts from the same layout, grid and Regular rivals.
const TRIAL_SEEDS=[827330,170743,754021,535947,581941,130724,860051,323111,928900,750364,352874,297763]
const TRIAL_SEATS=[2,3,2,2,2,2,2,2,3,3,2,6]
const TRIAL_CREW=11
# Ring chains count half-second scoring ticks. Laps use thousandths.
# The 40th step of Rush Order is reaching the gem after 39 walls.
# 41 plus each unused millisecond breaks time ties. Gold takes 37 s or less.
const TRIAL_GOLD_GEM=41+(int(DURATION[1])-37)*1000
const TRIAL_TARGETS=[
	[2,4,7],[1,4,9],[18,37,56],[8,13,20],
	[34,40,TRIAL_GOLD_GEM],[1,3,5],[50,68,88],[6,10,14],
	[5000,6800,8100],[1900,2550,3500],[9,19,28],[7,11,15]
]
# Rent duels put two players in focus while the rest of the table watches.
const DUEL_SECONDS = [30.0, 34.0, 30.0]
const DUEL_DEPTH = 31

static func space(index: int) -> Dictionary:
	if index % 8 == 0:
		return {"type": "civic", "name": CIVIC[index / 8]}
	if index % 4 == 0:
		return {"type": "event", "name": "Breaking News"}
	var d = index / 4
	var slot = index % 4 - 1
	var group = DISTRICTS[d]
	return {"type":"lot", "district":d, "name":group[4][slot], "cost":group[2], "rent":group[3]}

static func rounds_valid(n: int) -> bool:
	return n == QUICK or (n >= MIN_ROUNDS and n <= MAX_ROUNDS)

static func allowed(n: int, duo: bool) -> bool:
	return n >= MIN_PLAYERS and n <= MAX_PLAYERS and (not duo or (n >= MIN_DUO and n%2 == 0))

## Personality belongs to a seat in a contest, independent of which side
## hosts the duel and whether the roster has been reordered into pairs.
static func bot_style(contest_seed: int,seat: int,choices: int) -> int:
	var random=RandomNumberGenerator.new()
	random.seed=contest_seed*MAX_PLAYERS+seat
	return random.randi_range(0,choices-1)
