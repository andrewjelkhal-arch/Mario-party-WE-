extends SceneTree
## Does a CPU partner take a human's last stake? Grouped wallet sweep
## deliberately over-represents low balances. It is not a play frequency.
const C=preload("res://core/config.gd")
const B=preload("res://core/bank.gd")
const Match=preload("res://core/match.gd")
const Orders=preload("res://ui/orders.gd")
var failures=0
var tallies={}
var played=0

func measure(key: String,flag: bool=true) -> void:
	if flag:tallies[key]=tallies.get(key,0)+1

func _initialize() -> void:
	var m=Match.new()
	for i in 2:
		for cash in [0,10,19,20,29,39,40,55,65,80,110,120,150,175,210,250,325,400,525,750,1025,1500,2250]:
			for seed_value in range(30,50):
				for market in [true,false]:
					m.start(4,true,C.QUICK,seed_value,[],-1,false,C.NORMAL,false,[i])
					var s=m.s
					s.accounts[0].cash=cash
					if market:m._civic(16)
					else:m._finale()
					var o=Orders.new()
					o.reset(s,[i])
					var before=o.values(s,i)
					var initial=o.amounts[i]
					m.tick(2.0,[i],{})
					o.refresh(s,i)
					var tag="forecast" if market else "pool"
					measure(tag+"_can",not before.is_empty())
					measure(tag+"_lost",not before.is_empty() and o.values(s,i).is_empty())
					measure(tag+"_revised",o.amounts[i]!=initial)
					measure(tag+"_reduced",not before.is_empty() and (o.values(s,i).is_empty() or o.values(s,i).back()<before.back()))
					measure(tag+"_loan",s.accounts[0].debt>0)
					measure(tag+"_bot_spent",s.accounts[0].cash<cash)
					played+=1
	if tallies!={"pool_can":920,"forecast_can":800}:
		printerr("FAIL mixed allowance ",tallies)
		failures+=1
	duels()
	if not failures:print("PASS partner ",played," wallet cases / ",tallies)
	quit(int(failures>0))

func duels() -> void:
	var m=Match.new()
	for human in 2:
		var partner=human^1
		for duelist in [human,partner,2]:
			for seed_value in range(96):
				m.start(6,true,4,seed_value,[],-1,false,C.NORMAL,false,[human])
				var s=m.s
				var side=[[duelist],[4]]
				m._prepare(0,side,false,4,-1,[],0,0)
				var money=B.account(s,human).cash
				m.tick(2.0,[human],{})
				var ticket=B.bet_of(s,partner)
				if ticket.is_empty() or (ticket.amount>0 and (not ticket.private or duelist!=human)):
					printerr("FAIL teammate risk ",ticket)
					failures+=1
					return
				measure("personal",ticket.amount>0)
				if B.account(s,human).cash!=money or B.account(s,human).debt!=0:
					printerr("FAIL debit before human choice")
					failures+=1
					return
				for b in s.bets:
					if b.seat>=2 and b.amount>0 and not b.private:measure("cpu_orders")
	if tallies.get("personal",0)==0 or tallies.get("cpu_orders",0)==0:
		failures+=1
		printerr("FAIL bots no longer play ",tallies)
