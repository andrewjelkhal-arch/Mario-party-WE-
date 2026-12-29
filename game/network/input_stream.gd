extends RefCounted
## Button presses are repeated on the ordinary input channel. The host
## consumes a press once even when several packets land in one physics step.
## Movement and held actions always use the newest sample.
const C=preload("res://core/config.gd")
const RECOVERY_TICKS=10
var local={}
var immediate=false
var remote={}

func reset() -> void:
	local.clear()
	remote.clear()
	immediate=false

func release(seat: int) -> void:
	remote.erase(seat)

func collect(seats: Array, moves: Dictionary, tick: int) -> Array:
	var rows=[]
	immediate=false
	for seat in seats:
		if not moves.has(seat):
			# Pausing or losing the seat cancels any unconfirmed presses.
			if local.erase(seat):immediate=true
			continue
		var m=moves[seat]
		if not local.has(seat):
			local[seat]={"a":false,"b":false,"at_a":0,"at_b":0,"moving":false}
			immediate=true
		var last=local[seat]
		var moving=m.dir.length_squared()>0.01
		if last.a!=m.a or last.b!=m.b or last.moving!=moving:
			immediate=true
		if m.a and not last.a:last.at_a=tick
		if m.b and not last.b:last.at_b=tick
		last.a=m.a
		last.b=m.b
		last.moving=moving
		rows.append([seat,m.dir,m.a,m.b,last.at_a,last.at_b])
	return rows

func receive(seats: Array, rows: Array, tick: int) -> bool:
	if tick<=0 or rows.size()>seats.size() or seats.is_empty():return false
	var submitted={}
	for row in rows:
		if not row is Array or row.size()!=6 or not row[0] is int or row[0] not in seats or submitted.has(row[0]):return false
		if not row[1] is Vector2 or not row[1].is_finite() or not row[2] is bool or not row[3] is bool:return false
		for k in [4,5]:
			if not row[k] is int or row[k]<0 or row[k]>tick or (row[k-2] and row[k]==0):return false
		submitted[row[0]]=row
	# Apply the whole device atomically, including seats with no active input.
	for seat in seats:
		if not submitted.has(seat):
			release(seat)
			continue
		var row=submitted[seat]
		if not remote.has(seat):
			remote[seat]={"at_a":0,"at_b":0,"pulse_a":false,"pulse_b":false}
		var frame=remote[seat]
		frame.age=0.0
		frame.dir=row[1].limit_length()
		frame.a=row[2]
		frame.b=row[3]
		if row[4]>frame.at_a:
			frame.at_a=row[4]
			frame.pulse_a=tick-row[4]<=RECOVERY_TICKS
		if row[5]>frame.at_b:
			frame.at_b=row[5]
			frame.pulse_b=tick-row[5]<=RECOVERY_TICKS
	return true

func consume(moves: Dictionary, dt: float) -> void:
	for seat in remote:
		var frame=remote[seat]
		frame.age+=dt
		if frame.age<=C.INPUT_EXPIRY:
			moves[seat]={"dir":frame.dir,"a":frame.a or frame.pulse_a,
				"b":frame.b or frame.pulse_b,"tap_b":frame.pulse_b}
		frame.pulse_a=false
		frame.pulse_b=false
