extends Node2D

const RIGHT = Color("ffad68")
const LEFT = Color("50e6ce")
const INK = Color("e6f1ff")
const DIM = Color("849bb9")
const MESSAGES = {"boot":"正在加载姿态模型", "camera":"正在连接摄像头",
	"live":"实时追踪", "empty":"请面向镜头，让肩膀和手腕入镜",
	"offline":"无法读取摄像头，请检查权限或占用", "error":"识别程序出错",
	"timeout":"暂无信号，请按 R 重试"}
var packs=preload("res://modules.gd").new()
var stage
var preview: ImageTexture
var box := Rect2(787,51,188,141)
var udp = PacketPeerUDP.new()
var pid := -1
var camera := 0
var state := "boot"
var points := {}
var last := 0
var mirror := true
var font := SystemFont.new()
var sample := false
var checking := false
var finishing := false
var fight
var flash := ""
var lounge
var voice
var menu
var clock := 0.
var root: String

func runtime_root():
	if OS.has_feature("editor"):
		return ProjectSettings.globalize_path("res://").get_base_dir().path_join("..").simplify_path()
	return OS.get_executable_path().get_base_dir().path_join("engine")

func _ready():
	root = runtime_root()
	if not OS.has_feature("editor"):
		for required in ["pythonw.exe","tracker.py","runtime/hero.vrm","runtime/pose.task"]:
			if not FileAccess.file_exists(root.path_join(required)):
				var message := "找不到游戏运行文件：\n"+root.path_join(required)+"\n\n请从完整的 LINK 文件夹启动，保留 LINK.exe 旁的 engine 文件夹。\n桌面请使用快捷方式，不要单独复制 EXE。"
				if DisplayServer.get_name()=="headless":
					printerr(message)
				else:
					OS.alert(message,"LINK Motion · 运行文件缺失")
				get_tree().quit(2)
				return
	stage = preload("res://stage.gd").new()
	fight = preload("res://combat.gd").new()
	lounge = preload("res://lounge.gd").new()
	voice = preload("res://commands.gd").new()
	menu = preload("res://overlay.gd").new()
	packs.setup(root)
	add_child(stage)
	add_child(fight)
	fight.setup(stage)
	add_child(lounge)
	lounge.enter(fight.mode)
	add_child(menu)
	voice.game = self
	add_child(voice)
	font.font_names = ["Microsoft YaHei UI", "Microsoft YaHei"]
	if "--test" in OS.get_cmdline_user_args():
		assert(fight.fx.chime.data.size()==24000 and fight.fx.chime.data.decode_s16(1200)!=0)
		menu.setup(self)
		fight.fx.volume = 0
		menu.toggle()
		assert(menu.options().slice(0,4)==["继续游戏","选择模块","模块管理","设置"])
		menu.selected = 1
		menu.activate()
		assert(menu.options().size()==5)
		if packs.active[2]:
			menu.selected = 1
			menu.activate()
			menu.toggle()
			menu.activate()
			assert(menu.options()[1]=="开始游戏")
			menu.selected = 1
			menu.activate()
			assert(fight.running and not menu.opened)
			menu.toggle()
			menu.activate()
			assert(menu.options()[2]=="退出到选曲")
			menu.selected = 2
			menu.activate()
			assert(not fight.running and fight.mode==2)
			menu.toggle()
		else: menu.toggle()
		menu.selected = 3
		menu.activate()
		assert(menu.opened and menu.settings)
		menu.toggle()
		menu.toggle()
		assert(not menu.opened and not menu.settings)
		test_mapping()
		return
	menu.setup(self)
	sample = "--sample" in OS.get_cmdline_user_args()
	checking = "--check-camera" in OS.get_cmdline_user_args()
	start()

func start():
	stop()
	stage.calibrate()
	clear_tracking()
	last = Time.get_ticks_msec()
	state = "boot"
	if udp.bind(0,"127.0.0.1") != OK:
		state = "error"
		return
	var args := [root.path_join("tracker.py"), str(udp.get_local_port()),str(OS.get_process_id()),str(camera)]
	if sample:
		args.append("--sample")
	pid = OS.create_process(root.path_join(".venv/Scripts/pythonw.exe" if OS.has_feature("editor") else "pythonw.exe"),args)
	if pid <= 0:
		state = "error"
	queue_redraw()

func stop():
	if pid > 0 and OS.is_process_running(pid):
		OS.kill(pid)
	pid = -1
	udp.close()

func _exit_tree():
	if voice: voice.stop()
	stop()

func primary():
	match fight.mode:
		1:
			var house = stage.home
			if house.sleep_in>=0: house.bed(0)
			if not house.route.size(): house.walk(-1)
		2,3: fight.restart()
		4: return
		5: lounge.board.reset(lounge.board.kind)
	queue_redraw()

func difficulty(n):
	if fight.mode!=2 or fight.running: return
	fight.level=n
	fight.set_mode(2)
	queue_redraw()

func select_song(delta):
	if not fight.rhythm or fight.running: return
	fight.song=posmod(fight.song+delta,fight.rhythm_input.songs.size())
	fight.set_mode(2)
	queue_redraw()

func music_swipe(controls,now):
	if not fight.rhythm or fight.running or menu.opened: return
	var step:Vector2i=fight.rhythm_input.swipe(controls,now)
	if step.y: select_song(step.y)
	if step.x: difficulty(posmod(fight.level+step.x,3))

func music_click(pos):
	if Rect2(876,648,112,40).has_point(pos):
		menu.toggle()
	elif fight.running:
		if Rect2(12,648,122,40).has_point(pos): menu.room(2)
	elif Rect2(26,598,398,78).has_point(pos):
		select_song(-1 if pos.x<225 else 1)
	elif Rect2(435,598,330,78).has_point(pos):
		difficulty(clampi(int((pos.x-435)/110.),0,2))
	elif Rect2(776,598,212,48).has_point(pos):
		primary()

func rotate_factory(dir):
	if fight.mode!=3: return
	stage.factory.turn(dir)
	fight.cancel()

func _input(event):
	if menu.opened:
		menu.handle(event)
		get_viewport().set_input_as_handled()
	elif fight.rhythm and event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		music_click(get_local_mouse_position())
	elif event is InputEventMouseButton and not event.pressed and event.button_index==MOUSE_BUTTON_LEFT and fight.mode==5 and lounge.mouse_drag:
		lounge.mouse_drag=false
		lounge.board.drop(get_local_mouse_position())
	elif event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT and Rect2(864,641,120,55).has_point(get_local_mouse_position()):
		menu.toggle()

	elif event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		var pos := get_local_mouse_position()
		if pos.y>=641:
			if pos.x<338: menu.room(clampi(int(pos.x/67)+1,1,5))
			elif pos.x<505: primary()
		elif lounge.visible: lounge.click(pos)

func _unhandled_key_input(event):
	if not event.is_pressed() or event.is_echo():
		return
	match event.keycode:
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_TAB:
			menu.room(fight.mode%5+1 if event.keycode==KEY_TAB else event.keycode-KEY_1+1)
		KEY_F:
			if fight.mode in [3,5]: lounge.action(3)
			elif fight.rhythm: fight.change_view()
			elif fight.mode==1: stage.home.change_view()
		KEY_P:
			if fight.mode==1 and stage.home.first: lounge.action(0)
		KEY_UP: select_song(-1)
		KEY_DOWN:
			if fight.rhythm: select_song(1)
			if fight.mode==1: lounge.phone.send("next")
		KEY_V:
			voice.toggle()
			queue_redraw()
		KEY_LEFT,KEY_RIGHT:
			var delta := 1 if event.keycode==KEY_RIGHT else -1
			if fight.mode==3: rotate_factory(delta)
			if fight.mode==2: difficulty(posmod(fight.level+delta,3))
		KEY_T:
			stage.calibrate()
			fight.cancel()
		KEY_ESCAPE: menu.toggle()
		KEY_M:
			mirror = not mirror
			clear_tracking()
			queue_redraw()
		KEY_B:
			stage.compact = not stage.compact
			menu.save()
			fight.cancel()
			queue_redraw()
		KEY_SPACE:
			primary()
			queue_redraw()
		KEY_C:
			camera = (camera+1)%4
			menu.save()
			start()
		KEY_R: start()

func advance_game(dt):
	clock += dt
	if stage.rooms: stage.rooms.animate(fight.elapsed if fight.running else clock, fight.rhythm_input.songs[fight.song].bpm)
	fight.fx.advance(dt)
	if fight.mode==1:
		stage.home.advance(dt)
		queue_redraw()
		lounge.queue_redraw()
		if stage.home.sleep_in<0 and lounge.phone.pid>0: lounge.phone.close()
	if fight.rhythm:
		fight.tick(dt)
		queue_redraw()
	if fight.mode==3:
		stage.factory.advance(dt)
		lounge.queue_redraw()
		queue_redraw()
	fight.music.volume_db = linear_to_db(fight.fx.volume*.64)
	if fight.mode==5:
		lounge.board.advance(dt,get_local_mouse_position() if lounge.mouse_drag or lounge.pointer.x<0 else lounge.pointer)
		lounge.queue_redraw()
	if Time.get_ticks_msec()-last>330: lounge.clear_hand()

func _process(_delta):
	if not menu.opened:
		advance_game(_delta)
	if finishing or not udp.is_bound():
		return
	var data
	var packet := PackedByteArray()
	while udp.get_available_packet_count() > 0:
		packet = udp.get_packet()
	var split := packet.find(10)
	if split > 0:
		data = JSON.parse_string(packet.slice(0,split).get_string_from_utf8())
	if data is Dictionary and data.get("state","") in MESSAGES:
		state = data.state
		if split+1 < packet.size():
			var img := Image.new()
			if img.load_jpg_from_buffer(packet.slice(split+1)) != OK:
				return
			if mirror:
				img.flip_x()
			if not preview or preview.get_size()!=Vector2(img.get_size()):
				preview = ImageTexture.create_from_image(img)
				box.size = Vector2(img.get_size()) * minf(188.0/img.get_width(),150.0/img.get_height())
				box.position.x = 975-box.size.x
			else:
				preview.update(img)
		else:
			preview = null
		last = Time.get_ticks_msec()
		if state == "live" and data.get("pts",[]).size() == 33:
			update_pose(data.pts, data.ratio)

			var controls = points.duplicate()
			if points.is_empty():
				menu.lost()
				fight.cancel()
				stage.reset()
			else:
				if not mirror:
					for key in controls:
						controls[key] = Vector2(2*box.get_center().x-controls[key].x,controls[key].y)
				var was_open: bool = menu.opened
				menu.hands(controls,last)
				if not was_open and not menu.opened:
					if fight.rhythm and not menu.together and last>=menu.ready_at: music_swipe(controls,last)
					if fight.mode in [2,3]: stage.follow(data.world,controls,true)

					if (not menu.together or lounge.phone.pid>0) and last>=menu.ready_at: lounge.hands(controls,last)
					if menu.together:
						fight.cancel()
					else:
						fight.follow(last)
			if sample and not points.is_empty():
				if "--bed" in OS.get_cmdline_user_args():
					stage.home.bed(0)
					for n in 100: stage.home.advance(.05)
				if "--follow" in OS.get_cmdline_user_args():
					stage.home.change_view()
					stage.home.advance(.01)
				if "--preview" in OS.get_cmdline_user_args():
					finishing=true
					lounge.phone.start()
					await get_tree().create_timer(3.).timeout
					lounge.phone.send("next")
					await get_tree().create_timer(4.).timeout
					print("Phone frames ",lounge.phone.count," pixel ",lounge.phone.texture.get_image().get_pixel(50,300) if lounge.phone.texture else "none")
				if "--factory" in OS.get_cmdline_user_args():
					menu.room(3)
					stage.factory.advance(.01)
					stage.follow(data.world,controls,true)
					fight.follow(last)
				if "--blocks" in OS.get_cmdline_user_args():
					menu.room(2)
					stage.follow(data.world,controls,true)
					fight.restart()
					fight.tick(1.45)
					fight.follow(last)
				if "--board" in OS.get_cmdline_user_args():
					menu.room(5)
					if "--first" in OS.get_cmdline_user_args():
						lounge.action(1)
						lounge.board.rebuild()
						lounge.action(3)
				if "--modules" in OS.get_cmdline_user_args():
					menu.room(4)
					if "--cycle-packs" in OS.get_cmdline_user_args():
						for id in packs.NAMES:
							if not packs.active[id]: continue
							lounge.toggle_pack(id)
							var removed=not packs.active[id]
							if removed: lounge.toggle_pack(id)
							print("Cycle ",id," ",removed and packs.active[id])
				if "--menu" in OS.get_cmdline_user_args():
					menu.toggle()
					if "--options" in OS.get_cmdline_user_args():
						menu.selected = 3
						menu.activate()
				if stage.rooms: stage.rooms.animate(1.4)
				finishing = true
				print("Sample OK: ",points.size())
				if DisplayServer.get_name() != "headless":
					queue_redraw()
					await RenderingServer.frame_post_draw
					get_viewport().get_texture().get_image().save_png(root.path_join("runtime/board.png" if fight.mode==5 else "runtime/modules.png" if fight.mode==4 else "runtime/factory.png" if fight.mode==3 else "runtime/options.png" if menu.settings else ("runtime/menu.png" if menu.opened else ("runtime/blocks.png" if fight.rhythm else "runtime/home.png"))))
				get_tree().quit()
		else:
			points.clear()
			menu.lost()
			fight.cancel()
			stage.reset()
		if checking and state != "camera":
			print("Camera check: ",state)
			get_tree().quit()
		queue_redraw()
	elif state in ["boot","camera","live","empty"] and Time.get_ticks_msec()-last > (20000 if state in ["boot","camera"] else 1200):
		clear_tracking()
		state = "timeout"
		queue_redraw()

func clear_tracking():
	menu.lost()
	fight.cancel()
	points.clear()
	preview = null
	stage.reset()

func update_pose(pts, _ratio):
	var visible_points := {}
	for i in [0,7,8,11,12,13,14,15,16,19,20,21,22,23,24,25,26,27,28,31,32]:
		var p = pts[i]
		if p[2] < 0.45 or p[0]<0 or p[0]>1 or p[1]<0 or p[1]>1:
			continue
		visible_points[i] = box.position + Vector2(1-p[0] if mirror else p[0],p[1])*box.size
	points = visible_points
	if points.has_all([11,12]):
		points[40] = points[11].lerp(points[12],0.5)
	if points.has_all([23,24]):
		points[41] = points[23].lerp(points[24],0.5)
	if points.has_all([7,8]):
		points[0] = points[7].lerp(points[8],0.5)

func raised(wrist):
	var margin := 5.0
	if points.has_all([11,12]):
		margin = maxf(margin, points[11].distance_to(points[12])*0.22)
	return points.has_all([wrist,wrist-4]) and points[wrist].y < points[wrist-4].y-margin

func label(x,y,s,c=INK,size_px=17):
	draw_string(font,Vector2(x,y),s,HORIZONTAL_ALIGNMENT_LEFT,-1,size_px,c)

func chain(ids,c):
	for j in range(1,ids.size()):
		var a = ids[j-1]
		var b = ids[j]
		if points.has_all([a,b]):
			draw_line(points[a],points[b],Color("111b28"),5,true)
			draw_line(points[a],points[b],c,2.6,true)
			for k in [a,b]:
				draw_circle(points[k],3.4,Color("102030"),true,-1,true)
				draw_circle(points[k],2.2,c,true,-1,true)

func panel(x,y,w,h):
	var style := StyleBoxFlat.new()
	style.bg_color = Color("0c1324e9")
	style.set_corner_radius_all(12)
	draw_style_box(style,Rect2(x,y,w,h))

func _draw():
	if fight.rhythm:
		draw_blocks()
		return
	panel(16,641,968,45)
	for j in 5: label(28+67*j,670,str(j+1)+" "+["家","音游","工厂","模块","棋房"][j],LEFT if j+1==fight.mode else DIM,14)
	label(375,670,"空格 "+["回厅","开局","刷新","管理","新局"][fight.mode-1],INK,14)
	label(510,670,"合手下滑 / 双手举高",LEFT,14)
	label(710,670,"V 语音 "+voice.status,RIGHT,14)
	label(883,670,"ESC  菜单",INK,14)
	if fight.mode>=4: return
	if fight.mode==1:
		panel(16,20,167,103)
		label(32,57,"我的家",INK,23)
		label(32,91,"P 手机 · ↓ 翻页" if stage.home.first else "WASD 移动 · F 视角",DIM,15)
		return
	var smash: bool = fight.mode==3
	var accent := Color("ffd287")
	panel(16,16,219,105)
	draw_circle(Vector2(36,39),5,accent)
	label(49,44,"L I N K   /   "+("BAY 03" if smash else "LODGE"),accent,15)
	label(31,78,"废弃工厂" if smash else "松木剑馆",INK,23)
	label(31,105,("左棍  " if smash else "左剑  ")+("在线" if fight.blades[0].visible else "—"),LEFT,13)
	label(134,105,("右棍  " if smash else "右剑  ")+("在线" if fight.blades[1].visible else "—"),RIGHT,13)
	if menu.show_camera:
		panel(box.position.x-7,16,box.size.x+14,box.size.y+42)
		label(box.position.x+3,40,"样图" if sample else "CAM  0%d" % camera,INK,13)
		label(909,40,"小空间" if stage.compact else "全身",DIM,13)
		if preview:
			draw_texture_rect(preview,box,false)
		else:
			draw_rect(box,Color("0d1623"))
		chain([11,40,12],INK)
		chain([0,40,41],INK)
		chain([23,41,24],INK)
		chain([11,13,15],LEFT)
		chain([12,14,16],RIGHT)
		chain([23,25,27,31],LEFT)
		chain([24,26,28,32],RIGHT)
	if state!="live" or points.is_empty():
		panel(303,564,394,43)
		draw_string(font,Vector2(303,592),MESSAGES[state] if state!="live" else "等待追踪",HORIZONTAL_ALIGNMENT_CENTER,394,17,accent)
	if smash:
		panel(16,132,219,95)
		label(31,165,["北  01","东  02","南  03","西  04"][stage.factory.heading]+"    ·    连续破坏",INK,16)
		label(31,222,"%.1f m    × %d" % [stage.factory.distance,stage.factory.broken],INK,14)
		label(31,193,"W 前进 · 左转 / 右转",RIGHT,15)

func draw_blocks():
	var track=fight.rhythm_input.songs[fight.song]
	var seconds:=ceili(fight.duration-fight.elapsed)
	var timer:="%d:%02d" % [seconds/60,seconds%60]
	var levels:=["Easy","Middle","Hard"]
	if menu.show_camera and preview:
		draw_texture_rect(preview,Rect2(856,14,128,128.*box.size.y/box.size.x),false)
	if state!="live" or points.is_empty():
		panel(285,9,430,36)
		draw_string(font,Vector2(289,33),MESSAGES[state] if state!="live" else "等待追踪",HORIZONTAL_ALIGNMENT_CENTER,422,14,INK)
	if fight.running:
		panel(12,12,232,68)
		label(26,39,track.title,INK,16)
		label(26,65,levels[fight.level]+"    "+timer,LEFT,14)
		draw_rect(Rect2(0,0,1000.*fight.elapsed/fight.duration,3),LEFT)
		panel(12,648,122,40)
		label(24,674,"2   返回选曲",INK,15)
		panel(332,648,336,40)
		label(352,674,"击中  %d / %d     漏击  %d     连击  %d" % [fight.score,fight.total,fight.misses,fight.combo],INK,15)
	else:
		panel(26,598,398,78)
		label(42,646,"↑",LEFT,22)
		label(385,646,"↓",LEFT,22)
		label(82,627,track.title,INK,19)
		label(82,655,"%02d / %02d     %d BPM     %s" % [fight.song+1,fight.rhythm_input.songs.size(),track.bpm,timer],LEFT,14)
		panel(435,598,330,78)
		for j in 3:
			draw_string(font,Vector2(435+j*110,644),levels[j],HORIZONTAL_ALIGNMENT_CENTER,110,18,LEFT if j==fight.level else DIM)
			if j==fight.level: draw_rect(Rect2(455+j*110,656,70,3),LEFT)
		panel(776,598,212,48)
		label(818,629,"空格   开始游戏",LEFT,17)
		panel(26,551,739,38)
		label(43,576,"单手上下挥选曲      左右滑选难度      低轨下砍  ·  两侧横挥      T  回中",INK,15)
		if fight.wave>=0:
			panel(325,55,350,44)
			label(347,84,"击中 %d     漏击 %d     最高连击 %d" % [fight.score,fight.misses,fight.peak],RIGHT,17)
	panel(876,648,112,40)
	label(892,674,"Esc  菜单",INK,15)
	if not fight.running: return
	for lane in 4:
		var target:=Vector3(fight.markers[lane].position.x,1.48 if lane in [0,3] else .74,fight.LINE)
		var center:Vector2=stage.cam.unproject_position(target)
		var radius:float=absf(stage.cam.unproject_position(target+Vector3.RIGHT*.33).x-center.x)
		var flash:float=fight.flashes[lane]
		var tint:Color=LEFT if lane<2 else RIGHT
		var bright:=absf(flash)
		if not fight.running: continue
		for note in fight.notes:
			if note.lane!=lane: continue
			var lag:float=fight.elapsed-note.at
			if -fight.WINDOW<=lag and lag<=fight.LATE: bright=maxf(.5,bright)
		for x in [-1,1]:
			for y in [-1,1]:
				var corner:Vector2=center+Vector2(x,y)*radius
				var color:=Color(tint,.44+bright*.56)
				draw_line(corner,corner-Vector2(x*radius*.38,0),color,2+bright*3,true)
				draw_line(corner,corner-Vector2(0,y*radius*.38),color,2+bright*3,true)

func test_mapping():
	var pts := []
	for i in 33:
		pts.append([0.5,0.5,1])
	pts[16] = [0.2,0.1,1]
	update_pose(pts,1.5)
	assert(raised(16) and not raised(15) and points[16].x>box.get_center().x)
	pts[16][2] = 0
	update_pose(pts,1.5)
	assert(not raised(16))
	mirror = false
	pts[16][2] = 1
	update_pose(pts,1.5)
	assert(raised(16) and points[16].x<box.get_center().x)
	menu.room(2)
	preload("res://mods/music/tests.gd").run(fight)
	stage.calibrate()
	stage.move_from({11:Vector2(70,0),12:Vector2(130,0)})
	for i in 30:
		stage.move_from({11:Vector2(240,0),12:Vector2(340,0)})
	assert(absf(stage.offset.x-.76)<.03)
	for i in 30:
		stage.move_from({11:Vector2(340,0),12:Vector2(440,0)})
	assert(stage.offset.x>.95 and stage.offset.x<=1. and stage.offset.z<-.45 and stage.offset.z>=-.5)
	stage.calibrate()
	assert(stage.offset==Vector3.ZERO)
	fight.set_mode(2)
	for n in 37:
		var direction := Vector3.FORWARD.rotated(Vector3.RIGHT,n*TAU/36.)
		var body := {13:Vector3(-.3,1,0),14:Vector3(.3,1,0)}
		for i in 2:
			var reach := direction if i==1 else -direction
			body[i+15] = body[i+13]+Vector3(reach.x,reach.y,-reach.z)*.3
		stage.render_pose(body,false)
		fight.rhythm_input.samples.clear() # Isolate raw forearm mapping from temporal filtering.
		fight.follow(3000+n*40)
		assert(fight.blades[0].position.x<0 and fight.blades[1].position.x>0)
		assert(fight.blades[1].basis.y.dot(direction)>.999)
		assert(fight.blades[0].basis.y.dot(-direction)>.999)
	menu.room(3)
	for k in 4:
		var item = stage.factory.items[k*12+1]
		var p: Vector3 = item.node.get_parent().to_global(item.bounds.get_center())
		assert(stage.factory.strike(p+Vector3.BACK*.04,p,Vector3.FORWARD,fight.fx))
		stage.factory.advance(.26)
		assert(item.node.visible)
		menu.command("右转")
		stage.factory.advance(.4)
	assert(stage.factory.heading==0)
	var hands := {11:Vector2(20,30),12:Vector2(60,30),40:Vector2(40,30),15:Vector2(35,25),16:Vector2(45,25)}
	menu.hands(hands,20000)
	hands[15].y+=32
	hands[16].y+=32
	menu.hands(hands,20200)
	assert(menu.opened)
	menu.rects = [Rect2(214,240,278,68)]
	hands[16] = Vector2(25,26)
	for frame in 12:
		menu.hands(hands,20500+frame*100)
	assert(not menu.opened and fight.mode==3)
	menu.command("退出游戏")
	assert(menu.confirm)
	menu.command("取消退出")
	assert(not menu.confirm)
	menu.command("回家")
	assert(fight.mode==1 and not menu.opened)
	assert(not lounge.phone.swipe(.6,1000) and lounge.phone.swipe(-.2,1200))
	assert(not lounge.phone.swipe(-.4,1400))
	assert(absf(fight.music.stream.get_length()-fight.duration)<.1)
	menu.room(5)
	var board = lounge.board
	for k in 3:
		board.reset(k)
		if k==0:
			board.play(Vector2i(4,6))
			board.play(Vector2i(4,4))
		elif k==1:
			board.play(Vector2i(1,9))
			board.play(Vector2i(2,7))
		else: board.play(Vector2i(0,0))
		assert(board.side==-1)
		board.bot()
		assert(board.side==1)
		board.undo()
		board.undo()
		assert(board.side==1)
	for view in [true,false]:
		board.reset(0)
		board.first=view
		board.camera()
		board.rebuild()
		board.grab(stage.cam.unproject_position(board.coord(Vector2i(4,6))))
		assert(board.carry!=null)
		board.drop(stage.cam.unproject_position(board.coord(Vector2i(4,4))))
		assert(board.side==-1)
	menu.room(4)
	if OS.has_feature("editor"):
		for id in packs.NAMES:
			lounge.toggle_pack(id)
			menu.room(id)
			assert(fight.mode==4)
			lounge.toggle_pack(id)
			menu.room(id)
			assert(fight.mode==id)
			menu.room(4)
	menu.room(1)
	for i in 2:
		stage.home.bed(i)
		for n in 100: stage.home.advance(.05)
		assert(stage.home.opened[i] and stage.home.route.is_empty())
		stage.home.bed(i)
		stage.home.advance(.1)
	print("AI, drag/drop, module switching, board moves, undo and both beds OK")
	print("Factory, refill, hand gesture and command OK")
	print("Both forearms: full circle OK")
	print("Four lanes and three charts OK")
	get_tree().quit()
