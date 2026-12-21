extends "../cast/movement.gd"
# Use the same six capture rates as the movement tests. Exercise Sita
# through complete lines, silent reactions and early changes of speaker.
const Story=preload("res://scripts/story.gd")

func performance(actor:Actor,scene:String,rate:int) -> void:
	var voices:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://voices/performances.json"))
	var dt:=1./float(rate)
	var time:=.0
	for moment:String in (["janaka","thunder"] if scene=="janaka" else ["wedding"]):
		var script:Array=Story.SCENES[moment][4]
		for interrupted in [false,true]:
			for line in script.size():
				if moment=="wedding" and line==5:continue # Recorded by circle().
				var key:=Story.voice_key(moment,line)
				var data:Dictionary=voices.get(key,{})
				var spoken:Dictionary=data if script[line][0]=="Sita" else {}
				var duration:=maxf(script[line][2],float(data.get("seconds",.0))+.38)
				var clip:String=actor.rest_clip
				var mood:="warm"
				if moment=="wedding":
					mood="vow" if line in [2,3,4,8] else "tender"
					if line==2:clip="promise/Promise"
					if line==4:clip="promise/VowSita"
					if line in [8,9]:clip="chapter/GiveHand"
				elif moment=="thunder" and line==0:
					clip="chapter/WitnessSita"
					mood="wonder"
				elif moment=="janaka" and line==1:clip="chapter/SitaInCourt"
				for i in ceili(duration*rate*(.47 if interrupted else 1.)):
					var t:=float(i)*dt
					var at:=time if clip==actor.rest_clip else t
					if moment=="thunder" and line==0:at+=4.96
					if moment=="wedding" and line==9:at+=5.45
					if clip in ["promise/Promise","promise/VowSita"]:
						at*=actor.player.get_animation(clip).length/duration
					var focus:=Vector3(.64*sin(t*2.7),1.53+.21*cos(t*3.1),1.19)
					var player=actor.phrases
					player.cue(moment,line,t)
					actor.acting(clip,dt,at,time,spoken,t,mood,focus,clip==actor.rest_clip)
					record(actor,scene,dt,time)
					# A second restore must not change the clean pose.
					var in_offer:bool=moment=="wedding" and line==4 and t>.23 and t<2.72
					if in_offer and player.relaxed.size()!=17:issues+=1
					if not in_offer and not player.relaxed.is_empty():issues+=1
					player.restore()
					var fingers:Array[Quaternion]=[]
					if in_offer:
						for joint in player.hand_keys:fingers.append(actor.rig.get_bone_pose_rotation(joint))
					var a:=actor.rig.get_bone_pose_rotation(player.spine)
					var b:=actor.rig.get_bone_pose_rotation(player.neck)
					player.restore()
					if player.beat>=0 or player.held or player.inclined or not player.relaxed.is_empty():issues+=1
					for k in fingers.size():
						if actor.rig.get_bone_pose_rotation(player.hand_keys[k])!=fingers[k]:issues+=1
					if a!=actor.rig.get_bone_pose_rotation(player.spine):issues+=1
					if b!=actor.rig.get_bone_pose_rotation(player.neck):issues+=1
					time+=dt

# "delivery" covers the three conversations between Sita and her father.
func delivery(actor:Actor,scene:String,rate:int,interrupt:bool) -> void:
	var voices:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://voices/performances.json"))
	var lines:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://voices/procession.json"))
	var dt:=1./float(rate)
	var time:=.0
	for moment:String in ["blue","assembly","return"]:
		var script:Array=lines[moment]
		for line in script.size():
			var data:Dictionary=voices[script[line][2]]
			var spoken:Dictionary=data if script[line][0]=="Sita" else {}
			var duration:=float(data.seconds)+.42
			var mood:="tender" if moment=="return" else "warm"
			for i in ceili(duration*rate*(.57 if interrupt else 1.)):
				var t:=float(i)*dt
				var focus:=Vector3(.19*sin(t*2.9),1.67+.03*cos(t*3.1),1.58)
				var player=actor.phrases
				player.cue(moment,line,t)
				actor.acting(actor.rest_clip,dt,time,time,spoken,t,mood,focus,true)
				record(actor,scene,dt,time)
				capture.samples[-1][1]="conversation/"+str(script[line][2])
				if player.beat>=0:issues+=1
				time+=dt
		actor.acting(actor.rest_clip,dt,time,time,{},.0,"warm",Vector3.INF,true)
		if actor.phrases.emotion.length()>1. or actor.phrases.inclined:issues+=1
