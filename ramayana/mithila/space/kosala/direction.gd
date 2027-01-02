extends RefCounted

# A performance stays in the current world. For reverses, keep both
# lenses on the same side of the players' line and offset the listeners.
const CAST:={
	"home":["rama","sita","lakshmana","dipika","potter"], "street":["dipika","rama","lakshmana","potter"],
	"quay":["dipika","rama","potter"], "flowers":["dipika","rama","potter"], "guard":["warden","rama"],
	"canopy":["rama","lakshmana"], "king":["dasharatha","rama"],
	"manthara":["kaikeyi","manthara"], "boons":["dasharatha","kaikeyi"],
	"call":["sumantra","rama","lakshmana"], "word":["rama","kaikeyi","dasharatha"],
	"mother":["kausalya","rama"], "wife":["rama","sita"], "arms":["lakshmana","rama"],
	"gifts":["sita","rama","lakshmana"],"furrow":["trijata","rama"],
	"cast":["trijata","rama","lakshmana"],"drove":["sita","lakshmana","rama"],"blessing":["trijata","rama"],
	"quay_again":["dipika","rama","potter"], "flowers_again":["dipika","rama","potter"],
	"farewell":["dasharatha","rama","sita","sumantra"],"wheels":["sumantra","rama","lakshmana","sita","potter","dipika"],
	"pursuit":["sumantra","rama","lakshmana","sita","dasharatha","kausalya"],"dust":["dasharatha","kausalya","kaikeyi"],
	"sleep":["rama","lakshmana","sita"],"tracks":["sumantra","rama"],
	"friend":["rama","guha","lakshmana","sita"], "watch":["guha","lakshmana"],
	"water":["guha","rama"], "return":["rama","sumantra","lakshmana","sita"],
	"prayer":["sita","rama","lakshmana"],"forest":["rama","sita","lakshmana"],
	"traces":["lakshmana","sita","rama"],"stalk":["lakshmana","rama","sita"],
	"figs":["sita","rama","lakshmana"],"counsel":["rama","lakshmana","sita"],
	"smoke":["sita","rama","lakshmana"],
	"confluence":["bharadvaja","rama","sita","lakshmana"],
	"timber":["lakshmana","sita","rama"], "shade":["sita","rama","lakshmana"],
	"sage":["valmiki","rama","lakshmana","sita"],
	"threshold":["sita","lakshmana","rama"],"atwater":["sita","lakshmana"],
	"spoor":["lakshmana"],"hearth":["lakshmana","rama","sita"],
	"hill":["rama","sita","lakshmana"],"house":["lakshmana","sita","rama"],
	"sixth":["dasharatha","kausalya"],"downpour":["prince"],"unseen":["prince"],
	"reeds":["prince","ascetic"],"parents":["prince","father","mother"],
	"lastwater":["father","mother","ascetic","prince"],"breath":["dasharatha","kausalya"],
	"silent":["bharata","shatrughna"],"waiting":["dipika","bharata","shatrughna"],
	"ashes":["bharata","kaikeyi"],"innocence":["kausalya","bharata","shatrughna"],
	"mercy":["shatrughna","manthara","bharata","warden"],"council":["vasishtha","bharata","sumantra","shatrughna"],
	"shore":["sumantra","bharata","shatrughna"],"intent":["guha","bharata","shatrughna"],
	"ingudi":["guha","bharata","shatrughna"],"fleet":["guha","bharata","kausalya","kaikeyi"],
	"noise":["sita","rama","lakshmana"],
	"sal":["sita","lakshmana","rama"],"standard":["lakshmana","rama","bharata","shatrughna"],
	"search":["bharata","sumantra","shatrughna"],"waymarks":["shatrughna","bharata"],
	"brothers":["bharata","rama","sita","lakshmana","shatrughna"],"meeting":["bharata","rama","sita","lakshmana","shatrughna"],
	"widows":["kausalya","kaikeyi","vasishtha"],
	"welcome":["rama","kausalya","sita","lakshmana","kaikeyi","vasishtha"],
	"bearers":["lakshmana","rama","sita","bharata","shatrughna"],
	"ford":["sumantra","rama","sita","lakshmana","bharata","shatrughna"],
	"rites":["rama","bharata","lakshmana","sita","shatrughna","sumantra"],"plea":["bharata","rama","lakshmana","sita","shatrughna"],
	"counselors":["vasishtha","bharata","rama","sita","lakshmana","shatrughna"],"parting":["rama","bharata","sita","lakshmana","shatrughna","vasishtha"],
	"sandals":["rama","bharata","sita","lakshmana","shatrughna","vasishtha"],"regent":["bharata","sumantra","vasishtha","shatrughna"],
	"outskirts":["bharata","shatrughna","sumantra"],"ground":["shatrughna","bharata","sumantra"],
	"consecrate":["bharata","sumantra","vasishtha","shatrughna"],
	"milk":["dipika","bharata","shatrughna","sumantra"],"pasture":["trijata","bharata","shatrughna","dipika"],
	"landing":["bharata","dipika","shatrughna","pilot","ferryman"],"wagon":["bharata","sumantra","shatrughna","dipika"],
	"distribute":["dipika","potter","bharata","shatrughna"],
	"report":["shatrughna","bharata","vasishtha","sumantra"],"empty":[]
}
const GESTURES:={
	"look":"promise/Indicate","recall":"promise/Study","smile":"promise/Answer",
	"show":"promise/Indicate","map":"promise/River","assure":"promise/Answer",
	"ask":"promise/Answer","firm":"promise/Word","bless":"promise/Blessing",
	"warn":"promise/Indicate","vow":"promise/Promise","grief":"promise/GatherHands",
	"fall":"promise/Balance","edict":"promise/Indicate","kneel":"promise/Salute",
	"welcome":"chapter/Welcome","turn":"promise/HearCall","pray":"promise/Salute",
	"offer":"promise/GuideWater","help":"promise/Protect","present":"promise/GatherHands",
	"step":"promise/WitnessElder","lift":"promise/Raise","bow":"promise/Salute"
}
# Time to let each answer land. Kaikeyi already knows the term of
# exile. It takes Rama a breath to accept it. Skips still use cue().
const WORD_PAUSES:=[.66,.23,.55,.18,1.10,.28,.4]
var anchor:=Vector3.ZERO
var front:=Vector3.BACK
var side:=Vector3.RIGHT
var previous:Dictionary={}
var names:Array
var speaker:=""
var listener:=""
var beat:=""
var scene:=""
var instant:=false
var shot:=-1
var frames:=0
var lens_plan:=preload("res://mithila/space/kosala/lens.gd").new()

func begin(group) -> void:
	var w=group.walk
	scene=w.passage
	names=CAST[scene]
	previous.clear()
	anchor=w.props.stage(scene,w.place(w.target_point))
	front=Vector3.BACK
	side=Vector3.RIGHT
	if scene in ["quay","flowers","quay_again","flowers_again","guard","confluence"]:
		front=Vector3.RIGHT if anchor.x<0. else Vector3.LEFT
		side=front.rotated(Vector3.UP,PI*.5)
	if scene=="rites":
		front=Vector3.FORWARD
		side=Vector3.LEFT
	var positions:=[Vector2(-.91,.0),Vector2(.91,.0),Vector2(-1.92,-.63),Vector2(1.93,-.71),Vector2(1.194,-1.437),Vector2(-.803,-1.68)]
	if scene=="silent":positions=[Vector2(-.743,.0),Vector2(.687,-.194)]
	if scene=="waiting":positions=[Vector2(-.473,-.091),Vector2(.493,.091),Vector2(1.64,-.521)]
	if scene=="innocence":positions=[Vector2(-.433,.0),Vector2(.429,.073),Vector2(1.62,-.945)]
	if scene=="council":positions=[Vector2(-1.37,.085),Vector2(-.55,-.326),Vector2(1.443,.096),Vector2(.551,-.322)]
	if scene=="cast":positions=[Vector2(.0,.0),Vector2(1.76,1.38),Vector2(-1.74,1.27)]
	if scene=="watch":positions=[Vector2(-1.235,.062),Vector2(1.284,.113)]
	if scene=="friend":positions=[Vector2(-.89,-.145),Vector2(.89,.145),Vector2(-2.26,-.67),Vector2(-1.75,-1.49)]
	if scene=="return":positions=[Vector2(-.362,.0),Vector2(.361,.0),Vector2(-1.786,-.61),Vector2(-1.134,-1.691)]
	if scene=="street":positions=[Vector2(-.88,.03),Vector2(.891,.0),Vector2(1.902,-.678),Vector2(-1.68,-.642)]
	if scene in ["quay","flowers","quay_again","flowers_again"]:positions[2]=Vector2(-1.707,-.59)
	if scene=="home":
		for i in names.size():
			var spot:Vector3=w.props.street.roof.STONE[i]
			positions[i]=Vector2(spot.x,spot.z)
	if names.size()==1:positions[0]=Vector2.ZERO
	if scene=="shore":positions=[Vector2(-.901,.0),Vector2(.91,.0),Vector2(-1.92,-.378)]
	if scene=="king":positions=[Vector2(-.364,.02),Vector2(.362,.0)]
	if scene=="search":positions=[Vector2(-1.352,.21),Vector2(.014,-.946),Vector2(1.352,.21)]
	if scene in ["consecrate","regent"]:positions=[Vector2(.843,-.37),Vector2(-1.04,.563),Vector2(1.744,-1.291),Vector2(-1.475,-1.49)]
	if scene=="word":positions=[Vector2(-.936,-.39),Vector2(.99,.43),Vector2(.0,-2.174)]
	if scene=="mother":positions=[Vector2(-.392,.0),Vector2(.379,.053)]
	if scene=="wife":positions=[Vector2(-.386,.0),Vector2(.375,.046)]
	if scene=="farewell":positions=[Vector2(-.346,.0),Vector2(.355,.062),Vector2(-1.73,-.647),Vector2(1.869,-.836)]
	if scene=="shade":positions=[Vector2(1.51,.287),Vector2(2.972,-.627),Vector2(4.18,-1.314)]
	if scene=="rites":positions=[Vector2(-.53,0),Vector2(.72,0),Vector2(-1.79,-.3),Vector2(1.95,-.59),Vector2(-2.971,-.531),Vector2(2.986,-.741)]
	for id:String in group.cast:
		var who=group.cast[id]
		previous[id]=[who.transform,who.visible]
		group.showing(id,id in names)
		if id not in names:continue
		var ix:=names.find(id)
		var place:Vector2=positions[ix]
		who.stop()
		who.travelling=false
		who.position=anchor+side*place.x+front*place.y
		who.set_meta("waiting_host",false)
		var gaze:Vector3=front*.51-side*place.x
		if scene=="rites":gaze=Vector3.BACK
		if scene in ["silent","cast"]:gaze=Vector3.FORWARD
		if scene=="word":
			if id=="dasharatha":gaze=Vector3(-.142,.0,1.)
			elif id=="rama":gaze=Vector3(.936,.0,-1.784)
			else:gaze=Vector3(-1.926,.0,-.82)
		if scene in ["king","mother","wife","farewell","friend","return"] and ix<=1:gaze=front*.065-side*place.x
		who.rotation.y=atan2(gaze.x,gaze.z)
		who.pose(who.rest_clip,.03,.0)
	w.view.has_shown=false
	w.view.manual_camera=false
	w.district.crowd.direct(true)
	shot=-1

func change(group) -> void:
	var w=group.walk
	var row:Array=w.lines[w.line]
	var last:=speaker
	speaker=String(row[0]).to_lower()
	beat=row[4]
	listener=names[0] if not names.is_empty() else ""
	if last in names and last!=speaker and w.line>0:listener=last
	elif listener==speaker and names.size()>1:listener=names[1]
	if scene=="word":
		if w.line<WORD_PAUSES.size():w.line_time=maxf(w.line_time,float(w.director.audio.take(row[2]).get("seconds",row[3]))+WORD_PAUSES[w.line])
		if w.line in [0,6]:listener="dasharatha"
		elif speaker=="kaikeyi":listener="rama"
	if scene in ["quay","flowers","street"] and w.line==0:listener="rama"
	if scene=="meeting" and speaker=="sita":listener="rama"
	instant=true
	frames=0

func play(group,dt:float) -> void:
	var w=group.walk
	var time:float=w.line_clock
	var duration:float=w.line_time
	var fraction:=clampf(time/maxf(.25,duration),.0,1.)
	if scene=="word" and w.line==4:
		# The room goes quiet as Kaikeyi lowers her wrist.
		var fall:=float(w.lines[w.line][3])+.074
		if time>=fall and time-dt<fall:w.foley.play("bangle",-21.5)
	var voice:Dictionary=w.director.audio.take(w.lines[w.line][2])
	var speech_time:float=w.director.audio.dialogue_seconds(time)
	for id:String in names:
		group.cast[id].response.cue(id,scene,w.line,speaker,beat,speech_time,voice)
	if w.props.exile and scene in w.props.exile.SCENES:
		w.props.exile.play(self,dt,fraction,voice,speech_time)
		frames+=1
		return
	for id:String in names:
		# The archer samples the draw and release once per frame below.
		if scene=="unseen" and w.line<3:continue
		var actor=group.cast[id]
		var leading:=id==speaker
		var other:=listener if leading or speaker not in names else speaker
		var interest:Vector3=group.cast[other].eye_position() if other!=id else anchor+Vector3.UP+front*2.
		if scene=="house":
			interest=w.props.shelter.ceremony.sight(id,w.line,fraction,interest)
		if scene=="rites" or leading and beat in ["pray","offer","present","step","bow"]:
			interest=anchor+Vector3.UP*.55+front*.69
		elif leading and beat=="grief":
			# Keep the plea addressed to the other person. Let the eyes
			# drop during a difficult phrase and find them again.
			var dip:=smoothstep(.081,.29,fraction)*(1.-smoothstep(.44,.768,fraction))
			if scene=="farewell" or (scene=="boons" and w.line==4):dip*=.42
			if scene=="boons" and w.line==7:dip=smoothstep(.36,.73,fraction)
			interest.y-=minf(.38,actor.position.distance_to(interest)*.157)*dip
		if scene in ["consecrate","report"]:interest=Vector3(.0,.563,11.614)
		if scene=="outskirts":interest=group.cast["sumantra"].eye_position() if id=="bharata" else group.cast["sumantra"].position+Vector3(.0,1.293,-6.)
		if scene=="ground" and w.line==1 and fraction>.42:interest=Vector3(.0,.51,11.47)
		if scene=="distribute" and w.line==0:interest=group.cast["potter" if id=="dipika" else "dipika"].eye_position()
		if scene=="widows":interest=Vector3(5.052,.123,41.312) if w.line!=2 or id!="vasishtha" else group.cast.kausalya.eye_position()
		if scene=="welcome":
			interest=group.cast.kausalya.eye_position() if id in ["sita","rama"] else group.cast.kaikeyi.eye_position() if id=="lakshmana" else group.cast.lakshmana.eye_position() if id=="kaikeyi" else group.cast.rama.eye_position() if w.line==0 else group.cast.sita.eye_position()
		if scene=="rites":interest=Vector3(5.,.09,44.142 if w.line==0 else 41.31)
		if scene=="ford" and id in ["sita","bharata","shatrughna","lakshmana"]:interest=group.cast.rama.eye_position()
		if scene=="shore" and (w.line==1 or w.props.fleet.signalled):interest=Vector3(13.,2.379,65.)
		if scene=="search" and w.tasks.mode=="disarm" and id!="sumantra":
			interest=anchor+Vector3(-1.62 if id=="bharata" else 1.62,.071,.927)
		if scene=="ingudi":
			interest=w.props.fleet.thread if w.line==2 else anchor
			if w.tasks.mode=="grass":interest=w.props.fleet.thread if w.tasks.bharata.mark==1 else w.props.fleet.CAMP+w.props.fleet.BEDS[0]
			if w.line==3:interest=group.cast.guha.eye_position() if leading else w.hero.eye_position()
		if scene in ["brothers","meeting"]:
			interest=group.cast.bharata.eye_position() if id=="rama" else group.cast.rama.eye_position()
		if scene=="silent":interest=Vector3(-1.695,2.013,58.3)
		if scene=="smoke":interest=Vector3(37.,8.,-56.)
		if scene=="traces" and w.line==0:interest=anchor
		if scene=="figs":interest=Vector3(34.41,1.185,22.)
		if scene=="cast" and w.line<2:interest=Vector3(-18,1.1,-33)
		if scene in ["sal","standard"]:
			if id=="lakshmana":
				interest=w.props.ridge.climb.ROAD if w.line==0 or scene=="sal" else w.view.actors.rama.eye_position()
			else:interest=w.view.actors.lakshmana.eye_position()
		if scene=="standard" and id in ["bharata","shatrughna"]:interest=Vector3(25.,1.392,-56.)
		if scene=="noise" and w.line==0:interest=Vector3(35.,.741,14.)
		if scene=="waymarks":
			if w.line==0:interest=w.props.ridge.MARKS[0]+Vector3(.423,1.38,.454)
			if w.line==2:interest=w.props.ridge.HEARTH+Vector3.UP*4.4
		if scene=="manthara":
			interest=group.cast.kaikeyi.eye_position() if id=="manthara" else group.cast.manthara.eye_position()
			if w.props.street.gift.on_roof(w.line,fraction):interest=Vector3(.0,1.4,48.)
			elif (w.line==1 and fraction>.562) or (w.line==2 and fraction<.417):
				interest=w.props.street.gift.ornament.global_position
			elif w.line==3 and id=="kaikeyi":interest=anchor+Vector3(.68,1.124,2.5)
		if scene=="home":interest=w.props.street.roof.sight(id,w.line,fraction)
		if scene in ["wing","perch"] and w.props.raptor:interest=w.props.raptor.head.global_position
		if w.props.memory:interest=w.props.memory.sight(id,scene,w.line,interest)
		if scene=="king" and id=="rama" and w.line<3 and w.props.palace.mango.choice==1:
			interest=w.props.palace.mango.piece.global_position
		if scene=="word":interest=w.props.family.word_sight(id,w.line,time)
		var ray:Vector3=interest-actor.position
		if scene=="regent":interest=anchor+Vector3.UP*.614
		if scene=="mother" and id=="kausalya" and w.line>0:interest.y-=.64
		if scene=="farewell" and id=="dasharatha" and w.line==1:interest.y-=.46
		# The seated king turns at the waist. His feet stay planted.
		if scene!="rites" and not (scene=="word" and id=="dasharatha") and ray.length()>.55:
			var facing:=atan2(ray.x,ray.z)
			actor.rotation.y=rotate_toward(actor.rotation.y,facing,dt*1.45)
		var take:String=actor.rest_clip
		var mood:="warm"
		if leading:
			take=GESTURES.get(beat,actor.rest_clip)
			if id=="sita" and beat=="vow":take="promise/VowSita"
			take=actor.response.delivery(take)
			if beat in ["grief","pray","help","bless","kneel","offer","recall"]:mood="tender"
			if beat in ["warn","fall"]:mood="alarm"
			if beat in ["firm","edict","vow"]:mood="resolve"
		elif names.size()>1:
			take=actor.response.listen(actor.rest_clip,id==listener)
			if beat in ["edict","fall","warn"]:mood="alarm"
			elif beat=="grief":mood="loss"
			elif id==listener:mood="tender"
		if id=="potter":
			if scene in ["flowers_again","quay_again"]:mood="loss"
			if w.line==1:take="promise/Salute"
		if beat=="grief" and leading:mood="loss"
		if scene=="boons":
			if id=="dasharatha" and w.line>=3:mood="loss" if w.line>=6 or w.line==4 else "alarm"
			if id=="kaikeyi":mood="resolve"
		if scene=="word":
			if id=="kaikeyi":mood="resolve"
			elif id=="dasharatha":mood="loss"
			elif w.line<5:mood=["tender","loss","alarm","resolve","loss"][w.line]
		if scene=="mother" and id=="kausalya" and w.line<2:mood="loss"
		if scene=="wife" and id=="sita" and w.line in [0,1,3,4]:mood="resolve"
		if scene=="farewell" and id=="dasharatha":mood="loss"
		if scene in ["meeting","rites","ashes"] and (scene!="meeting" or w.line>1):mood="loss"
		if scene=="mercy":
			if id=="manthara":mood="alarm"
			elif id=="shatrughna":mood="resolve" if w.line<3 else "loss"
			if id=="bharata" and w.line==2 and fraction>.024 and fraction<.483:take=actor.pace_clip
		if scene=="fleet" and w.line==1 and id in ["kausalya","kaikeyi"] and fraction>.13:take=actor.pace_clip
		if scene=="brothers" and id in ["bharata","shatrughna"]:
			if w.line==0 and fraction<.38+.094*int(id=="shatrughna"):take=actor.pace_clip
			else:take=actor.rest_clip
		if scene=="distribute" and id in ["dipika","potter"]:
			take=actor.pace_clip if id=="potter" and w.line==1 and fraction>.403 else actor.rest_clip
		if scene in ["milk","landing","wagon"] and id=="dipika":take=actor.rest_clip
		if scene in ["outskirts","ground","consecrate","regent","report"]:
			if scene in ["outskirts","consecrate","regent"] or id=="bharata":take=actor.rest_clip
			mood="resolve" if scene=="consecrate" else "tender"
		if scene in ["sandals","parting"]:
			take=actor.rest_clip
			mood="tender"
			if scene=="parting" and w.line==1 and fraction>.228 and id in ["bharata","shatrughna"]:take=actor.pace_clip
		if scene in ["plea","counselors"]:
			mood="resolve" if id=="rama" and w.line==3 else "tender"
			if id=="sita" or scene=="plea" and w.line>=2 and id in ["bharata","rama"]:take=actor.rest_clip
		if w.props.memory:
			mood="loss" if scene not in ["downpour","unseen"] else "resolve"
			if scene in ["sixth","breath","reeds","lastwater"] or id in ["mother","father"]:take=actor.rest_clip
			if scene=="unseen" and w.line>=2:mood="alarm"
		if scene=="manthara":
			take=actor.pace_clip if id=="manthara" and w.line==0 and fraction>.602 else actor.rest_clip
			if id=="kaikeyi":mood="alarm" if w.line==2 else "resolve" if w.line==3 else "warm"
			elif w.line<=2:mood="resolve"
		if scene=="home":take=actor.rest_clip
		if scene=="house":
			take=w.props.shelter.ceremony.motion(id,w.line,fraction,take)
		if scene in ["welcome","widows"]:
			mood="tender" if (scene=="welcome" and w.line in [1,2]) else "loss"
			take=actor.rest_clip
			if scene=="widows" and w.line==0 and fraction<.586:take=actor.pace_clip
		if scene in ["bearers","ford","rites"]:
			mood="loss"
			if scene=="ford":
				var walking:bool=fraction>.437 and fraction<.965 if w.line==0 else w.line==1 and fraction<.586
				if id not in ["rama","sumantra"]:walking=w.line==0 and fraction<.732
				take=actor.pace_clip if walking else actor.rest_clip
			if scene=="rites":take=actor.rest_clip
			if scene=="bearers" and id=="lakshmana":take=actor.rest_clip
		if scene=="meeting":
			mood="loss" if w.line>=2 else "tender"
			if w.line>=3:take=actor.rest_clip
		if scene=="sal" and id=="lakshmana":
			if w.line==0 and fraction>.113 and fraction<.766:take=actor.pace_clip
			elif w.line==1:take=actor.rest_clip
		if scene=="standard" and w.line==3 and id in ["bharata","shatrughna"]:take=actor.pace_clip
		if scene=="standard" and id=="lakshmana":
			take="promise/Salute" if w.line==4 and fraction>.719 else actor.rest_clip
		if scene=="ashes" and w.line==3 and id=="kaikeyi" and fraction<.794:take=actor.pace_clip
		if scene=="innocence":mood="loss" if w.line<3 else "tender"
		if scene=="council" and id in ["bharata","shatrughna"] and w.line==2 and fraction<.41:take=actor.pace_clip
		if scene=="cast" and w.line==0 and id=="trijata":take="promise/Indicate"
		if not actor.player.has_animation(take):take=actor.rest_clip
		var length:float=actor.player.get_animation(take).length
		var sample:float=actor.response.delivery_phase(fraction)*length if leading else actor.response.listen_time(length)
		if take==actor.rest_clip:sample=fposmod(w.acting_clock+names.find(id)*.77,maxf(.001,length))
		if take==actor.pace_clip:sample=actor.directed_stride(dt,length)
		if scene=="ford" and take==actor.pace_clip:sample=fposmod(w.line_clock*.574,length)
		if scene=="friend" and w.line==0 and id in ["rama","guha"] and (fraction<.226 or (fraction>.61 and fraction<.798)):
			take=actor.pace_clip
			sample=fposmod(w.line_clock*1.096,1.)*actor.player.get_animation(take).length
		actor.acting(take,dt,sample,w.clock,voice if leading else {},speech_time,mood,interest)
		w.view.sync_shadow(id)
	w.props.pose(scene,beat,w.line,fraction)
	frames+=1

func camera(group,dt:float) -> void:
	var w=group.walk
	var t:=smoothstep(.0,w.line_time,w.line_clock)
	var wide:bool=speaker=="narrator" or w.line==0 and names.size()>1 and scene!="word"
	var centre:=anchor+Vector3.UP*1.1
	var eye:=centre+front*(5.36 if names.size()>2 else 4.)+Vector3.UP*.47
	var lens:=36.
	var cut:=int(w.line)
	if wide:
		eye+=side*lerpf(-.68,.19,t)-front*.58*t
		if beat=="sunrise":eye+=Vector3(.43,3.,4.)*(1.-t*.83)
	elif speaker in names and scene!="word":
		var who=group.cast[speaker]
		var look:Vector3=who.eye_position()
		var frame:=lens_plan.portrait(self,group,dt,t)
		eye=frame[0]
		centre=frame[1]
		lens=frame[2]
		if scene=="regent":
			centre=look-Vector3.UP*.19
			eye=centre+front*2.3+side*.62
	var progress:float=w.line_clock/maxf(.25,w.line_time) if w.props.memory or scene in ["wheels","pursuit","dust","home","manthara","house","ford","rites","welcome","widows","plea","counselors","sandals","parting","outskirts","consecrate","report","distribute","wagon","landing"] else t
	var special:Array=w.props.lens(scene,beat,w.line,clampf(progress,.0,1.))
	if not special.is_empty():
		eye=special[0]
		centre=special[1]
		lens=special[2]
		cut=int(special[3]) if scene=="word" else cut+int(special[3])*60
	var clear:Vector3=w.view.clear_sight(centre,eye)
	if clear.distance_to(centre)>.86:eye=clear
	# The camera can stay on the listener when a line changes.
	w.view.frame(eye,centre,lens,dt,cut!=shot or instant and scene!="word")
	var focus:=centre
	var aperture:=.0 if wide else .87
	if not wide and special.is_empty() and speaker in names:
		# With a foreground listener, lock the focal plane to the speaking
		# eyes instead of the empty space allowed for the gaze.
		focus=group.cast[speaker].eye_position()
		aperture=1.23 if lens_plan.intimate else 1.05
	group.portrait.rack(w.view,focus,aperture)
	instant=false
	shot=cut

func end(group) -> void:
	var w=group.walk
	for id:String in previous:
		var member=group.cast[id]
		member.transform=previous[id][0]
		member.stop()
		member.set_meta("waiting_host",id in group.invited)
		group.showing(id,previous[id][1])
	w.props.leave()
	group.portrait.plane.hide()
	w.view.has_shown=false
	w.view.manual_camera=false
	w.district.crowd.direct(false)
	w.view.pitch=.17
	w.view.yaw=wrapf(w.hero.rotation.y+PI,-PI,PI)
