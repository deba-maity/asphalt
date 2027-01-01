extends RefCounted

## Build depth behind the early clearings. The same valley passes under the
## party four times, but the entrance to the retreat has a gentler skyline
## than the fallen ridge. Positive Z faces the travelling party.
const PROFILES:={
	"tataka":[[-17.4,36.1,.39,1.42,1.28],[-1.1,30.4,.09,1.16,.67],[16.8,33.6,-.32,1.16,1.46]],
	"siddhashrama":[[-21.8,34.1,.34,1.37,.972],[-4.,27.2,.051,1.49,.491],[15.4,31.1,-.3,1.41,.776]],
	"ahalya":[[-22.,36.1,.12,1.38,.866],[-2.,34.3,-.073,1.29,1.267],[17.3,34.4,-.319,1.26,.617]],
	"homeward":[[-18.4,32.7,.342,1.41,1.117],[1.24,28.6,-.203,1.29,.436],[20.,31.1,-.198,1.16,1.37]]
}


static func at(p:Vector3,yaw:float,s:float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP,yaw).scaled(Vector3.ONE*s),p)


static func canopy(district,place:String,phase:float) -> void:
	# Change height and species on both sides of the broken slope. These
	# go through the same grove rows as the existing trees for culling.
	var trees:={"Fig":[],"Mango":[],"Thicket":[]}
	for i in 18:
		var a:=i*2.384+phase
		var x:=(i-8.47)*2.674+.463*cos(3.227*a)
		var z:=31.4+6.81*sin(a)+2.118*cos(2.993*a)
		var crest:=Vector3(x,-.143,z)
		var height:=1.294+.457*cos(a*4.113)+.734*smoothstep(29.,37.,z)
		if absf(x)<3.34:height*=.812
		var kind:="Mango" if i%3==1 else "Fig"
		trees[kind].append(at(crest,i*1.74,height))
		var understory:=crest+Vector3(sin(i*3.79),.0,2.17)
		trees.Thicket.append(at(understory,phase+i,1.82+cos(a)*.416))
	for i in 14:
		var a:=i*2.813+phase
		var x:=float(i-7)*2.364+1.014*sin(a)
		var lift:=.361+1.116*cos(a*.81)
		var z:=43.261+2.044*sin(2.*a)
		trees.Thicket.append(at(Vector3(x,-.087,z),a,1.679+.917*sin(a)))
		if place!="siddhashrama" and i%4==1:
			trees.Fig.append(at(Vector3(x,-.08,44.514+.48*lift),a,1.17+.293*sin(3.13*a)))
		if i%2==1:
			trees.Mango.append(at(Vector3(x,-.27,85.28+.534*lift),a,.842+.31*absf(lift)))
	for kind in trees:
		if not district.batches.has(kind):district.batches[kind]=[]
		district.batches[kind].append_array(trees[kind])


static func border(kit,district,place:String) -> void:
	var root:Node3D=district.root
	if place=="siddhashrama":
		for side:float in [-1.,1.]:
			var hut:=Vector3(8.81*side,.0,49.73)
			kit.prop(root,"LeafHouse",hut,-.159*side,1.065)
			kit.prop(root,"ShelterPorch",hut,-.159*side,1.065)
	elif place=="ahalya":
		kit.prop(root,"LeafHouse",Vector3(-4.35,.0,55.43))
	var groups:={"SalRidge":[],"CaneBrake":[],"SalFoot":[],"WildFronds":[]}
	var rows:Array=PROFILES[place]
	for row:Array in rows:
		var base:=at(Vector3(row[0],-.13,row[1]),row[2],row[3])
		base.basis.y=Vector3.UP*row[4]
		groups.SalRidge.append(base)
	var phase:float=PROFILES.keys().find(place)*1.91
	canopy(district,place,phase)
	for side:float in [-1.,1.]:
		var yaw:=-side*PI*.5
		for i in 3:
			var a:=phase+i*3.898+side*.73
			var center:=Vector3(side*(19.217+1.313*cos(a)),-.18,47.+i*17.74)
			var wall:=at(center,yaw+.169*sin(a),1.193+.094*cos(a*2.31))
			wall.basis.y=Vector3.UP*(.91+.38*cos(1.191*a))
			groups.SalRidge.append(wall)
		for i in 9:
			var a:=i*2.38+side+phase
			var z:=46.72+i*4.224+1.121*cos(a*.911)
			var p:=Vector3(side*(12.26+1.047*sin(a)),.0,z)
			groups.SalFoot.append(at(p,yaw+.311*cos(1.73*a),.882+.162*sin(2.37*a)))
			if i%3!=1:
				var thicket:=p+Vector3(side*1.411,-.061,1.742)
				groups.CaneBrake.append(at(thicket,yaw+.313*sin(a),1.073+.262*cos(a*2.49)))
			if i%2==0:
				var ferns:=Vector3(side*(9.916+.127*cos(a)),.0,z-.487)
				groups.WildFronds.append(at(ferns,a,.931+.166*cos(2.21*a)))
		var close:=Vector3(side*11.16,-.097,90.113)
		var rear:=at(close,PI+.237*side,1.357)
		rear.basis.y=Vector3.UP*(1.178+.27*side)
		groups.SalRidge.append(rear)
	# Behind the bows and the upper court the view must survive the wide
	# reverse, looking north between the two banks and through the wood.
	for i in 10:
		var a:=phase+i*2.381
		var p:=Vector3((i-4.5)*4.036,.0,38.7+1.663*cos(a))
		if i%3==2:groups.CaneBrake.append(at(p,a*.76,.891+.21*sin(a*4.51)))
		if i%4!=1:
			var ledge:=p+Vector3.BACK*(1.514+1.52*sin(3.13*a))
			groups.SalFoot.append(at(ledge,.622*sin(a),.936+.379*cos(a*1.19)))
	# Do not keep a batch spanning the whole valley. Most cameras face
	# away from at least one of these banks, especially over a shoulder.
	for label in groups:
		var sectors:=[[],[],[],[]]
		for pose:Transform3D in groups[label]:
			var z:=pose.origin.z
			var sector:=0 if z<44. else (3 if z>83. else (1 if pose.origin.x<0. else 2))
			sectors[sector].append(pose)
		for sector:Array in sectors:
			if not sector.is_empty():kit.group(root,label,sector)
