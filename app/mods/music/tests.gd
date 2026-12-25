extends RefCounted

static func run(game):
	game.fx.enabled=false
	var main=game.get_parent()
	var hand:={11:Vector2(80,50),12:Vector2(120,50),40:Vector2(100,50),16:Vector2(128,70)}
	var now_ms:=2000
	for delta in [Vector2.DOWN,Vector2.RIGHT,Vector2.UP,Vector2.LEFT]:
		hand[16]=Vector2(128,70)
		main.music_swipe(hand,now_ms)
		hand[16]+=delta*29.
		main.music_swipe(hand,now_ms+140)
		now_ms+=900
		if delta==Vector2.DOWN: assert(game.song==1)
		if delta==Vector2.RIGHT: assert(game.level==1)
	assert(game.song==0 and game.level==0)
	main.music_click(Vector2(398,630))
	main.music_click(Vector2(710,630))
	assert(game.song==1 and game.level==2)
	for j in 25:
		game.stage.move_from({11:Vector2(70,0),12:Vector2(130,0)},true)
	for j in 25:
		game.stage.move_from({11:Vector2(180,0),12:Vector2(260,0)},true)
	assert(game.stage.offset.x>.28 and game.stage.offset.x<=.32 and absf(game.stage.offset.z)<=.10)
	print("Selection swipes, click targets and bounded sidesteps OK")
	for song in game.rhythm_input.songs.size():
		var counts:=[]
		for level in 3:
			game.song=song
			game.level=level
			game.restart()
			game.music.stop()
			assert(absf(game.music.stream.get_length()-game.duration)<.05)
			assert(game.duration>=60 and game.duration<=120)
			assert(level==0 or game.total>counts.back())
			counts.append(game.total)
			while game.running:
				game.tick(.04)
				for note in game.notes.duplicate():
					if game.elapsed<note.at: continue
					var pos:Vector3=note.node.position
					var i:int=note.lane/2
					var cut:=Vector3.DOWN if note.lane in [1,2] else Vector3.RIGHT
					var now:=int(game.elapsed*1000.)
					game.step(i,pos+Vector3.BACK-cut*.45,pos-cut*.45,now-40)
					game.step(i,pos+Vector3.BACK,pos,now)
			assert(game.score==game.total and game.misses==0)
		print(game.rhythm_input.songs[song].title," ",counts," OK")
	game.restart()
	game.music.stop()
	game.fx.enabled=true
	game.chart=[[1.,0],[1.15,1],[1.9,1]]
	game.tick(.96)
	assert(game.notes.size()==3)
	var p:Vector3=game.notes[1].node.position
	p.z=game.LINE
	var high:Vector3=game.notes[0].node.position
	high.z=game.LINE
	# A lift through an early low cube cannot spend the same hand's swing.
	for y in [.48,.75,1.04,1.48]:
		var tip:=Vector3(p.x,y,p.z)
		game.step(0,tip+Vector3.BACK,tip,1000+int(y*100))
	assert(game.score==0 and game.history[0].armed)
	game.step(0,high+Vector3.BACK,high,1190)
	assert(game.score==1 and game.notes[0].lane==1)
	game.draw_ribbons(1190)
	assert(game.trails[0].visible and game.fx.particles.size()>=30)
	game.draw_ribbons(1390)
	assert(not game.trails[0].visible)
	game.fx.advance(.5)
	assert(game.fx.particles.is_empty())
	game.tick(.17)
	var raised:=p+Vector3.UP*.48
	game.step(0,raised+Vector3.BACK,raised,1330)
	game.step(0,raised+Vector3.BACK*.75,raised-Vector3.BACK*.25,1440)
	game.tick(.24)
	game.step(0,p+Vector3.BACK,p,1510)
	assert(game.score==2 and game.combo==2)
	game.change_view()
	assert(game.first and game.running and not game.stage.avatar.visible)
	game.change_view()
	assert(not game.first and game.stage.avatar.visible)
	game.tick(.53)
	# Neither a poke nor parking the blade counts as a cut.
	game.step(0,p+Vector3.BACK,p+Vector3.BACK*.82,2000)
	game.step(0,p+Vector3.BACK,p,2050)
	game.step(0,p+Vector3.BACK,p,2100)
	game.tick(.36)
	assert(game.misses==1 and game.combo==0 and game.score==2)
	game.fx.advance(.5)
	for lane in [0,3]:
		game.spawn_note([game.elapsed,lane])
		game.tick(.29)
		var cube=game.notes[0]
		assert(cube.node.position.z>game.LINE)
		var low_tip:=Vector3(game.markers[lane].position.x,1.02,game.LINE+.70)
		var hit:bool=game.contact(low_tip+Vector3.BACK,low_tip,game.elapsed,Vector3.RIGHT)
		assert(hit and game.notes.is_empty())
	game.fx.advance(.5)
	game.cancel()
	var filter=game.rhythm_input
	filter.filtered(0,Vector3.ZERO,Vector3.FORWARD,1000)
	var small=filter.filtered(0,Vector3(.02,0,.02),Vector3.FORWARD,1033)
	assert(small[0].length()<.01)
	var fast=filter.filtered(0,Vector3(.3,0,0),Vector3.RIGHT,1066)
	assert(fast[0].x>.24)
	game.fx.enabled=true
	game.set_mode(2)
	print(game.rhythm_input.songs.size()*3," charts, overlapping notes, lift, side cut, down cut, poke, debris, trails, camera and filtering OK")
