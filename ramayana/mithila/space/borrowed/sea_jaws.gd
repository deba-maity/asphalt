extends RefCounted

# Both meetings are staged around a real aperture. The hinges are at the
# rear of the mouth, so the lip and tips move with the width of the gape.
const G=preload("res://mithila/space/dandaka/carving.gd")
const IVORY:=Color("f4e6bd")
const GOLD:=Color("f3b750")
const DARK:=Color("320e20")
const RED:=Color("983448")
var root:=Node3D.new()
var head:=Node3D.new()
var jaw:=Node3D.new()
var throat:Node3D
var serpent:=true
var membrane:MeshInstance3D
var fork:Node3D

func build(parent:Node3D,cobra:bool) -> void:
	parent.add_child(root)
	serpent=cobra
	var costume=preload("res://mithila/space/company/library.gd").create("Surasa" if cobra else "Simhika")
	if costume:
		root.add_child(costume)
		costume.add_to_group("campaign_creature")
		# The open water encounter controls the hinge in world space.
		# The presentation rig instead measured it above a waterline.
		costume.rotation.y=PI
		costume.find_child("Sea",true,false).position=Vector3.ZERO
		costume.find_child("Sea",true,false).rotation=Vector3.ZERO
		head.free()
		jaw.free()
		head=costume.find_child("Gaze",true,false)
		jaw=costume.find_child("Jaw",true,false)
		membrane=costume.find_child("Folding cheek",true,false)
		fork=costume.find_child("Fork",true,false)
		open(.0,.0)
		return
	root.add_child(head)
	root.add_child(jaw)
	if preload("res://mithila/space/ensemble/companions.gd").sea(root,head,jaw,cobra):
		var inside=G.new()
		inside.oval(Vector3(.0,.0,-.122),Vector3(1.191,1.,.413),DARK,16)
		throat=inside.finish(root)
		return
	var hide:=Color("22807b") if cobra else Color("52324b")
	var light:=Color("72c9a3") if cobra else Color("975247")
	var skin:=G.new()
	var neck:=G.new()
	var lower:=G.new()
	var lips:=Color("491931")
	if cobra:
		var prev:=Vector3(1.06,-9.,1.05)
		for k in 17:
			var u:=k/16.
			var p:=Vector3(1.2*cos(u*4.73),-8.+8.*u,1.318+.417*sin(4.19*u))
			neck.rod(prev,p,1.85-u*.83,1.847-u*.87,hide,18)
			neck.rod(p,p+Vector3.UP*.11,1.861-u*.84,1.874-u*.84,light,18)
			prev=p
		# Stripes and paired ocelli on the raised hood.
		for s:float in [-1.,1.]:
			var a:=Vector3(.26*s,-3.1,1.45)
			var b:=a
			for j in 15:
				var u:=j/14.
				var outer:=Vector3(s*(.17+2.68*pow(sin(u*PI),.652)),-3.15+5.58*u,1.437-.78*sin(u*PI))
				var inner:=Vector3(.0,outer.y,1.548)
				neck.section(a,outer,inner,b,hide if j%4 else GOLD,light)
				neck.rod(a,outer,.117,.136,GOLD if j>4 else hide,7)
				a=outer
				b=inner
			var at:=Vector3(s*2.01,.243,.818)
			for j in 3:
				neck.oval(at-Vector3.BACK*.032*j,Vector3(.513-j*.17,.684-j*.214,.091),[GOLD,hide,light][j],9)
	else:
		neck.oval(Vector3(.0,.0,1.19),Vector3(1.764,1.894,1.874),hide,13)
		for i in 20:
			var a:=TAU*i/20.
			var side:=Vector3(sin(a),cos(a),.0)
			var bend:=Vector3(-side.y,side.x,.0)
			var at:=side*1.18+Vector3.BACK*.484
			var curl:=side*(2.27+.21*sin(i*1.6))+bend*.263+Vector3.BACK*.613
			neck.rod(at,curl,.374,.19,light if i%5==1 else hide,7)
			neck.rod(curl,curl+side*.41+bend*.664+Vector3.BACK*.82,.192,.01,Color("261827"),7)
	neck.finish(root)
	var hollow:=G.new()
	hollow.oval(Vector3(.0,.0,-.122),Vector3(1.191,1.,.413),DARK,12)
	throat=hollow.finish(root)
	skin.oval(Vector3(.0,.472,-.873),Vector3(1.334,.724,1.403),hide,16)
	skin.oval(Vector3(.0,.316,-1.739),Vector3(1.067,.439,.684),light,12)
	skin.oval(Vector3(.0,.018,-1.323),Vector3(1.267,.18,1.168),lips,16)
	lower.oval(Vector3(.0,-.218,-1.133),Vector3(1.193,.382,1.281),hide,15)
	lower.oval(Vector3(.0,-.04,-1.138),Vector3(1.167,.209,1.218),RED,14)
	lower.oval(Vector3(.0,.081,-1.457),Vector3(.466,.159,.824),Color("d35454"),11)
	for s:float in [-1.,1.]:
		var eye:=Vector3(.869*s,.714,-1.704)
		skin.oval(eye,Vector3(.321,.27,.218),GOLD,11)
		skin.oval(eye+Vector3(-.02*s,.0,-.187),Vector3(.069,.217,.058),DARK,10)
		skin.oval(eye+Vector3(-.04*s,.09,-.228),Vector3.ONE*.041,IVORY,5)
		skin.rod(eye+Vector3(.39*s,.27,.293),eye+Vector3(-.34*s,.137,-.04),.133,.081,light,8)
		skin.oval(Vector3(.373*s,.487,-2.319),Vector3(.138,.063,.049),DARK,7)
		if not cobra:
			var brow:=eye+Vector3(.14*s,.117,.377)
			skin.rod(brow,brow+Vector3(.46*s,.92,-.54),.233,.027,IVORY,8)
		for i in 6:
			var a:=i*.244+.281
			var p:=Vector3(1.04*s*sin(a),.008,-1.28-cos(a))
			var fang:=i==1
			var h:=.706 if fang else .184+.112*sin(i*1.03)
			skin.rod(p,p+Vector3(-.051*s,-h,.13),.127 if fang else .069,.006,IVORY,9)
			lower.rod(p*.9,p*.898+Vector3(.0,.348 if i==2 else .153,.01),.071,.007,IVORY,7)
	if cobra:
		skin.oval(Vector3(.0,1.15,-1.33),Vector3(.302,.201,.261),GOLD,8)
		skin.oval(Vector3(.0,1.268,-1.415),Vector3(.184,.123,.15),RED,7)
	skin.finish(head)
	lower.finish(jaw)

func open(amount:float,t:float) -> void:
	var angle:=clampf(amount,.0,1.)
	root.rotation.z=.042*sin(1.41*t)
	if membrane:
		# Match the two hinge angles and the four corners of the flexible
		# cheek to the same aperture used for the player's passage.
		var upper:=1.-angle
		var lower:=angle
		head.rotation=Vector3(-deg_to_rad(lerpf(5. if serpent else 7.,18.,angle)),.0,.0)
		jaw.rotation=Vector3(deg_to_rad(lerpf(14. if serpent else 16.,35. if serpent else 36.,angle)),.0,.0)
		membrane.set_blend_shape_value(0,upper*(1.-lower))
		membrane.set_blend_shape_value(1,lower*(1.-upper))
		membrane.set_blend_shape_value(2,upper*lower)
		if fork:
			fork.rotation.y=sin(t*12.7)*.153
			fork.rotation.x=.074*cos(t*14.8)
		return
	head.rotation.x=.079+.537*angle
	jaw.rotation.x=-.146-.736*angle
	throat.scale.y=.45+.895*angle
