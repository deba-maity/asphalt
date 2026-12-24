extends RefCounted

# The string can travel in either direction and the player may hold the
# first lift indefinitely. Breathing and the onlookers use elapsed time.
const BOW:=preload("res://scripts/ceremonial_bow.gd")
var observing:=false
var active:=false
var grip:=Vector3.ZERO
var gaze:=Vector3.ZERO
var family_glance:=.0
var attention:=.0
var previous:=-1.
var yielding:=.0
var rest:=.0
var lids:=.0
var brows:=.0
var concern:=.0
var warmth:=.0
var breath:=.0
var focus:=.0

func witness(mark:Vector3,concern_for_sita:=.0)->void:
	family_glance=concern_for_sita
	observing=true
	grip=mark

func beat(t:float,a:float,b:float,c:float,d:float)->float:
	return smoothstep(a,b,t)*(1.-smoothstep(c,d,t))

func sample(combat,body,dt:float,time:float)->void:
	active=observing or (body.actor=="rama" and body.motion=="chapter/CeremonialLift")
	if not active:
		previous=-1.
		rest=.0
		yielding=.0
		return
	combat.begin()
	var t:float=combat.stamp
	var rate:float=(t-previous)/maxf(.0001,dt) if previous>=.0 and dt>.0 else 1.
	previous=t
	var waiting:=beat(t,1.58,1.89,1.98,2.39)*(1.-smoothstep(.02,.54,absf(rate)))
	rest=lerpf(rest,waiting,1.-exp(-dt*4.6))
	yielding=lerpf(yielding,smoothstep(.03,.74,-rate),1.-exp(-dt*8.6))
	if observing:watch(combat,body,t,time)
	else:lift(combat,body,t,time)
	observing=false

func lift(c,body,t:float,time:float)->void:
	var bend:=beat(t,.04,.35,.39,.674)
	var press:=beat(t,.926,1.19,1.25,1.669)
	var take:=beat(t,1.08,1.62,1.69,2.27)
	var pull:=BOW.tension(t)
	var after:=t-BOW.BREAK
	var recoil:=beat(after,.0,.125,.144,.629)
	var catch:=beat(after,.087,.319,.356,.864)
	var inspect:=beat(after,.417,.94,1.14,1.69)
	var heave:=sin(2.62*time)*rest
	var exhale:=sin(2.62*time-.8)*rest
	c.tension=pull
	c.impact=recoil
	# Plant before lifting, move from the forward knee onto the rear heel
	# while drawing. The hips absorb the recoil after the shoulders open.
	var shift:=Vector3(.031*press-.024*pull+.012*heave-.033*catch,
		-.026*bend-.046*press-.028*pull-.059*catch-.012*exhale-.028*yielding,
		.031*press-.044*pull-.032*catch+.024*yielding)
	c.transfer(body,shift)
	var pitch:=.038*bend+.061*press-.089*take-.041*pull-.143*recoil+.063*catch+.085*inspect
	pitch+=.021*heave+.063*yielding
	var twist:=.078*take+.044*pull-.157*recoil+.111*inspect-.045*exhale
	c.turn(0,.59*pitch,.48*twist,-.041*take-.031*press)
	c.turn(1,.41*pitch,.52*twist,.038*pull+.042*catch)
	c.turn(2,-.7*pitch+.046*pull+.149*inspect+.076*yielding,-twist+.173*inspect,.064*recoil)
	c.turn(3,.018*recoil+.043*press,.091*recoil,-.128*recoil+.031*heave)
	c.turn(4,-.065*recoil,.089*recoil+.039*pull,.044*recoil-.037*exhale)
	c.turn(5,.042*catch,-.072*recoil,.058*press)
	c.turn(6,-.123*recoil,.114*recoil,-.065*pull-.083*recoil)
	c.turn(8,.165*recoil+.041*exhale,-.079*catch,-.078*recoil)
	# Check the nock while taking a breath. After the break inspect the
	# lower limb as it comes down, then find the court again.
	var glance:=.55+.37*sin(time*1.87)
	attention=clampf(rest*glance+.74*yielding+.86*inspect,.0,.93)
	gaze=body.to_global(Vector3(.087+.254*inspect,1.147-.192*inspect,.617))
	lids=beat(after,.044,.098,.175,.298)
	brows=.069+.091*take+.343*recoil+.154*inspect
	concern=.071+.079*press+.139*yielding
	focus=.169+.233*press+.405*pull+.151*take+.047*heave
	breath=.069+.131*press+.093*rest+.061*heave+.267*catch
	warmth=.0

func watch(c,body,t:float,time:float)->void:
	var daughter:bool=body.actor=="sita"
	var after:=t-BOW.BREAK-(.047 if daughter else .109)
	var rise:=beat(t,.45,1.69,1.91,2.45)
	var brace:=beat(t,1.56,2.97,3.25,3.53)
	var startle:=beat(after,.0,.153,.219,.622)
	var recover:=smoothstep(.31,1.37,after)
	var listen:=sin(time*(1.954 if daughter else 1.66)+(.27 if daughter else 1.94))*rest
	var lean:=.052*rise+.041*brace-.105*startle+.028*listen+.051*yielding
	var sway:=(.068 if daughter else -.044)*startle
	var scan:=.114*listen+.092*yielding
	c.transfer(body,Vector3(sway*.33,-.032*startle+.009*listen,.024*brace-.037*startle))
	c.turn(0,lean*.43,.046*rise-.32*family_glance,sway)
	c.turn(1,lean*.57,-.051*brace-.409*family_glance,.61*sway)
	c.turn(2,.072*rise-.117*startle+.086*recover,scan-.151*startle-.156*family_glance,.051*listen-sway)
	c.turn(3,-.077*startle,.082*startle,.14*startle)
	c.turn(4,-.054*brace-.039*listen,.072*startle,-.093*startle)
	c.turn(5,-.109*startle,.0,.08*startle)
	c.turn(7,-.303*startle-.101*brace,-.172*startle,.0)
	attention=clampf(.873*rise+.14*rest+.088*listen+.82*recover,.0,.94)
	gaze=grip
	lids=beat(after,.0,.047,.123,.247)
	warmth=.061+(.246 if daughter else .092)*recover
	brows=.093+.177*rise+.229*brace+.061*listen+.452*startle+.159*recover
	concern=.094+.107*brace+.053*listen+.17*yielding
	focus=.094+.164*brace+.085*startle
	breath=.037+.14*rise+.038*listen+.383*startle

func face(actor)->void:
	actor.shape("Notice",brows)
	actor.shape("Concern",concern)
	actor.shape("Focus",focus)
	actor.shape("Breath",breath)
	actor.shape("Welcome",warmth)
	actor.shape("Smile",warmth*.44)
	var slot:int=actor.slots.get("Blink",-1)
	if slot>=0 and lids>.01:actor.shape("Blink",maxf(actor.last[slot],lids))
