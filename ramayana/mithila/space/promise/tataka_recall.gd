extends RefCounted
# The first extraordinary weapon is a lesson in restraint. A missed
# recall lands harmlessly across the river. No shots are spent on people.
const BANK:=Vector3(-1.32,.23,22.19)
const SPAN:=1.68
var w
var start:=Vector3.ZERO
var turn:=Vector3.ZERO
var launched:=.0
var attempts:=0
var recalled_at:=.0

func build(journey) -> void:
	w=journey

func launch(origin:Vector3) -> void:
	start=origin
	attempts+=1
	launched=w.clock
	w.flight.nocked_at=launched
	w.flight.arrow.show()
	w.fx("loose",-5.,.8)
	w.battle.set_phase("outbound")
	w.text_time=.0
	tick(.0)

func path(t:float) -> Vector3:
	return start.lerp(BANK,t)+Vector3.UP*(4.73*t*(1.-t))

func recall() -> void:
	if w.phase!="outbound":return
	recalled_at=clampf((w.clock-launched)/SPAN,.0,1.)
	if recalled_at<.12:
		w.toast("First let the arrow leave the string.",.54)
		return
	turn=path(recalled_at)
	w.battle.set_phase("inbound")
	w.fx("promise-flight",-5.,1.35)

func tick(_dt:float) -> void:
	var t:float=w.battle.age
	var point:Vector3
	var direction:Vector3
	if w.phase=="outbound":
		var ratio:=clampf(t/SPAN,.0,1.)
		point=path(ratio)
		direction=(path(ratio+.001)-point).normalized()
		if ratio>=1.:
			w.flight.arrow.hide()
			w.clearing.scatter(point)
			w.fx("promise-peg",-13.,.75)
			w.say("Vishvamitra","Let it leave the bow. Call it back before it touches the earth.",3.84)
			w.battle.set_phase("invoke")
			return
	elif w.phase=="inbound":
		var ratio:=clampf(t/lerpf(.34,.84,recalled_at),.0,1.)
		var hand:Vector3=w.hero.palm(false)
		point=turn.lerp(hand,ratio)+Vector3.UP*(1.96*ratio*(1.-ratio))
		# Retreat nock first, with the point kept away from the prince.
		direction=(turn-hand-Vector3.UP*(1.96*(1.-2.*ratio))).normalized()
		if ratio>=1.:
			w.flight.arrow.hide()
			w.fx("promise-arrival",-10.,1.14)
			w.advance()
			return
	else:return
	w.flight.arrow.align_from(point,direction)

func progress() -> float:
	return clampf((w.clock-launched)/SPAN,.0,1.)
