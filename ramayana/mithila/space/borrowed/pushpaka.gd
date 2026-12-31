extends RefCounted
# Pushpaka, with a stepped central pavilion, lotus eaves and paired hamsas.
# The same floor, stairs and open rear entrance serve both landings.
const GOLD:=Color("ebb047")
const LEAF:=Color("ffe689")
const DARK:=Color("743738")
const IVORY:=Color("ffeed5")
const FIG:=Color("447849")
const BARK:=Color("794532")
const U:=Vector3.UP
const L:=Vector3.LEFT
const B:=Vector3.BACK
const DECK_HEIGHT:=.824

static func ship(scenery,parent:Node3D,at:Vector3) -> Node3D:
	var hull:Node3D=scenery.prop(parent,"PushpakaDeck",at)
	scenery.prop(hull,"PushpakaRoof",Vector3.ZERO)
	return hull

static func tree(poses:Array,p:Vector3,height:float,seed:int) -> void:
	var basis:=Basis(U,seed*2.4).scaled(Vector3.ONE*height*.25)
	poses.append(Transform3D(basis,p))

static func orchard(district,parent:Node3D,poses:Array,fruit:=false) -> void:
	if poses.is_empty():return
	var scenery=district.scenery
	scenery.group(parent,"FruitTree",poses)
	scenery.group(parent,"FruitCrown",poses).material_override=district.terraces.grove.canopy
	if fruit:scenery.group(parent,"Mangoes",poses)

static func island(scenery,parent:Node3D,p:Vector3,r:float,height:float) -> void:
	var shore:Node3D=scenery.prop(parent,"GroveIsland",p,p.x*.73)
	var stretch:=1.+.121*sin(1.81*p.z)
	shore.scale=Vector3(r*stretch/7.,height/1.057,r/7.)

static func house(scenery,parent:Node3D,p:Vector3,s:float) -> void:
	scenery.prop(parent,"PlasterHouse",p,.22*sin(p.x),s*.471)

static func ridge(district,parent:Node3D,at:Vector3,yaw:float,size:Vector3) -> void:
	var hill:Node3D=district.scenery.prop(parent,"WesternGhats",at,yaw)
	hill.scale=size
	district.scenery.prop(hill,"HillForest",Vector3.ZERO).material_override=district.terraces.grove.canopy

static func coast(sky,district) -> void:
	var scenery=district.scenery
	var poses:=[]
	for side:float in [-1.,1.]:
		var p:=Vector3(side*20.,.0,-10.)
		island(scenery,sky.root,p,6.61,3.46)
		ridge(district,sky.root,Vector3(side*31.,.0,-32.),-.59*side,Vector3(.939,.393+.128*side,.657))
		if side<.0:
			scenery.prop(sky.root,"LankaCitadel",p+Vector3(-.641,3.447,-1.753),.423,.517)
			scenery.prop(sky.root,"LankaGallery",p+Vector3(.721,3.399,1.413),.421,.487)
			for j in 7:
				var a:=j*.804
				tree(poses,p+Vector3(4.826*sin(a),3.46,4.274*cos(a)),2.364+.422*sin(1.867*j),j)
		else:
			scenery.prop(sky.root,"CoastalKnoll",p+U*3.38)
			for j in 14:
				var a:=TAU*j/14
				tree(poses,p+Vector3(4.83*sin(a),3.46,4.56*cos(a)),2.336+.719*cos(j*3.86),j)
		for k in range(-2,3):
			var stone:=p+Vector3(side*(6.461+1.368*cos(k*1.66)),.0,4.264*k)
			var y:=2.027+.599*sin(k*1.41)
			island(scenery,sky.root,stone,3.3,y)
			if side>.0:
				tree(poses,stone+U*y,2.721+.457*k,k)
				tree(poses,stone+Vector3(1.328,y,1.131),1.812,k+3)
			else:scenery.prop(sky.root,"LankaWatch",stone+U*y,k*.44,.451+.117*cos(1.817*k))
	orchard(district,sky.root,poses)
	scenery.prop(sky.root,"OceanRoad",Vector3.ZERO)

static func land(g,which:String,district,parent:Node3D) -> void:
	var scenery=district.scenery
	# Dress the far bank behind the four landmarks. Preserve their
	# heights and the line of sight to the plume inland.
	for k in range(-2,3):
		var p:=Vector3(23.4*k,.0,-33.9-3.41*sin(k*2.71))
		var size:=Vector3(.777+.063*cos(k*2.17),.56+.233*sin(k*1.793),.772)
		ridge(district,parent,p,.294*sin(k*2.44+.658),size)
		if k%2!=0:
			ridge(district,parent,p+Vector3(-8.71,.0,-14.818),.371*k,Vector3(1.411,.746-.14*k,1.121))
	if which=="tracks":return
	var poses:=[]
	if which=="kishkindha":
		for sign_x:float in [-1.,1.]:
			for k in 6:
				var pos:=Vector3(sign_x*(14.+sin(k*3.901)*5.),.0,k*6.-18.)
				var rise:=5.761+3.443*cos(k*1.993+sign_x)
				var stack:Node3D=scenery.prop(parent,"CoastalKnoll",pos,k*.794)
				stack.scale=Vector3(1.47,rise/4.,1.387)
				scenery.prop(parent,"LankaWatch",pos+U*rise,.164*k,.39)
		island(scenery,parent,Vector3.ZERO,9.648,1.221)
		g.rod(U*1.219,U*1.293,6.811,6.793,Color("debf78"),16)
	else:
		for j in 3:
			var foot:=Vector3(-15.+j*15.,.0,-12.+7.*(j%2))
			island(scenery,parent,foot,7.177,1.057)
			for k in 15:
				var a:=TAU*k/15.+.217*sin(j*2.831+k*3.71)
				var r:=5.153+.861*cos(3.848*k+j)
				tree(poses,foot+Vector3(sin(a)*r,1.057,cos(a)*r),2.053+.817*sin(j+k*2.291),k)
			if j==0:
				scenery.prop(parent,"CoastalKnoll",foot)
				tree(poses,foot+U*4.,3.254,1)
			elif j==1:
				scenery.prop(parent,"JatayuStone",foot+U*1.057)
			else:house(scenery,parent,foot+U*1.057,2.157)
		orchard(district,parent,poses)
