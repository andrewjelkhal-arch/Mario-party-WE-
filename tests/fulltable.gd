extends SceneTree
## Full hosted season over eight real loopback WebSockets. Run the same 60 Hz
## tick faster than wall time. No guest can write a result or skip a phase.
## No report is saved. Mark the in-memory report as automated from the start.
const Room=preload("res://network/room.gd")
const Hub=preload("res://network/hub.gd")
const C=preload("res://core/config.gd")
const B=preload("res://core/bank.gd")
const Press=preload("res://core/press.gd")
const ACTIVE=["roll","buy","rent","upgrade","owner"]
var hub=Hub.new()
var guests=[]
var owner
var server
var ticks=0
var totals=0
var fail=0
var marks={}
var calls={}
var processed={}
var picks=0
var sales=0
var bids=0
const Auction=preload("res://core/auction.gd")
var tests=0
var max_size=0
var returns=0
var last_round=0
var closing=false
var closed={}
var pairs=false
var season=12
var trials=[0,0,0]
var finale_courses=[[],[],[]]
var duel_courses=[[],[],[]]
var previous_course=[-1,-1,-1]
var objectives=[0,0,0]
var previous_game=-1

func check(ok: bool,desc: String) -> void:
	tests+=1
	if not ok:
		fail+=1
		if fail<8:printerr("FAIL table ",desc," • tick ",ticks)

func _initialize():
	var args=OS.get_cmdline_user_args()
	pairs="duo" in args
	season=15 if "extended" in args else 12
	var port=randi_range(36000,58000)
	if hub.listen(port)!=OK:
		printerr("Could not start loopback test service.")
		quit(1)
		return
	var origin="http://127.0.0.1:"+str(port)
	owner=Room.new()
	guests.append(owner)
	check(owner.web(origin,"",1,[8,pairs,season,-1]),"open")
	advance(42,true)
	if not owner.connected or hub.rooms.is_empty():
		check(false,"host present")
		finish()
		return
	server=hub.rooms.front()
	for j in range(1,8):
		var g=Room.new()
		guests.append(g)
		check(g.join(owner.invite,1),"join by private invitation")
		advance(22,true)
		check(g.connected and g.seats==[j],"seat "+str(j))
	advance(22,true)
	check(server.participants().size()==8 and owner.manages(),"all seats present")
	check(owner.unconfirmed().size()==7,"seven unconfirmed seats")
	for g in guests.slice(1):check(g.confirm_ready(true),"guest ready")
	advance(22,true)
	check(owner.unconfirmed().is_empty(),"all seats ready")
	if fail:
		finish()
		return
	# Bind a random available port before setting the match RNG.
	seed(440275+season+int(pairs))
	owner.launch()
	advance(16,true)
	if server.state.get("phase")!="roll":
		check(false,"launch")
		finish()
		return
	server.host_report.book.automated=true
	play()
	finish()

func answer(g) -> Dictionary:
	var s=g.state
	if s.is_empty() or not g.connected or g.seats.is_empty():return {}
	var i=g.seats[0]
	if s.phase=="live":
		if Press.eligible(s,i) and calls.get(i,[])!=[s.epoch,s.desk.window]:
			calls[i]=[s.epoch,s.desk.window]
			g.choose(i,s.epoch,"call",(i+s.round)%2,s.desk.window)
		var angle=s.arena.t*1.81+i*1.88
		return {i:{"dir":Vector2.from_angle(angle),"a":true,"b":fposmod(angle,6.0)<0.64}}
	if marks.get(i,-1)==s.epoch:return {}
	var elapsed=s.duration-s.timer
	var delay=0.46+0.071*i if s.phase=="roll" else (2.65+0.19*i if s.phase in ["bet","market"] else 1.24+0.166*i)
	if elapsed<delay:return {}
	var cmd=""
	var option=0
	var sum=0
	match s.phase:
		"sale":
			if i not in s.sale.bidders:return {}
			check(s.sale.bids=={} and not s.has("sealed"),"offers hidden on remote client")
			cmd="bid"
			sum=mini(s.sale.reserve+C.SALE_STEP*(i%4),Auction.limit(s,i,s.sale.lot))
			bids+=1
		"bet":
			cmd="bet"
			option=B.side_of(s.contest.sides,i)
			if option<0:option=(i+s.round)%s.contest.sides.size()
			var cap=B.ceiling(s,s.contest.sides,i,option)
			sum=C.MIN_STAKE if cap>=C.MIN_STAKE else 0
			picks+=int(sum!=0)
		"market":
			cmd="prop"
			option=i%2
		_:
			if s.actor!=i or s.phase not in ACTIVE:return {}
			cmd=s.phase
			if s.phase=="roll" and not s.projects.is_empty():
				cmd="build"
				option=s.projects.front()
			elif s.phase=="buy" and Auction.can_list(s,s.seats[i].pos):cmd="list"
			elif s.phase=="rent":cmd="challenge"
			elif s.phase=="owner":cmd="cut" if s.round%2==1 else "rig"
	marks[i]=s.epoch
	check(g.choose(i,s.epoch,cmd,option,sum),"submit "+cmd)
	return {}

func advance(count: int,slow: bool=false):
	for j in count:
		ticks+=1
		if server and server.host_report:
			server.host_report.clock_override=ticks*C.TICK
		hub.tick(C.TICK)
		for g in guests:
			g.tick(C.TICK,answer(g))
			if g.error!="":
				if closing and g!=owner and g.error=="The host closed the room.":
					closed[g]=true
					g.error=""
				else:
					check(false,"transport "+g.error)
					return
		if slow:OS.delay_usec(1250)
		elif ticks%15==0:OS.delay_usec(205)

func restart(client,phase: String):
	var previous=client.token
	var seats=client.seats.duplicate()
	var ticket=B.bet_of(server.state,seats.front()).duplicate()
	client.peer.close()
	advance(115,true)
	check(client.connected and client.seats==seats and client.token==previous,"recover "+phase)
	check(owner.manages() and server.participants().size()==8,"organizer and participants after "+phase)
	if phase=="market":
		check(ticket.get("amount",0)>0 and ticket==B.bet_of(client.state,seats.front()),"exact locked ticket after reconnect")
	else:
		var n=B.Bills.count(server.state)
		check(n>B.Bills.LEGACY_RECENT and n==B.Bills.count(client.state),"archive depth at rejoin")
		check(B.Bills.get_bill(server.state,n-1)==B.Bills.get_bill(client.state,n-1),"opening receipt on rejoin")
		check(client.state.ledger==server.state.ledger,"complete wallet history on rejoin")
	returns+=1

func compare(s: Dictionary):
	var size=var_to_bytes(["match",server.game_number,server.ticks,s]).size()
	max_size=maxi(size,max_size)
	check(size<Room.MAX_DOWN,"state fits the receiving budget")
	for g in guests:
		var sub=g.state
		check(g.connected and sub.get("epoch")==s.epoch,"same result epoch")
		for key in ["accounts","lots","seats","settlement","receipts","ledger","archive","sale","finalists","winner","contest","champions"]:
			check(s[key]==sub.get(key),"identical "+key)
	if s.phase=="result":
		var game=s.contest.game
		var course=int(s.contest.twist)+2*int(s.contest.special)
		var track=finale_courses[game] if s.contest.finale else duel_courses[game]
		check(game!=previous_game,"no immediate sport repeat")
		check(course!=previous_course[game],"different course on return to this sport")
		previous_course[game]=course
		if s.contest.finale and track.size()<4:
			check(course not in track,"no all-player repeats")
			if track.size()==1:check(course/2!=track[0]/2,"new objective by second finale")
		track.append(course)
		previous_game=game
		if s.contest.special:objectives[game]+=1
		trials[game]+=1
		totals+=1
		check(s.bets.is_empty() and not s.market_open,"no stake carried to next game")
	processed[s.epoch]=true

func play():
	while ticks<60*4200 and fail==0:
		advance(1)
		var s=server.state
		if s.is_empty():
			check(false,"match still running")
			return
		if s.round!=last_round:
			print("Table round ",s.round," • agreements ",totals," • simulated seconds ",roundi(ticks*C.TICK))
			last_round=s.round
		if returns==0 and s.phase=="bet" and s.round>=2 and not B.bet_of(s,0).is_empty():
			restart(owner,"market")
		elif returns==1 and s.phase=="live" and s.arena.t>6.0 and s.round>=6 and s.contest.finale:
			restart(guests[6],"live")
		if s.phase=="hammer" and s.epoch not in processed and s.duration-s.timer>0.65:
			compare(s)
			sales+=1
			check(s.sale.bids.size()==s.sale.bidders.size() and s.lots[s.sale.lot].owner==s.sale.winner,"sale revealed on all clients")
		if s.phase=="result" and s.epoch not in processed and s.duration-s.timer>0.5:
			compare(s)
		if s.phase=="finish":
			advance(60,true)
			compare(s)
			break
	if fail:return
	var s=server.state
	check(s.get("phase")=="finish" and s.round==season,"complete season")
	check(s.played==totals and trials.min()>=season/3,"every result including all finales")
	check(returns==2,"both reconnections")
	check(picks>40,"enough placed bets")
	check(sales>0 and bids>=sales*2,"auctions reached real clients")
	check(owner.download_book==server.host_report.book and owner.download_book.get("automated",false),"organizer copy matches")
	check(owner.download_book.get("games")==trials,"contest totals")
	var people=owner.download_book.get("participation",{})
	check(people.get("responded")==8,"all eight submitted a real command")
	check(people.get("played",0)>0 and people.get("decided",0)>0,"human choices and duel appearances reached the report")
	check(people.get("offers",0)==s.duels and people.cut+people.rig==people.offers,"count remote landlord actions once")
	check(owner.download_book.auctions==sales and owner.download_book.sold==sales,"completed auction count")
	check(owner.download_book.get("round_times",[]).size()==season,"report round lengths")
	check(owner.download_book.human_seats==8 and owner.download_book.human_finish==8,"all eight at start and end")
	check(owner.download_book.human_min==7 and owner.download_book.seat_interruptions==2,"report notices both mid-game disconnects")
	# Specials in the report include duels. Only the three finale counts
	# are fixed in advance. Check actual course order as well as totals.
	for game in 3:
		var set_played=finale_courses[game].slice(0,4)
		set_played.sort()
		check(set_played==[0,1,2,3],"each finale objective alone and with hazards")
	check(owner.download_book.specials==objectives,"report includes alternate objectives in both formats")
	print("Observed courses / finales ",finale_courses," / duels ",duel_courses," / special totals ",objectives)
	for g in guests.slice(1):check(g.download_book.is_empty(),"guest privacy")
	check(owner.rematch(),"return request")
	advance(60,true)
	for g in guests:
		check(g.connected and g.state.is_empty() and g.download_book.is_empty(),"ready lobby after rematch")
	check(owner.unconfirmed().size()==7,"new match requires fresh checks")
	for g in guests.slice(1):check(g.confirm_ready(true),"second ready")
	advance(25,true)
	owner.launch()
	advance(36,true)
	for g in guests:
		check(g.game_number==2 and g.state.get("round")==1 and g.state.get("bets",[]).is_empty(),"clean second match")
	closing=true
	owner.stop()
	advance(55,true)
	check(hub.rooms.is_empty(),"room closes")
	check(closed.size()==7,"every guest was told why the match closed")
	check(guests.all(func(g):return g.state.is_empty() and not g.connected),"no stale session")

func finish():
	for g in guests:g.stop()
	hub.close()
	print("Full table ",season," rounds / Duo ",pairs," / results ",trials," / tickets ",picks,
		" / auctions ",sales," / bids ",bids," / max result ",max_size," bytes / rejoined ",returns," / checks ",tests," / failed ",fail)
	if not fail:print("PASS full table / ",closed.size()," guest closures")
	quit(int(fail>0))
