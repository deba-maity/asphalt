extends RefCounted

var return_lamp:=false
var invert_homes:=false
var long_bend:=false

# Steer through the story actions with the same axes as an analogue stick.
# All actions still pass through the normal input locks.
func petition(w,rounds:=false) -> void:
	var office=w.tasks.office
	var dest:Vector2=office.destination()
	if office.state=="order":
		dest=office.MARKS[int(rounds)]
		if office.nearest()!=int(rounds):
			w.manual_move=(dest-office.at).limit_length(1.)
			return
	if office.state=="pour" and office.pouring and office.level<.733:return
	if office.verb()!="":
		w.action()
		return
	if office.state in ["hear","order","seal","reserve","carry","fetch"]:
		w.manual_move=(dest-office.at).limit_length(1.)

func riverwork(w,paired:=false) -> void:
	var b=w.tasks.riverwork
	if b.state=="channel" and b.side!=(-1 if paired else 1):
		w.manual_move.x=-1. if paired else 1.
	elif b.verb()!="":
		if b.verb()!="Skip":w.action()
	elif b.state=="test":
		var which:=2 if paired else 0
		if b.selected!=which:w.manual_move.x=signf(float(which-b.selected))
		else:w.manual_move.y=1.
	elif b.state=="weave":w.manual_move.x=-b.side
	elif b.state=="push":w.manual_move=Vector2.UP
	elif b.state=="tie":
		if b.length<.94:w.manual_move.x=b.side
		else:w.manual_move.y=1.

func restraint(w,guard:=false) -> void:
	var choice=w.tasks.brother
	if choice.state=="approach":
		var goal:Vector2=choice.CAPTAIN if guard else choice.HAND
		if choice.at.distance_to(goal)>.25:
			w.manual_move=(goal-choice.at).normalized()
			return
	if choice.verb()!="":w.action()
	elif choice.state=="lower":w.manual_move=Vector2.DOWN

func cottage(w,east:=false,skip_motion:=false) -> void:
	var j=w.tasks.joinery
	if j.state=="select":
		var index:=(4 if east else 0) if j.first<0 else (1 if east else 3)
		if j.cursor==index:w.action()
		else:w.manual_move.x=signf(float(index-j.cursor))
	elif j.verb()!="":
		if j.verb()!="Skip" or skip_motion:w.action()
	elif j.state=="hoist" and not j.almost():w.manual_move.x=signf(j.skew)
	elif j.state in ["plant","hoist","cover"]:w.manual_move.y=-1.
	elif j.state=="bind":w.manual_move.y=1.
	elif j.state=="plait":w.manual_move.x=1. if east and j.cursor==0 else float(j.direction())

func street_exit(w,use_signal:=false) -> void:
	var drive=w.tasks.street_exit
	if use_signal and drive.verb()!="":
		w.action()
		return
	if drive.mark==1 and drive.remaining()<6.:w.manual_move=Vector2(-drive.side,-1.).normalized()
	elif drive.mark==3 and drive.remaining()<14.:w.manual_move=Vector2(drive.side,-1.).normalized()
	else:w.manual_move=Vector2.UP

func settlement(w) -> void:
	var s=w.tasks.settlement
	if s.recover>.0:return
	match s.state:
		"households":
			var homes=s.homes
			if homes.retry>.0:return
			if homes.phase=="decide" and invert_homes and homes.picked==homes.active:
				w.roll()
				return
			if homes.phase=="lift":w.manual_move=homes.suggested()
			elif s.verb()!="":w.action()
			elif homes.phase in ["find","take","guide","carry","protect","signal"]:
				w.manual_move=homes.suggested().limit_length(1.)
		"wheel":
			var helper=s.stuck
			if helper.phase=="press":w.manual_move.y=1.
			elif helper.ready():w.action()
			elif helper.phase in helper.WALK:w.manual_move=(helper.goal()-helper.feet).limit_length(1.)
		"guard":
			var x:float=s.WATCH[s.wave]-s.position_x
			if absf(x)>.216:w.manual_move.x=clampf(x*4.,-1.,1.)
			elif not s.guard:w.action()
		"signal","dismount":w.action()
		"advance":w.manual_move=s.rush.recommended().limit_length(1.)
		"shoot":
			var bow=s.shooter
			if bow.flight or bow.release_time>=.0 or bow.hits==bow.hit.size():return
			if not bow.reply.ready():return
			if bow.reply.released and not bow.reply.arrived:
				w.roll()
				return
			var next:int=bow.reply.index if bow.reply.index>=0 and not bow.hit[bow.reply.index] else bow.hit.find(false)
			var p:Vector2=bow.projected(next)*w.size
			if w.touch:
				if not bow.holding or bow.pull>=.96:
					var finger:=InputEventScreenTouch.new()
					finger.pressed=not bow.holding
					finger.index=1
					finger.position=p
					if w.director.profile.tap_draw:
						finger.pressed=true
						w.handle(finger)
						finger.pressed=false
					w.handle(finger)
			else:
				if not bow.holding:bow.press(true)
				bow.point(p)
				if bow.pull>=.96:bow.press(w.director.profile.tap_draw)
		"ride":
			var side:float=s.ROUTE[s.road_index]-s.position_x
			w.manual_move=Vector2(clampf(side*2.,-1.,1.),-.83).limit_length(1.)
		"potter":
			var k=s.kiln
			if k.phase not in ["walk","carry"]:return
			var collect:bool=return_lamp and k.phase=="walk"
			var point:Vector2=k.STAND if collect else Vector2(s.POTTER.x,s.POTTER.z)
			if (collect and k.next_to_lamp(s)) or k.near_family(s):w.action()
			else:w.manual_move=(point-s.visit).normalized()

func choice(w) -> void:
	var c=w.tasks.choice
	if c.state=="line" and c.offset*c.wind<.894:w.manual_move.x=c.wind
	elif c.state=="collect" and c.offset<.829:w.manual_move.x=1.
	elif c.options()!="":w.action()

func crow(w) -> void:
	var c=w.tasks.crow
	if c.state in ["warn","watch"]:
		var gap:float=c.screen.x-c.cursor
		w.manual_move.x=clampf(gap*16.,-1.,1.)
		if c.focused and c.age>1.31:w.action()

func rescue(w) -> void:
	var r=w.tasks.rescue
	if r.state=="brace":w.manual_move.y=1.
	if r.state=="path":
		if long_bend and r.aid.path==0:w.roll()
		else:w.action()
	if r.state=="cover" and not r.aid.lifted:w.action()
	if r.state in ["cross","reach","drive"]:
		var delta:Vector2=r.goal()-r.foot
		if r.state=="drive":delta.y=.0
		w.manual_move=(delta*2.).limit_length(1.)
		if r.state=="reach" and r.safe:w.action()
