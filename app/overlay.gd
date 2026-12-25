extends Node2D

var game
var opened := false
var settings := false
var confirm := false
const MOD_IDS = [1,2,3,5]
enum Page { MAIN, MODULES, MUSIC }
var page := Page.MAIN
var brightness := 100
var together := 0
var raised_at := 0
var near_time := 0
var anchor := Vector2.ZERO
var hover := -1
var since := 0
var ready_at := 0
var cursor := Vector2(-1,-1)
var last_point := 0
var locked := -1
var active_hand := 16
var selected := 0
var show_camera := true
var saved := ConfigFile.new()
var rects := []
var font := SystemFont.new()

func setup(parent):
	game = parent
	font.font_names = ["Microsoft YaHei UI","Microsoft YaHei"]
	z_index = 20
	hide()
	saved.load("user://preferences.ini")
	game.fight.fx.volume = saved.get_value("game","volume",.6)
	game.fight.fx.enabled = saved.get_value("game","fx",true)
	game.fight.assist = saved.get_value("game","assist",false)
	game.stage.compact = saved.get_value("game","compact",true)
	game.camera = saved.get_value("game","camera",0)
	brightness = saved.get_value("game","brightness",100)
	apply_light()
	show_camera = saved.get_value("game","preview",true)

func save():
	var values = {"brightness":brightness,"volume":game.fight.fx.volume,"fx":game.fight.fx.enabled,"assist":game.fight.assist,
		"compact":game.stage.compact,"camera":game.camera,"preview":show_camera}
	for key in values:
		saved.set_value("game",key,values[key])
	saved.save("user://preferences.ini")

func apply_light():
	game.stage.cam.environment.adjustment_enabled = true
	game.stage.cam.environment.adjustment_brightness = brightness*.01

func change(open,opts=false,ask=false,next_page=Page.MAIN):
	page = next_page
	settings = opts
	confirm = ask
	opened = open
	visible = opened
	selected = 0
	game.fight.cancel()
	game.lounge.clear_hand()
	game.fight.music.stream_paused = open
	if open and game.fight.mode==5: game.lounge.board.cancel_hold()
	raised_at = 0
	hover = -1
	locked = -1
	together = 0
	ready_at = Time.get_ticks_msec()+620
	cursor = Vector2(-1,-1)
	rects.clear()
	queue_redraw()
	game.queue_redraw()

func toggle():
	change(not opened or settings or confirm or page!=Page.MAIN)

func options():
	if confirm:
		return ["取消","确认退出到桌面"]
	if page==Page.MODULES:
		var items := []
		for id in MOD_IDS:
			items.append(game.packs.TITLES[id]+("" if game.packs.active[id] else " · 未安装"))
		return items+["返回"]
	if page==Page.MUSIC:
		return ["继续本局","重新开始","退出到选曲","返回"] if game.fight.running else ["返回选曲","开始游戏","选择模块","返回"]
	if not settings:
		return ["继续游戏","选择模块","模块管理","设置","校准中心","退出到桌面"]
	return ["音量   ‹  %d%%  ›" % roundi(game.fight.fx.volume*100),"亮度   ‹  %d%%  ›" % brightness,
		"离线语音    "+game.voice.status,"相机预览    "+flag(show_camera),"命中粒子    "+flag(game.fight.fx.enabled),
		"向前辅助    "+flag(game.fight.assist),"固定站姿    "+flag(game.stage.compact),
		"摄像头   ‹  0%d  ›" % game.camera,"切换全屏 / 窗口","返回"]

func flag(v):
	return "开" if v else "关"

func room(index):
	if index!=4 and not game.packs.active.get(index,false): index=4
	game.fight.set_mode(index)
	game.lounge.enter(index)
	change(false)

func adjust(index,delta):
	match index:
		0:
			game.fight.fx.volume = clampf(game.fight.fx.volume+.1*delta,0.,1.)
			game.fight.fx.sound(true,0)
		1:
			brightness = clampi(brightness+delta*10,60,150)
			apply_light()
		2: game.voice.toggle()
		3: show_camera = not show_camera
		4: game.fight.fx.enabled = not game.fight.fx.enabled
		5: game.fight.assist = not game.fight.assist
		6: game.stage.compact = not game.stage.compact
		7:
			game.camera = posmod(game.camera+delta,4)
			game.start()
		8:
			var win := get_window()
			win.mode = Window.MODE_FULLSCREEN if win.mode==Window.MODE_WINDOWED else Window.MODE_WINDOWED
		9: toggle()
	save()
	queue_redraw()

func activate(delta=1):
	if confirm:
		if selected==1:
			get_tree().quit()
		else:
			toggle()
	elif settings:
		adjust(selected,delta)
	elif page==Page.MODULES:
		if selected==MOD_IDS.size(): toggle()
		elif MOD_IDS[selected]==game.fight.mode: change(false)
		else: room(MOD_IDS[selected])
	elif page==Page.MUSIC:
		match selected:
			0: change(false)
			1:
				change(false)
				game.primary()
			2:
				if game.fight.running: room(2)
				else: change(true,false,false,Page.MODULES)
			3: toggle()
	else:
		match selected:
			0:
				if game.fight.mode==2: change(true,false,false,Page.MUSIC)
				else: change(false)
			1: change(true,false,false,Page.MODULES)
			2: room(4)
			3: change(true,true)
			4:
				game.stage.calibrate()
				change(false)
			5: change(true,false,true)

func command(cmd):
	match cmd:
		"打开菜单","取消退出": change(true)
		"继续游戏": change(false)
		"回家","两居室": room(1)
		"音游","音乐游戏": room(2)
		"废弃工厂": room(3)
		"左转","右转":
			if game.fight.mode==3 and not opened: game.rotate_factory(-1 if cmd=="左转" else 1)
		"模块管理": room(4)
		"前进","停下":
			if game.fight.mode==3: game.stage.factory.auto_walk=cmd=="前进"
		"切换视角":
			if game.fight.mode in [3,5]: game.lounge.action(3)
			elif game.fight.mode==2: game.fight.change_view()
			elif game.fight.mode==1: game.stage.home.change_view()
		"打开手机","收起手机":
			if game.fight.mode==1 and game.stage.home.first:
				if cmd=="打开手机": game.lounge.phone.start()
				else: game.lounge.phone.close()
		"棋房": room(5)
		"简单","中等","困难": game.difficulty(["简单","中等","困难"].find(cmd))
		"打开主卧","打开次卧","打开厨房","打开浴室","打开大门":
			var door := ["打开主卧","打开次卧","打开厨房","打开浴室","打开大门"].find(cmd)
			if game.fight.mode==1 and not game.stage.home.opened[door]: game.stage.home.toggle(door)
		"躺下","起床":
			if game.fight.mode==1 and ((game.stage.home.sleep_in<0)==(cmd=="躺下")): game.stage.home.bed(0)
		"开始挑战","重新开始","重置物品":
			game.fight.restart()
			change(false)
		"打开设置": change(true,true)
		"音量加大": adjust(0,1)
		"音量减小": adjust(0,-1)
		"提高亮度": adjust(1,1)
		"降低亮度": adjust(1,-1)
		"重新定位": game.stage.calibrate()
		"退出游戏": change(true,false,true)
		"确认退出":
			if confirm:
				get_tree().quit()
		"关闭语音": game.voice.stop()

func handle(event):
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_ESCAPE: toggle()
			KEY_UP,KEY_DOWN:
				selected = posmod(selected+(2 if event.keycode==KEY_DOWN else -2),options().size())
			KEY_ENTER,KEY_SPACE: activate()
			KEY_LEFT,KEY_RIGHT:
				if settings and selected in [0,1,7]:
					adjust(selected,1 if event.keycode==KEY_RIGHT else -1)
				else:
					selected = posmod(selected+(1 if event.keycode==KEY_RIGHT else -1),options().size())
			KEY_TAB: selected = (selected+1)%options().size()
		queue_redraw()
	elif event is InputEventMouse:
		var pos := get_local_mouse_position()
		for i in rects.size():
			if rects[i].has_point(pos):
				selected = i
				if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
					activate(-1 if pos.x<rects[i].get_center().x else 1)
				queue_redraw()
				break

func lost():
	raised_at = 0
	hover = -1
	together = 0
	cursor = Vector2(-1,-1)
	queue_redraw()

func hands(p,now):
	if now-last_point>430:
		lost()
	last_point = now
	if now<ready_at or not p.has_all([11,12,40]):
		return
	var span: float = p[11].distance_to(p[12])
	if span<12:
		return
	var center: Vector2 = p[40]
	if not opened:
		if not p.has_all([15,16]):
			if now-near_time>370: together = 0
			raised_at = 0
			return
		var mid: Vector2 = p[15].lerp(p[16],.5)
		var gap: float = p[15].distance_to(p[16])/span
		if maxf(p[15].y,p[16].y)<center.y-.27*span:
			if not raised_at: raised_at = now
			if now-raised_at>=850:
				change(true)
				return
		else: raised_at = 0
		if gap<.83: near_time = now
		if not together and gap<.78 and mid.y<center.y+.67*span:
			together = now
			anchor = mid
		if together:
			if now-together>1800 or now-near_time>370:
				together = 0
			elif mid.y<anchor.y:
				anchor = mid
			elif now-together>=75 and mid.y-anchor.y>span*.37 and absf(mid.x-anchor.x)<span*.93 and gap<1.18:
				change(true)
		return
	if not p.has(15) and not p.has(16):
		lost()
		return
	var other := 31-active_hand
	if not p.has(active_hand) or (p.has(other) and p[other].y<p[active_hand].y-span*.38):
		active_hand = other
		hover = -1
		cursor = Vector2(-1,-1)
	var local: Vector2 = (p[active_hand]-center)/span
	if local.y>1.0:
		lost()
		return
	var aim := Vector2(500+local.x*400,305+local.y*290).clamp(Vector2(10,10),Vector2(990,690))
	var old := cursor
	cursor = aim if cursor.x<0 else cursor.lerp(aim,.56)
	var index := -1
	for i in rects.size():
		if rects[i].has_point(cursor):
			index = i
	# Arm a tile briefly before a deliberate down-cut. Dwell works too.
	var cut: bool = hover>=0 and now-since>=200 and cursor.y-old.y>36 and not confirm
	if not cut and index!=hover:
		hover = index
		since = now
		if index>=0:
			selected = index
	if locked>=0 and locked!=index:
		locked = -1
	if hover>=0 and hover!=locked and (cut or now-since>=(1350 if confirm else 900)):
		selected = hover
		locked = hover
		var direction := -1 if old.x<rects[hover].get_center().x else 1
		activate(direction)
		ready_at = now+560
		hover = -1
	queue_redraw()

func panel(rect,c,r=12):
	var style := StyleBoxFlat.new()
	style.bg_color = c
	style.set_corner_radius_all(r)
	draw_style_box(style,rect)

func _draw():
	if not opened:
		return
	draw_rect(Rect2(-2000,-2000,5000,5000),Color("050a17b8"))
	var top := 206 if confirm else (64 if settings else (172 if page==Page.MUSIC else 128))
	panel(Rect2(177,top,646,700-2*top),Color("111c31f4"),24)
	var title: String = "退出游戏？" if confirm else ("游戏设置" if settings else ["游戏菜单","选择模块","Music Game"][page])
	var current: String = game.packs.TITLES.get(game.fight.mode,"模块管理")
	draw_texture_rect(preload("res://link.png"),Rect2(728,top+27,58,58),false)
	draw_string(font,Vector2(214,top+44),"L I N K    /    "+current,0,-1,16,game.LEFT)
	draw_string(font,Vector2(214,top+87),title,0,-1,29,Color.WHITE)
	rects.clear()
	var entries = options()
	for i in entries.size():
		var rect := Rect2(214+i%2*294,top+112+floori(i/2.)*81,278,68)
		if i>=4 and not settings:
			rect.position.y+=12
			if i==4: draw_line(Vector2(214,rect.position.y-13),Vector2(786,rect.position.y-13),Color("324762"))
			if page==Page.MODULES: rect.size.x=572
		rects.append(rect)
		var focus := i==selected
		panel(rect,game.LEFT if focus else Color("253851"),11)
		draw_string(font,rect.position+Vector2(0,41),entries[i],HORIZONTAL_ALIGNMENT_CENTER,rect.size.x,20,Color("081b29") if focus else Color.WHITE)
		if hover==i and locked!=i:
			var progress := clampf((last_point-since)/(1350. if confirm else 900.),0.,1.)
			draw_rect(Rect2(rect.position+Vector2(8,59),Vector2((rect.size.x-16)*progress,4)),Color("ff9442"))
	draw_string(font,Vector2(214,700-top-28),"抬起单手移动光标 · 停留确认 · 调节时指向左减右加" if settings else "抬起单手移动光标 · 停留确认 · Esc 返回",0,-1,16,game.DIM)
	if cursor.x>=0:
		draw_circle(cursor,11,Color("ff9d48"),true,-1,true)
		draw_arc(cursor,14,0,TAU,36,Color.WHITE,2,true)
