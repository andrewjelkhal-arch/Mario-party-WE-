extends RefCounted
## Board turns. Only the host needs the seed. Clients receive the current
## order, and no draw here advances the private dice or arena generators.
const C=preload("res://core/config.gd")

static func _shuffle(indices: Array,margin: int,seed_value: int) -> void:
	var draw=RandomNumberGenerator.new()
	draw.seed=seed_value
	for j in range(indices.size()-1-margin,margin,-1):
		var pos=draw.randi_range(margin,j)
		var keep=indices[pos]
		indices[pos]=indices[j]
		indices[j]=keep

# Each eight-round cycle gives every seat one opening. The two ends of
# a pair are its openers. In cycle one the first and last are already set.
static func _full_table(pair: int,quick: bool,seed_value: int) -> Array:
	var order=range(C.MAX_PLAYERS)
	if pair==0:return order
	var first_cycle=pair<4
	_shuffle(order,int(first_cycle),seed_value^(0x511b472e+pair/4*3167))
	if first_cycle and not quick:
		# Spread late and early starters across opposite ends of each
		# pair. Seats 0 and 7 have already led rounds one and two.
		var late=order.filter(func(j):return j>=4 and j!=7)
		var early=order.filter(func(j):return j<=3 and j!=0)
		order=[0,early[2],late[2],early[0],late[0],early[1],late[1],7]
	var first=C.FULL_OPENERS[2*pair%C.MAX_PLAYERS]
	var indices=order.slice(first)+order.slice(0,first)
	if pair==1 and not quick:
		# The third round is the first permit. Give the later half of
		# the initial draw earlier access to the remaining empty land.
		var inside=indices.slice(1,indices.size()-1)
		inside.sort()
		inside.reverse()
		return [indices.front()]+inside+[indices.back()]
	_shuffle(indices,1,seed_value^(0x5343231c+pair*48371))
	return indices

# Keep all the remaining openers distinct. In a four-seat game, rotate
# the four roles on each lap. In an odd group use a reversed interior
# for the first permit. Both ends always get one opening per cycle.
static func _small_table(count: int,pair: int,seed_value: int) -> Array:
	var order=range(count)
	if pair==0:return order
	var remaining=range(count-2,0,-1)
	_shuffle(remaining,0,seed_value^0x792012e6)
	var leads=[0,count-1]+remaining
	var shift=pair*2/count if count%2==0 else 0
	var front=(leads[(pair*2)%count]+shift)%count
	var back=(leads[(pair*2+1)%count]+shift)%count
	order.erase(front)
	order.erase(back)
	if pair==1 and count%2:order.reverse()
	else:_shuffle(order,0,seed_value^(0x28dcd4cf+pair*34133))
	return [front]+order+[back]

static func for_round(s: Dictionary,seed_value: int,balanced: bool=true) -> Array:
	var count=s.seats.size()
	var turn=s.round-1
	var full=not s.duo and count==C.FULL_OPENERS.size()
	var order=[]
	var quick=s.rounds==C.QUICK
	# On the middle-size boards the longer matches retain the original
	# rotation. The new openings helped most with only four rounds to play.
	var small=not s.duo and count>=4 and count<8 and (quick or count in [4,7])
	if balanced and (full or small):
		var positions=_full_table(turn/2,quick,seed_value) if full else _small_table(count,turn/2,seed_value)
		for index in positions:
			order.append(s.priority[index])
		if turn%2:order.reverse()
		return order
	# Preserve existing matches exactly, including an odd round saved
	# before its paired reversal. Keep opposite partners half a lap apart.
	var direction=1 if turn%2==0 else -1
	var first=C.FULL_OPENERS[turn%count] if full else -turn
	for j in count:
		order.append(s.priority[posmod(first+direction*j,count)])
	return order
