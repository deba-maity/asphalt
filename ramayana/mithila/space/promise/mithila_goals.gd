extends RefCounted

# Optional runs have no checkpoint stream. Record the result separately
# and finish before the next scene or its download starts.
const CARDS:=[
	["stones","tataka","Break every stone","Intercept every throw aimed at either brother."],
	["tree","tataka","Out of cover","Let the tree stop a throw, then evade another."],
	["five","siddhashrama","Five arrows","Evade the spear. Clear the sky in five shots."],
	["spear","siddhashrama","Stand your ground","Break the spear and both stones in one defence."],
	["partners","tataka","Cover each other","Save Lakshmana twice. Call him to cover you twice."],
	["downpour","tataka","Through the storm","Survive eight volleys without either brother being hit."]]
var active:=""
var completed:=""
var success:=false
var result:=""
var report:=""

func available(d) -> bool:
	return d.visited("tataka") or d.visited("siddhashrama")

func start(d,index:int) -> void:
	var card:Array=CARDS[index]
	if not d.visited(card[1]):return
	active=card[0]
	completed=""
	success=false
	result=""
	report=""
	d.route_data={"area":card[1],"leg":1}
	if card[1]=="tataka":
		d.route_data.x=5.26 if active=="tree" else -2.13
		d.route_data.z=68.29
		d.route_data.side=-1 if active=="tree" else 1
		if active in ["partners","downpour"]:
			d.route_data.leg=2
			d.route_data.x=-1.81
			d.route_data.z=64.74
			d.route_data.showers={"stage":1 if active=="partners" else 2}
	d.played_seconds=.0
	d.directed_seconds=.0
	d.start_at(card[1],false,0)

func panel(ui) -> void:
	var d=ui.director
	active=""
	d.mode="chapters"
	ui.fresh()
	ui.title_background()
	var book:VBoxContainer=ui.stack(72,52,1092)
	book.add_child(ui.label("MITHILA     /     REVISIT",19,ui.GOLD,true))
	book.add_child(ui.label("Optional goals",44,ui.CREAM,true))
	book.add_child(ui.label("Start at the first exchange. Your story saves stay untouched.",21,ui.MUTE))
	var count:=0
	for n in CARDS.size():
		var card:Array=CARDS[n]
		if not d.visited(card[1]):continue
		var x:=72.+float(count%2)*577.
		var y:=188.+floorf(count*.5)*119.
		var group:VBoxContainer=ui.stack(x,y,539.)
		var b:Button=ui.button(card[2],start.bind(d,n))
		b.custom_minimum_size.y=88.
		group.add_child(b)
		group.add_child(ui.label(card[3],19,ui.CREAM))
		count+=1
	var back:Button=ui.button("Back",ui.revisit_mithila,true)
	ui.pin(back,ui.safe,0,0,0,0,Vector4(72,552,574,658))
	ui.initial_focus.grab_focus()

func tally(w) -> String:
	match active:
		"partners":return "Saved    %d / 2      Cover    %d / 2"%[mini(w.shower.rescued,2),mini(w.shower.companions,2)]
		"downpour":return "Volleys    %d / 8     Hits    %d"%[w.shower.wave,w.battle.counters.hits]
		"stones":
			var c:Dictionary=w.battle.counters
			return "Stones intercepted    %d / %d"%[c.intercepts,c.throws]
		"tree":
			var c:Dictionary=w.battle.counters
			return "Cover   %d / 1         Evade   %d / 1"%[mini(c.blocks,1),mini(c.dodges,1)]
		"five":
			return "Arrows used    %d / 5"%int(w.counters.shots)
		"spear":
			return "Spear   %d / 1         Stones   %d / 2"%[mini(w.counters.deflected,1),mini(w.counters.intercept,2)]
	return ""

func score(w) -> void:
	var c:Dictionary=w.battle.counters if w.area=="tataka" else w.counters
	if active in ["partners","downpour"]:
		var s=w.shower
		result="%d saved    ·    %d covering shots"%[s.rescued,s.companions]
		report="%d volleys    ·    %d hits    ·    %d stones broken"%[s.wave,c.hits,s.strikes]
		success=s.wave==8 and (s.rescued>=2 and s.companions>=2 if active=="partners" else c.hits==0)
	elif w.area=="tataka":
		var count:int=c.throws
		result="%d of %d throws intercepted"%[c.intercepts,count]
		report="%d blocked by the tree    ·    %d evaded    ·    %d hits"%[c.blocks,c.dodges,c.hits]
		if active=="stones":success=c.intercepts>=6 and c.intercepts==count
		else:success=c.blocks>0 and c.dodges>0
	else:
		result="%d arrows loosed    ·    %d breaches"%[c.shots,c.failed]
		report="Spear evaded" if c.passed>0 else "Spear broken"
		report+="    ·    Maricha driven away alive"
		var safe:bool=c.intercept==2 and c.cast_out==1 and c.burned==1 and c.scattered==1 and c.failed==0
		if active=="five":success=safe and c.passed==1 and c.shots<=5
		else:success=safe and c.deflected==1

func finish(d,abandoned:=false) -> void:
	if active=="" or d.campaign_save:return
	if not abandoned:score(d.walk)
	completed=active
	active=""
	d.close_walk()
	d.reset_input()
	d.audio.finish_line()
	d.audio.clear_effects()
	d.audio.request_music("")
	d.resources.need([],"next_film")
	var ui=d.hud
	if abandoned:
		panel(ui)
		return
	d.mode="chapters"
	ui.fresh()
	ui.title_background()
	var group:VBoxContainer=ui.stack(72,48,740.)
	group.add_theme_constant_override("separation",15)
	var index:=0
	for n in CARDS.size():
		if CARDS[n][0]==completed:index=n
	group.add_child(ui.label(CARDS[index][2].to_upper(),22,ui.GOLD,true))
	group.add_child(ui.label("Goal reached" if success else "Goal missed",46,ui.CREAM,true))
	var score_text:String=d.trials.record(d,d.trials.score_id(CARDS[index][1],completed),success)
	var detail:Label=ui.label(result+score_text,22,ui.CREAM)
	detail.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	group.add_child(detail)
	group.add_child(ui.label(report,22,ui.MUTE))
	group.add_child(ui.label(CARDS[index][3],21,ui.GOLD))
	var goals:Button=ui.button("All practice goals",d.trials.open.bind(d,d.trials.pending_only)) if d.trials.browsing else ui.button("Optional goals",panel.bind(ui))
	for b in [ui.button("Try again",start.bind(d,index),true),goals,ui.button("Back",ui.revisit_mithila)]:
		b.custom_minimum_size.y=90.
		group.add_child(b)
	d.trials.offer_next(d)
	ui.initial_focus.grab_focus()
	d.refresh_budget()
