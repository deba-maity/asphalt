extends SceneTree
# Capture the actual evaluated bone transforms. The heel and ball markers match
# the ones used by the runtime foot controller. Coordinates are world metres.
const FILES=preload("res://mithila/space/assets.gd")
const PERSON=preload("res://mithila/space/performer.gd")
const WEDDING=preload("res://mithila/space/promise/vows.gd")
const MARKS=preload("res://scripts/paired_performance.gd")
var cache: Dictionary={}
var output: FileAccess
var rate:=60.
var couple: Dictionary={}
var vows:=WEDDING.new()

func _initialize() -> void: call_deferred("capture")

func person(role: String,location: String):
	var paths:=FILES.files(role,location)
	for p in paths:
		if not cache.has(p):cache[p]=load(p)
	var p=PERSON.new()
	root.add_child(p)
	p.assemble(role,location,cache)
	return p

func capture() -> void:
	var args:=OS.get_cmdline_user_args()
	if args.size()<1:quit(2);return
	var path:=args[0]
	if args.size()>1:rate=float(args[1])
	output=FileAccess.open(path,FileAccess.WRITE)
	if not output:quit(3);return
	cache[FILES.MOTION]=load(FILES.MOTION)
	cache[FILES.DIALOGUE]=load(FILES.DIALOGUE)
	for id in ["rama","sita"]:
		var p=person(id,"wedding")
		p.transform=MARKS.mark(id,true)
		couple[id]=p
		for i in range(16):p.acting(p.rest_clip,1./rate,.3+i/rate,0.,{},0.,"warm",Vector3.INF,true)
	for i in range(int(rate*10.9)+1):
		var t:=i/rate
		for id in couple:
			var actor=couple[id]
			vows.walk_round(actor,id,1./rate,t,t)
			write_pose("fire",id,actor,t)
	for id in couple:couple[id].free()
	couple.clear()
	for id in ["rama","sita"]:
		var p=person(id,"wedding")
		p.transform=MARKS.mark(id,true)
		couple[id]=p
		for i in range(16):p.acting(p.rest_clip,1./rate,.3+i/rate,0.,{},0.,"warm",Vector3.INF,true)
	for i in range(int(rate*5.5)+1):
		var t:=i/rate
		for id in couple:
			var actor=couple[id]
			var clip: String="chapter/GiveHand" if id=="sita" else "chapter/TakeHand"
			actor.acting(clip,1./rate,t,t,{},t,"vow",Vector3.INF)
			write_pose("together",id,actor,t)
	for id in couple:couple[id].free()
	couple.clear()
	for id in ["rama","lakshmana","sita","bharata"]:
		var p=person(id,FILES.costume(id))
		if id=="sita" or id=="bharata":
			p.pace_clip="promise/PacePiper" if id=="sita" else "promise/PaceDrummer"
			p.pace_offset=.37
		for s in ["walk","run","turn","curve"]:
			p.position=Vector3.ZERO
			p.rotation.y=0.
			p.stop()
			for i in range(int(rate*5.5)+1):
				var t:=i/rate
				var dir:=Vector3.BACK
				if s=="curve":dir=dir.rotated(Vector3.UP,t*1.05)
				if s=="turn":
					if t>1.3:dir=-dir
					if t>2.9:dir=Vector3.RIGHT
				var speed:=2.89 if s=="run" else 1.76
				if t<.4 or t>4.5:speed=0.
				p.walk(dir*speed,1./rate,Rect2(-200,-200,400,400),t)
				write_pose(s,id,p,t)
		p.free()
	output.close()
	quit()

func v(p: Vector3) -> Array:
	return [p.x,p.y,p.z]

func write_pose(s: String,id: String,p,t: float) -> void:
	var row: Array=[s,id,t,p.motion,p.rotation.y,v(p.position),v(p.eye_position()),v(p.palm(true)),v(p.palm(false))]
	for side in 2:
		row.append(v(p.feet.mark(side,true)))
		row.append(v(p.feet.mark(side,false)))
	if id=="sita" and p.finery.joints.size()==4:
		var swings: Array=[]
		for vec in p.finery.sway: swings.append([vec.x,vec.y])
		row.append(swings)
	output.store_line(JSON.stringify(row))
