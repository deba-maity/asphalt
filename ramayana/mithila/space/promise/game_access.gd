extends RefCounted

# The release integration supplies account state separately from portable save
# files. Until then, every build is a free preview, even on a public hostname.
const OFFERS:={
	"run":{"title":"One playthrough","price":25,"description":"Finish the full campaign once. Resume from your saves."},
	"own":{"title":"Own the game","price":200,"description":"Keep all ten chapters and replay them whenever you like."}
}
const BOOKS=preload("res://mithila/space/borrowed/contents.gd")
const LAST_FREE:="drumsbelow"
const FIRST_PAID:="stonepath"
var preview:=true
var trial_finished:=false
var run_active:=false
var owned:=false
var selection:=""
var sample:=""
signal checkout_requested(product:String)
signal restore_requested
signal journey_completed(product:String)

static func local_host(host:String) -> bool:
	return host.to_lower() in ["localhost","localhost.","127.0.0.1","[::1]","::1",""]

func configure(enabled:bool,host:String) -> void:
	preview=not enabled or local_host(host)

func sync_account(trial_used:bool,has_run:bool,owns:bool) -> void:
	trial_finished=trial_used
	run_active=has_run
	owned=owns

func permits(area:String) -> bool:
	if preview or owned or run_active:return true
	if trial_finished:return false
	var index:int=BOOKS.AREAS.find(area)
	return index<0 or index<=BOOKS.AREAS.find(LAST_FREE)

func crossed(area:String,next:String,campaign:bool) -> void:
	if preview or owned or not campaign:return
	if not run_active and not trial_finished and area==LAST_FREE and next==FIRST_PAID:
		trial_finished=true
		journey_completed.emit("trial")
	elif run_active and area==BOOKS.AREAS.back() and next=="credits":
		run_active=false
		journey_completed.emit("run")

func choose(h,id:String) -> void:
	selection=id
	sample=""
	draw(h)

func confirm(h) -> void:
	if not OFFERS.has(selection):return
	var product:=selection
	selection=""
	if preview:
		sample=product
		draw(h)
	else:
		checkout_requested.emit(product)

func draw(h) -> void:
	h.fresh()
	h.fill(h.screen,Color("081515fb"))
	var left=h.stack(74,48,545)
	var right=h.stack(653,54,551)
	left.add_child(h.label("Campaign access",39,h.CREAM,true))
	left.add_child(h.label("FREE PREVIEW" if preview else ("OWNED" if owned else ("PLAYTHROUGH ACTIVE" if run_active else ("TRIAL COMPLETE" if trial_finished else "ONE FREE TRIAL"))),19,h.GOLD))
	left.add_child(h.label("All ten chapters are free in this build." if preview else "Your progress stays with your save.",20,h.CREAM))
	left.add_child(h.label("The release trial ends after Kumbhakarna\nawakens at the gate in Chapter IX.",19,h.MUTE))
	if preview:
		left.add_child(h.label("Test checkout only. No money is collected.",19,h.GOLD))
	var first:Button
	if selection!="":
		var offer:Dictionary=OFFERS[selection]
		right.add_child(h.label(offer.title,32,h.CREAM,true))
		right.add_child(h.label("INR %d"%offer.price,30,h.GOLD))
		right.add_child(h.label(offer.description,18,h.MUTE))
		first=h.director.access.entry(h,right,"Confirm test order" if preview else "Continue to checkout",confirm.bind(h),"confirm",true)
		h.director.access.entry(h,right,"Cancel",choose.bind(h,""),"cancel")
	else:
		if sample!="":
			right.add_child(h.label("Test complete    ·    INR 0 charged",22,h.GOLD))
			right.add_child(h.label("Simulated order for "+OFFERS[sample].title,18,h.CREAM))
		for id:String in OFFERS:
			var offer:Dictionary=OFFERS[id]
			var btn:Button=h.director.access.entry(h,right,"%s    ·    INR %d"%[offer.title,offer.price],choose.bind(h,id),id)
			btn.disabled=not preview and (owned or (id=="run" and run_active) or checkout_requested.get_connections().is_empty())
			if not first and not btn.disabled:first=btn
			right.add_child(h.label(offer.description,18,h.MUTE))
		if not preview:
			var restore:Button=h.director.access.entry(h,right,"Restore purchases",restore_requested.emit,"restore")
			restore.disabled=restore_requested.get_connections().is_empty()
	var back:Button=h.button("Back",h.director.access.back.bind(h),true)
	h.pin(back,h.safe,0,0,0,0,Vector4(74,586,428,675))
	if first:first.grab_focus()
	else:back.grab_focus()
