extends RefCounted

const BANK:=Vector3(-10.,0.,-58.)
const PYRE:=Vector3(-10.,0.,-51.)

static func build(kit,district) -> void:
	# The brothers' feet are 507 mm inland. Keep the centre run of steps
	# low and clear so the offering falls on the wet tread below them.
	kit.prop(district.root,"RiteSteps",BANK)
	kit.prop(district.root,"RiteBowls",PYRE)
	kit.on_ground(district.root,"RiteShingle",[
		Vector4(-16.214,-57.946,.16,1.14),Vector4(-13.946,-58.234,-.31,.927),
		Vector4(-5.726,-58.117,.183,.871),Vector4(-3.81,-57.442,-.37,1.188),
		Vector4(-17.716,-53.163,1.577,1.34),Vector4(-1.491,-52.072,-1.449,1.224)])
	kit.on_ground(district.root,"RiteDrift",[
		Vector4(-17.796,-56.814,.091,1.079),Vector4(-1.741,-56.291,2.792,.907)])
	kit.on_ground(district.root,"RiteIsle",[
		Vector4(-20.681,-65.746,.269,1.224),Vector4(2.151,-70.51,-.511,1.538),
		Vector4(-13.492,-82.91,3.278,1.614),Vector4(-33.548,-79.791,2.616,2.327)])
