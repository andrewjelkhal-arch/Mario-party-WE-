extends SceneTree
## Enumerate every roll for both side markets. The expected result is
## computed from the faces without calling the production outcome helper.
const Model=preload("res://core/match.gd")
const Checkpoint=preload("res://core/checkpoint.gd")
const Bulletin=preload("res://ui/bulletin.gd")
const C=Model.C
const B=Model.B
const L=Model.Ledger
const D=Model.DiceMarket
const F=L.Field
var failed=0
var checks=0
var split=[0,0,0]
var classic=[0,0]

func check(value: bool,line: String) -> void:
	checks+=1
	if value:return
	if failed<10:printerr("FAIL ",line)
	failed+=1

func match_up(number: int,paired: bool,duo: bool) -> void:
	var m=Model.new()
	m.start(4,duo,C.ROUNDS,1575+number)
	var s=m.s
	s.seats[s.turn].pos=16
	for a in s.accounts:
		a.cash=100
		a.debt=57
	if not paired:
		# An empty first event still changes the next offer.
		m._civic(16)
		for i in 4:m.decide(i,s.epoch,"prop",-1)
		m._market_result()
		check(s.market.has("rival") and s.market.won.is_empty(),"no free tickets on a pass")
	m._civic(16)
	check(paired==s.market.has("rival") and s.timer==C.DECISION_SECONDS,"alternating within original window")
	if paired:
		var rival=s.market.rival
		check(not B.same(s,s.turn,rival),"opposing wallets")
		check(D.label(s,0)==s.seats[s.turn].name and D.label(s,1)==s.seats[rival].name,"two participants")
	var funds=[]
	for j in s.accounts.size():funds.append(B.worth(s,B.holder(s,j)))
	var picks=[0,1,1,-1]
	for i in 4:
		check(m.decide(i,s.epoch,"prop",picks[i]),"stake or pass")
		check(not m.decide(i,s.epoch,"prop",1-picks[i]),"no second order")
		check(B.worth(s,i)==funds[s.seats[i].team],"hold the stake in net worth")
	check(Checkpoint.snapshot(s),"guest can return before rolling")
	var remaining=number
	var dice=[]
	for j in (4 if paired else 3):
		dice.append(1+remaining%6)
		remaining/=6
	var a=dice[0]+dice[1]
	var b=dice[2]+(dice[3] if paired else 0)
	var answer=-1 if a==b else int(a<b)
	if not paired:answer=int(a+b>=11)
	if not duo:
		if paired:split[answer if answer>=0 else 2]+=1
		else:classic[answer]+=1
	s.market.dice=dice
	m._close_forecast()
	check(s.phase=="notice" and s.notice_key=="market","reveal")
	check(Checkpoint.snapshot(s),"guest can return after rolling")
	check(s.market.won.is_empty()==(answer<0),"ties have no winners")
	check(not m.decide(3,s.epoch,"prop",0),"no late ticket")
	var entry=L.latest(s)
	if paired:
		check(entry[F.KIND]==L.Kind.ROLL_OFF and entry[F.WHO]==s.turn and entry[F.OTHER]==s.market.rival,"ledger participants")
		check(entry[F.TAG]/D.RADIX==a and entry[F.TAG]%D.RADIX==b,"ledger scores")
	else:check(entry[F.KIND]==L.Kind.FORECAST and entry[F.TAG]==a+b,"ledger total")
	for j in s.accounts.size():
		var wins=0
		var losses=0
		var wagers=0
		for i in 4:
			if s.seats[i].team!=j:continue
			var staked=picks[i]>=0
			var won=staked and answer==picks[i]
			check(won==(i in s.market.won),"winning list")
			wagers+=int(staked)
			wins+=int(won)
			losses+=int(not won and staked and answer>=0)
		var reward=wins*(C.PROP_PAY-C.PROP_COST)
		var cost=losses*C.PROP_COST
		var account=s.accounts[j]
		check(account.cash==100-cost and account.debt==57-reward,"return principal before paying interest")
		check(L.involves(s,entry,j)==(wagers>0),"zero changes remain on final statement")
		check(L.change(entry,j).net==reward-cost and B.worth(s,B.holder(s,j))==funds[j]+reward-cost,"stake counted once")
	var team=Bulletin.local_market(s,[0,1])
	var net=L.change(entry,0).net+(0 if duo else L.change(entry,1).net)
	check(team.value==net,"local display never counts a wallet twice")

func mismatches() -> void:
	var m=Model.new()
	m.start(8,true,12,83144)
	var s=m.s
	s.seats[s.turn].pos=16
	s.accounts[0].cash=C.PROP_COST
	s.accounts[1].cash=C.PROP_COST-1
	m._civic(16)
	var rival=s.market.rival
	for wrong in [s.turn,s.turn^1,9,"Vix",-1]:
		s.market.rival=wrong
		check(not Checkpoint.snapshot(s),"invalid rival")
	s.market.rival=rival
	check(not m.decide(2,s.epoch,"prop",0) and not s.market.picks.has(2),"no negative balances")
	check(m.decide(0,s.epoch,"prop",1) and not m.decide(1,s.epoch,"prop",1),"partner cannot spend same stake")
	for i in range(1,8):m.decide(i,s.epoch,"prop",-1)
	s.market.dice=[1,6,5,2]
	m._close_forecast()
	var first=var_to_bytes(s)
	m._market_result()
	m._close_forecast()
	check(first==var_to_bytes(s),"repeat close cannot repay twice")
	check(Checkpoint.snapshot(s),"restored tie")
	check(s.accounts[0].cash==C.PROP_COST and s.market.won.is_empty(),"full cash refund")
	for dice in [[1,6,5],[1,6,5,0],[7,6,5,2],[1,6,5,2,3],[1,6,"?",2]]:
		s.market.dice=dice
		check(not Checkpoint.snapshot(s),"malformed roll")
	s.market.dice=[1,6,5,2]
	var row=L.latest(s)
	var tag=row[F.TAG]
	row[F.WALLETS]=0
	check(not Checkpoint.snapshot(s),"missing refund in the ledger")
	row[F.WALLETS]=1
	for bad in [0,D.RADIX*D.RADIX,1,2*D.RADIX+1,5*D.RADIX+5]:
		row[F.TAG]=bad
		check(not Checkpoint.snapshot(s),"malformed posted totals")
	row[F.TAG]=tag
	row[F.OTHER]=s.turn^1
	check(not Checkpoint.snapshot(s),"no ledger pairing within a team")

func _initialize() -> void:
	for duo in [false,true]:
		for n in 1296:match_up(n,true,duo)
		for n in 216:match_up(n,false,duo)
	mismatches()
	check(split==[575,575,146],"exactly balanced pairs")
	check(classic==[108,108],"fair high or low")
	print("Roll-off ",split," • classic ",classic," • ",checks," checks • ",failed," failures")
	if not failed:print("PASS roll-off")
	quit(int(failed>0))
