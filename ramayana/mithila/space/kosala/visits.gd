extends RefCounted
const GOALS=preload("res://mithila/space/kosala/goals.gd")

# The title can open this index before the Chapter II art pack is mounted.
# Use local captions and unlock only the locations the player has reached.
const NAMES:=[
	"The coronation road","The two promises","Trijata’s herd","Leaving Ayodhya",
	"The Tamasa","Guha’s boat","The first night","Across the Yamuna",
	"A house of leaves","The sound in the reeds","Bharata’s return","The Ingudi tree",
	"Above the valley","The brothers","The wooden sandals","Nandigrama"
]

static func open(d) -> void:
	var reached:Dictionary=d.profile.ayodhya.get("solved",{}).get("visits",{})
	d.mode="chapters"
	var ui=d.hud
	ui.fresh()
	ui.title_background()
	ui.fill(ui.screen,Color("081717ec"))
	var book=ui.label("CHAPTER II    /    THE EMPTY THRONE",17,ui.GOLD)
	ui.pin(book,ui.safe,.0,.0,.0,.0,Vector4(74,37,874,66))
	var title=ui.label("Revisit the journey",39,ui.CREAM,true)
	ui.pin(title,ui.safe,.0,.0,.0,.0,Vector4(74,64,871,121))
	var note=ui.label("Play from any place you’ve reached. Your saved journey stays where you left it.",21,ui.MUTE)
	ui.pin(note,ui.safe,.0,.0,.0,.0,Vector4(74,136,1195,169))
	var goals=ui.button("Optional goals",GOALS.open.bind(d,false))
	ui.pin(goals,ui.safe,0.,0.,0.,0.,Vector4(755,47,1010,134))
	var back=ui.button("Back",d.show_menu)
	ui.pin(back,ui.safe,.0,.0,.0,.0,Vector4(1032,47,1197,134))
	var first:Button
	for n:int in d.KOSALA.AREAS.size():
		var place:String=d.KOSALA.AREAS[n]
		var known:=reached.has(place)
		var x:=74.+(n%4)*284.
		var y:=190.+floorf(n/4.)*109.
		var frame:=Vector4(x,y,x+270.,y+95.)
		if not known:
			ui.fill(ui.safe,Color("1c2c2b"),Vector4(.0,.0,.0,.0),frame)
			var number=ui.label("%02d"%(n+1),19,Color("788b81"))
			number.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
			ui.pin(number,ui.safe,.0,.0,.0,.0,frame)
			continue
		var current:bool=d.profile.ayodhya.area==place
		var card=ui.button("%02d\n%s"%[n+1,NAMES[n]],start.bind(d,place),current)
		ui.pin(card,ui.safe,.0,.0,.0,.0,frame)
		card.add_theme_font_size_override("font_size",20)
		if not first or current:first=card
	var foot=ui.label("%d of %d places visited"%[reached.size(),d.KOSALA.AREAS.size()],18,ui.GOLD)
	ui.pin(foot,ui.safe,.0,.0,.0,.0,Vector4(74,637,527,671))
	if first:first.grab_focus()
	else:back.grab_focus()
	d.refresh_budget()

static func start(d,place:String) -> void:
	var story:Dictionary=d.profile.ayodhya.get("solved",{})
	var visits:Dictionary=story.get("visits",{})
	if place not in d.KOSALA.AREAS or not visits.has(place):return
	var memory:Dictionary=visits[place]
	var past:Array=story.get("history",[]).slice(0,int(memory.count))
	d.route_data={"choices":memory.choices.duplicate(true),"solved":{"history":past}}
	d.played_seconds=.0
	d.directed_seconds=.0
	d.start_at(place,false,0)
