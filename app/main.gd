extends Node2D

const RIGHT = Color("ffad68")
const LEFT = Color("50e6ce")
const INK = Color("e6f1ff")
const DIM = Color("849bb9")
const MESSAGES = {"boot":"正在加载姿态模型", "camera":"正在连接摄像头",
	"live":"实时追踪", "empty":"请面向镜头，让肩膀和手腕入镜",
	"offline":"无法读取摄像头，请检查权限或占用", "error":"识别程序出错",
	"timeout":"暂无信号，请按 R 重试"}
var stage = preload("res://stage.gd").new()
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
var fight = preload("res://combat.gd").new()
var flash := ""
var voice = preload("res://commands.gd").new()
var menu = preload("res://overlay.gd").new()
var clock := 0.
var root: String

func runtime_root():
	if OS.has_feature("editor"):
		return ProjectSettings.globalize_path("res://").get_base_dir().path_join("..").simplify_path()
	return OS.get_executable_path().get_base_dir().path_join("engine")

func _ready():
	root = runtime_root()
	add_child(stage)
	add_child(fight)
	fight.setup(stage)
	add_child(menu)
	voice.game = self
	add_child(voice)
	font.font_names = ["Microsoft YaHei UI", "Microsoft YaHei"]
	if "--test" in OS.get_cmdline_user_args():
		assert(fight.fx.chime.data.size()==24000 and fight.fx.chime.data.decode_s16(1200)!=0)
		menu.setup(self)
		fight.fx.volume = 0
		menu.toggle()
		menu.selected = 6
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
	voice.stop()
	stop()

func _input(event):
	if menu.opened:
		menu.handle(event)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT and Rect2(864,641,120,55).has_point(get_local_mouse_position()):
		menu.toggle()

func _unhandled_key_input(event):
	if not event.is_pressed() or event.is_echo():
		return
	match event.keycode:
		KEY_1, KEY_2, KEY_3, KEY_TAB:
			menu.room(fight.mode%3+1 if event.keycode==KEY_TAB else event.keycode-KEY_1+1)
		KEY_V:
			voice.toggle()
			queue_redraw()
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
			fight.restart()
			queue_redraw()
		KEY_C:
			camera = (camera+1)%4
			menu.save()
			start()
		KEY_R: start()

func advance_game(dt):
	clock += dt
	stage.rooms.animate(clock)
	fight.fx.advance(dt)
	stage.recoil(Time.get_ticks_msec()-fight.last_hit)
	if fight.rhythm:
		fight.tick(dt)
		queue_redraw()
	if fight.mode==3:
		stage.factory.advance(dt)
		queue_redraw()
	var recent: String = fight.hit if Time.get_ticks_msec()-fight.last_hit<230 else ""
	if recent!=flash:
		flash = recent
		stage.tint_target(fight.hp,flash)
		queue_redraw()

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
			if points.is_empty():
				menu.lost()
				fight.cancel()
				stage.reset()
			else:
				var controls = points.duplicate()
				if not mirror:
					for key in controls:
						controls[key] = Vector2(2*box.get_center().x-controls[key].x,controls[key].y)
				var was_open: bool = menu.opened
				menu.hands(controls,last)
				if not was_open and not menu.opened:
					stage.follow(data.world,controls,true)
					if menu.together:
						fight.cancel()
					else:
						fight.follow(last)
			if sample and not points.is_empty():
				if "--factory" in OS.get_cmdline_user_args():
					fight.set_mode(false,true)
					fight.follow(last)
				if "--blocks" in OS.get_cmdline_user_args():
					fight.set_mode(true)
					fight.restart()
					fight.tick(1.27)
					fight.follow(last)
				if "--menu" in OS.get_cmdline_user_args():
					menu.toggle()
					if "--options" in OS.get_cmdline_user_args():
						menu.selected = 6
						menu.activate()
				stage.rooms.animate(1.4)
				finishing = true
				print("Sample OK: ",points.size())
				if DisplayServer.get_name() != "headless":
					queue_redraw()
					await RenderingServer.frame_post_draw
					get_viewport().get_texture().get_image().save_png(root.path_join("runtime/factory.png" if fight.mode==3 else "runtime/options.png" if menu.settings else ("runtime/menu.png" if menu.opened else ("runtime/blocks.png" if fight.rhythm else "runtime/training.png"))))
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
	for i in [0,7,8,11,12,13,14,15,16,23,24,25,26,27,28,31,32]:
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
	var neon: bool = fight.rhythm
	var smash: bool = fight.mode==3
	var accent := LEFT if neon else Color("ffd287")
	panel(16,16,219,105)
	draw_circle(Vector2(36,39),5,accent)
	label(49,44,"L I N K   /   "+("BAY 03" if smash else ("PULSE" if neon else "LODGE")),accent,15)
	label(31,78,"废弃工厂" if smash else ("双轨挑战" if neon else "松木剑馆"),INK,23)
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
		panel(16,132,219,79)
		label(31,165,"全部砸碎后自动补满",INK,16)
		label(31,193,"正在补货…" if stage.factory.refill>0 else "空格  /  换一批",RIGHT,15)
	elif neon:
		draw_blocks()
	else:
		draw_hp()
	panel(16,641,968,45)
	label(32,670,"1  剑馆     2  双轨     3  工厂",accent,15)
	label(282,670,"空格  "+["回满","开局","补货"][fight.mode-1],INK,15)
	label(427,670,"合手下滑  /  菜单" if not menu.together else "请继续向下滑 ↓",LEFT,15)
	label(635,670,"V  语音  "+voice.status,RIGHT if voice.status=="开" else DIM,15)
	label(883,670,"ESC   菜单",accent,15)

func draw_blocks():
	panel(16,133,219,135)
	label(31,162,"命中数",DIM,14)
	label(31,201,"%02d / 10" % fight.score,INK,30)
	label(148,199,"%.1f s" % (10.-fight.elapsed),LEFT,17)
	draw_rect(Rect2(32,216,183,4),Color("29435b"))
	draw_rect(Rect2(32,216,18.3*(10.-fight.elapsed),4),LEFT)
	label(31,249,"Perfect  %d     连击  %d" % [fight.perfect,fight.combo],INK,15)
	if not fight.running:
		panel(356,56,288,49)
		label(382,88,"按空格开始   ·   10 秒挑战" if fight.wave<0 else "挑战结束   ·   空格再来一局",LEFT,18)
	elif absf(fight.elapsed-2*fight.wave-fight.ARRIVAL)<=fight.WINDOW:
		draw_arc(Vector2(500,78),16,0,TAU,48,LEFT,3,true)
	for msg in fight.feedback:
		var age: float = fight.elapsed-msg.time
		var p: Vector2 = stage.cam.unproject_position(msg.pos+Vector3.UP*.65)
		label(p.x-49,p.y-age*72,msg.grade,Color("132744"),29)
		label(p.x-50,p.y-age*72-2,msg.grade,Color("ffea98"),29)

func draw_hp():
	panel(16,133,219,229)
	label(31,161,"铠甲耐久",INK,17)
	var y := 190
	for region in fight.hp:
		var value: int = fight.hp[region]
		var color := Color("ff6558") if region==flash or value<=25 else Color("ffc672")
		label(31,y,region,INK,14)
		draw_rect(Rect2(75,y-9,100,5),Color("344056"))
		draw_rect(Rect2(75,y-9,value,5),color)
		label(187,y,str(value),color,14)
		y += 26
	label(31,346,"命中  "+fight.hit+"   −25" if fight.hit!="" else "向前挥剑，击中铠甲",DIM,14)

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
	for region in stage.zones:
		var line = stage.zones[region]
		var mid: Vector3 = line[0].lerp(line[1],.5)
		assert(fight.contact(mid+Vector3.BACK,mid)==region,region)
	var head: Vector3 = stage.zones["头部"][0]
	fight.step(0,head+Vector3.BACK,head+Vector3.BACK*.45,1000)
	fight.step(0,head+Vector3.BACK,head,1050)
	assert(fight.hp["头部"]==75)
	fight.restart()
	assert(fight.hp["头部"]==100)
	fight.set_mode(true)
	fight.restart()
	for wave in 5:
		assert(fight.wave==wave)
		fight.tick(1.4)
		for i in 2:
			var pos: Vector3 = fight.cubes[i].position
			fight.step(i,pos+Vector3.BACK,pos+Vector3.BACK*.5,1000+2000*wave)
			fight.step(i,pos+Vector3.BACK,pos,1050+2000*wave)
		fight.tick(.6)
	assert(fight.score==10 and fight.perfect==10 and not fight.running)
	fight.restart()
	fight.tick(1.58)
	var edge: Vector3 = fight.cubes[0].position
	fight.step(0,edge+Vector3.BACK,edge+Vector3.BACK*.5,1000)
	fight.step(0,edge+Vector3.BACK,edge,1050)
	assert(fight.score==1 and fight.perfect==0)
	fight.restart()
	fight.tick(1.4)
	var point: Vector3 = fight.cubes[0].position
	for t in 4:
		fight.step(0,point+Vector3.BACK,point,1000+t*40)
	assert(fight.score==0)
	fight.tick(.45)
	assert(fight.cubes[0].get_child(0).material_override.albedo_color.a<1.)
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
	fight.set_mode(true)
	for n in 37:
		var direction := Vector3.FORWARD.rotated(Vector3.RIGHT,n*TAU/36.)
		var body := {13:Vector3(-.3,1,0),14:Vector3(.3,1,0)}
		for i in 2:
			var reach := direction if i==1 else -direction
			body[i+15] = body[i+13]+Vector3(reach.x,reach.y,-reach.z)*.3
		stage.render_pose(body,false)
		fight.follow(3000+n*40)
		assert(fight.blades[0].position.x<0 and fight.blades[1].position.x>0)
		assert(fight.blades[1].basis.y.dot(direction)>.999)
		assert(fight.blades[0].basis.y.dot(-direction)>.999)
	fight.set_mode(false,true)
	assert(stage.factory.visible and not stage.rooms.lodge.visible and fight.mode==3)
	for item in stage.factory.items:
		var p: Vector3 = item.bounds.get_center()
		assert(stage.factory.strike(p+Vector3.BACK*.04,p,Vector3.FORWARD,fight.fx))
	assert(stage.factory.broken==9 and stage.factory.pieces.size()>0)
	stage.factory.advance(2.)
	assert(stage.factory.broken==0)
	var hands := {11:Vector2(20,30),12:Vector2(60,30),40:Vector2(40,30),15:Vector2(35,25),16:Vector2(45,25)}
	menu.hands(hands,20000)
	hands[15].y+=32
	hands[16].y+=32
	menu.hands(hands,20200)
	assert(menu.opened)
	menu.rects = [Rect2(214,215,278,68),Rect2(508,215,278,68),Rect2(214,296,278,68),Rect2(508,296,278,68),Rect2(214,377,278,68)]
	hands[16] = Vector2(25,44)
	for frame in 12:
		menu.hands(hands,20500+frame*100)
	assert(not menu.opened and fight.mode==3)
	menu.command("退出游戏")
	assert(menu.confirm)
	menu.command("取消退出")
	assert(not menu.confirm)
	menu.command("松木剑馆")
	assert(fight.mode==1 and not menu.opened)
	print("Factory, refill, hand gesture and command OK")
	print("Both forearms: full circle OK")
	print("Two swords, 5 pairs, 10 hits, misses, six zones and movement OK")
	get_tree().quit()
