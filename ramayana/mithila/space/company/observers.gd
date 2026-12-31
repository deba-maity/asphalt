extends RefCounted

const Walker = preload("res://mithila/space/promise/bystander.gd")
const Extra = preload("res://mithila/space/company/extra.gd")
const Loom = preload("res://mithila/space/company/zari.gdshader")
const Dress = preload("res://mithila/space/company/market_dress.gd")
var wardrobe := Dress.new()
var builds := {}
var root: Node3D
var court := false
var ceremony := false
var mithila := false
var members := {}
var on_camera := {}
var leaving := {}
var clocks := {}
var palette: Array

func start(parent: Node3D, solemn: bool, twilight: bool, city: bool, silks: Array) -> void:
	root = parent
	court = solemn
	ceremony = solemn and twilight
	mithila = city
	palette = silks

func design(person: Walker) -> String:
	# Keep each person's trade, height, path and seed at every distance.
	var seed := person.dye.a
	if not person.gallery_role.is_empty(): return person.gallery_role
	if court and person.trade == 4: return "PalaceGuard"
	if seed >= .42:
		match person.trade:
			0:
				if not court: return "StallKeeper"
			1: return "WaterBearer"
			3:
				if mithila: return "GarlandMaker"
			4: return "BannerBearer" if mithila else "GateSentry"
			5:
				if ceremony: return "WeddingPriest"
			6:
				if not mithila: return "Refugee"
	return "Guest0" + str(person.trade + 1)

func begin() -> void:
	leaving = on_camera
	on_camera = {}

func hide() -> void:
	for person in on_camera: members[person].model.hide()
	on_camera.clear()
	leaving.clear()

func dye(extra: Extra, person: Walker) -> void:
	# The named guests, palace uniform and child in the courtyard keep
	# their own fittings. A market costume is fitted once per arrival.
	if person.gallery_role.is_empty() and person.dye.a<1. and not (court and person.trade == 4):
		builds[person] = wardrobe.fit(extra, person, Dress.CITY_DYES if mithila else palette)
		return
	if person.trade == 4: return
	# Continue the same dye selection as the distant instance. Each actor
	# has their own materials, even when two guests share the same dress.
	var index := roundi(person.dye.r * (palette.size()-1))
	var primary := Color(palette[index])
	var border := Color(palette[(index + 3 + int(person.dye.a*7.)) % palette.size()])
	var hue := .38 if person.trade in [2,5] else .83
	for mat in extra.model.get_meta("palette"):
		if not mat is ShaderMaterial or mat.shader != Loom: continue
		var top: bool = mat.get_shader_parameter("cut") in [0,5,7]
		var cloth: Color = mat.get_shader_parameter("colour")
		var contrast: Color = mat.get_shader_parameter("lining")
		mat.set_shader_parameter("colour", cloth.lerp(border if top else primary, hue))
		mat.set_shader_parameter("lining", contrast.lerp(primary if top else border, hue))
		mat.set_shader_parameter("variety", person.dye.a * 11.)

func present(person: Walker, clock: float, distance2: float, angle: float, quality: int) -> bool:
	var reach: float = [.353, .245, .164][quality]
	var limit := .875 / (maxf(.28, angle) * reach)
	if members.has(person): limit *= 1.14
	if court: limit = maxf(limit, 8. if quality == 0 else 16.)
	if distance2 > limit * limit: return false
	if not members.has(person):
		var extra := Extra.new()
		if not extra.fit(root, design(person)): return false
		dye(extra, person)
		members[person] = extra
	clocks[person] = clock
	leaving.erase(person)
	on_camera[person] = true
	return true

func animate(clock: float) -> void:
	for person in leaving: members[person].model.hide()
	leaving.clear()
	for person: Walker in on_camera:
		var extra: Extra = members[person]
		var seed := person.dye.a
		var t := seed * 8.1 + clock * (.61 + seed * .34)
		var pose := person.pose
		if builds.has(person): pose = pose.scaled_local(builds[person])
		extra.play(pose, t, person.dye.g, person.dye.b, person.welcome)
		clocks[person] = clock
	if court: return
	for person in clocks.keys():
		if clock - clocks[person] > 4.:
			members[person].model.queue_free()
			members.erase(person)
			builds.erase(person)
			clocks.erase(person)
