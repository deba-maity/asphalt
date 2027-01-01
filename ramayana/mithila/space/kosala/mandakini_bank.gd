extends RefCounted

# Group both generations under the district. Keep the original clear
# lanes for gathering leaves on the hill and for the young king's hunt.
static func plantains(scenery,stage:Node3D,place:String) -> void:
	var young:=[]
	var fruit:=[]
	if place=="monsoon":
		const BANK=preload("res://mithila/space/kosala/memory.gd").BANK
		for i in 4:
			var p:=BANK+Vector3((-1. if i%2 else 1.)*(3.091+.77*i),.0,.953*sin(i*3.982))
			var row:=young if i in [0,2] else fruit
			row.append(Vector4(p.x,p.z,i*4.368,.714))
	else:
		const BANK=preload("res://mithila/space/kosala/shelter.gd").BANK
		for i in 6:
			var p:=BANK+Vector3((1. if i%2==0 else -1.)*3.631,.0,-1.87+1.968*floorf(i*.5))
			var row:=fruit if i in [1,2] else young
			row.append(Vector4(p.x,p.z,i*1.38,1.067+.124*sin(2.731*i)))
		for i in 4:
			var row:=fruit if i==3 else young
			row.append(Vector4(-20.41+5.494*(i%2),38.83+2.03*floorf(i*.5),i*2.44,.97-.21*sin(1.79*i)))
	scenery.on_ground(stage,"Kadali",young)
	scenery.on_ground(stage,"KadaliFruit",fruit)

static func build(scenery,district,place:String) -> void:
	plantains(scenery,district.root,place)
	if place=="monsoon":return
	# The far bank faces north. Low alternating lips leave open water
	# around the offering at (5,43.57), and for the view from the hut.
	scenery.on_ground(district.root,"WaterShelf",[
		Vector4(-54.5,61.49,3.21,1.41),
		Vector4(-9.71,61.44,3.253,1.163),
		Vector4(13.7,61.19,3.282,.736),
		Vector4(50.7,61.52,3.025,1.328)])
	scenery.on_ground(district.root,"RiverCut",[
		Vector4(-41.2,61.29,3.126,1.12),Vector4(-20.8,62.16,2.843,.941),
		Vector4(24.06,61.86,3.147,1.061),Vector4(39.27,61.781,3.187,.82),
		Vector4(59.62,62.107,3.367,.94)])
	scenery.on_ground(district.root,"ReedSpur",[
		Vector4(-47.61,43.63,.083,.917),Vector4(-26.28,43.46,-.076,.844),
		Vector4(-6.903,43.317,.104,.678),Vector4(17.483,43.681,-.071,.811),
		Vector4(28.,43.611,.153,.714),Vector4(46.141,43.78,-.141,1.12)])
	scenery.on_ground(district.root,"RiverRunnel",[
		Vector4(-18.074,42.,.0,.853),Vector4(5.,42.,.0,1.12),
		Vector4(33.,42.,.0,1.14)])
	# Irregular short patches at path shoulders. Avoid the three building
	# stations, the walk through the leaves and the close camera at the fire.
	scenery.on_ground(district.root,"HillVerge",[
		Vector4(-6.658,-25.871,-.871,1.271),Vector4(6.573,-23.337,-.264,.814),
		Vector4(-9.16,-23.067,.136,.821),Vector4(-5.51,-15.02,1.373,1.219),
		Vector4(5.361,-11.607,1.54,.937),Vector4(4.107,-4.917,1.817,1.437),
		Vector4(-9.564,5.811,.949,1.112),Vector4(-7.576,17.841,1.311,.918),
		Vector4(-.446,16.247,1.823,.874),Vector4(.761,22.197,.84,1.127),
		Vector4(-10.1,21.17,.712,.903),Vector4(-21.17,36.134,1.428,1.324),
		Vector4(-14.91,37.035,-1.231,.873),Vector4(37.161,31.768,1.681,1.263),
		Vector4(28.914,33.379,1.287,1.114),Vector4(29.76,31.299,1.019,.671),
		Vector4(10.07,36.057,.85,1.233),Vector4(1.469,37.801,1.438,.791)])
