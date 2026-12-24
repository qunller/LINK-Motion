extends Node2D

var game
var phone = preload("res://phone.gd").new()
var board = preload("res://board.gd").new()
var film := VideoStreamPlayer.new()
var picker := FileDialog.new()
var buttons := []
var mode := 0
var focus := -1
var pointer := Vector2(-1,-1)
var since := 0
var chosen := false
var status := "选择本地视频，或前往常用平台"
var names := ["家","四轨挑战","废弃工厂","私人影院","棋房"]

func _ready():
	game = get_parent()
	z_index = 5
	add_child(phone)
	add_child(film)
	film.position = Vector2(45,103)
	film.size = Vector2(720,405)
	film.expand = true
	film.finished.connect(func(): status="播放结束"; film.hide(); queue_redraw())
	add_child(board)
	add_child(picker)
	picker.title="打开本地视频"
	picker.file_mode=FileDialog.FILE_MODE_OPEN_FILE
	picker.access=FileDialog.ACCESS_FILESYSTEM
	picker.filters=PackedStringArray(["*.ogv,*.mp4,*.mkv,*.webm,*.avi,*.mov;视频"])
	picker.file_selected.connect(play_movie)
	board.hide()
	film.hide()

func play_movie(path):
	var ext: String = path.get_extension().to_lower()
	if ext=="ogv":
		var stream := VideoStreamTheora.new()
		stream.file = path
		film.stream = stream
		film.show()
		film.play()
		status = path.get_file()
	elif ext in ["mp4","mkv","webm","avi","mov"]:
		film.stop()
		film.hide()
		status = "系统播放器  /  "+path.get_file()
		OS.shell_open(path)
	queue_redraw()

func enter(value):
	phone.close()
	mode=value
	focus=-1
	buttons.clear()
	board.visible=mode==5
	visible=mode!=2
	if mode!=4:
		film.stop()
		film.hide()
		status="选择本地视频，或前往常用平台"
	queue_redraw()

func action(i):
	var home = game.stage.home
	match mode:
		1:
			if i<5: home.toggle(i)
			else:
				phone.close()
				home.bed(i-5)
		3: game.rotate_factory(-1 if i==0 else 1)
		4:
			if i==0: picker.popup_centered_ratio(.7)
			elif i==1:
				if film.visible: film.paused=not film.paused
			elif i==2: phone.start()
		5:
			if i<3: board.reset(i)
			elif i==3: board.undo()
			elif i==4: board.reset(board.kind)
			else: board.pass_go()
	queue_redraw()

func point(pos):
	for i in buttons.size():
		if buttons[i].has_point(pos): return i
	if mode==5:
		var dest := Vector2i(((pos-board.center(Vector2i.ZERO))/board.step).round())
		if board.valid(dest): return 100+dest.x+dest.y*10
	return -1

func click(pos):
	var i: int = point(pos)
	if i<0: return
	if i>=100: board.click(pos)
	else: action(i)

func hands(p,now):
	if not visible or not p.has_all([40,11,12]) or not (p.has(15) or p.has(16)):
		clear_hand()
		return
	if mode==1 and game.stage.home.sleep_in>=0 and game.stage.home.route.is_empty():
		if phone.gesture(p,now,maxf(12.,p[11].distance_to(p[12]))):
			clear_hand()
			return
	elif mode==4 and phone.pid>0:
		phone.gesture(p,now,maxf(12.,p[11].distance_to(p[12])))
		return
	var wrist: Vector2 = p.get(16,Vector2(0,1e5))
	if p.has(15) and p[15].y<wrist.y: wrist=p[15]
	var v: Vector2 = (wrist-p[40])/maxf(12.,p[11].distance_to(p[12]))
	if v.y>.95:
		clear_hand()
		return
	var pos := Vector2(500+v.x*448,300+v.y*356)
	pointer = pos if pointer.x<0 else pointer.lerp(pos,.42)
	var i: int = point(pointer)
	if focus!=i:
		focus=i
		since=now
		chosen=false
	if i>=0 and not chosen and now-since>=1050:
		chosen=true
		click(pointer)
	queue_redraw()

func clear_hand():
	focus=-1
	pointer=Vector2(-1,-1)
	queue_redraw()

func text_at(x,y,t,size_px=16,color=Color.WHITE):
	draw_string(game.font,Vector2(x,y),t,0,-1,size_px,color)

func _draw():
	if not visible or mode<1: return
	var home = game.stage.home
	var entries := []
	var x := 18
	var y := 176
	if mode==1:
		if home.sleep_in>=0:
			draw_rect(Rect2(245,582,530,43),Color("101c31ef"))
			text_at(264,610,"右手举到脸旁 0.8 秒打开抖音   ·   左手上滑看下一条",18)
		for j in 5:
			entries.append(("关  " if home.opened[j] else "开  ")+home.NAMES[j])
		entries.append("起床" if home.sleep_in>=0 else "躺下 · 主卧")
		if home.sleep_in<0: entries.append("躺下 · 次卧")
		for j in 5:
			var pos: Vector2 = game.stage.cam.unproject_position(home.DOORS[j]+Vector3.UP*.9)
			draw_rect(Rect2(pos-Vector2(36,16),Vector2(72,25)),Color("132132be"))
			text_at(pos.x-23,pos.y+3,home.NAMES[j],14)
	elif mode==3:
		y=240
		entries=["←  左转 90°","→  右转 90°"]
	elif mode==4:
		draw_rect(Rect2(0,0,1000,636),Color("0c101c"))
		draw_rect(Rect2(39,97,732,417),Color("394462"))
		draw_rect(Rect2(45,103,720,405),Color("050811"))
		text_at(42,65,"LINK    /    私人影院",28)
		text_at(244,315,"选择 OGV 影片开始放映",26,Color("849bb9"))
		text_at(44,562,status.left(56),16)
		text_at(44,598,"OGV 内置播放   ·   MP4 等由系统播放器打开   ·   抖音窗口内左手上滑",14,Color("adc3d4"))
		entries=["选择影片","继续播放" if film.paused else "暂停播放","抖音 · 竖屏"]
		x=797
	elif mode==5:
		entries=["国际象棋","中国象棋","围棋 9 × 9","悔棋","重新开局"]
		if board.kind==2: entries.append("停一手")
		x=795
		text_at(795,112,"同机双人",22)
		text_at(795,146,"点击或悬停落子",15)
	buttons.clear()
	for i in entries.size():
		var box := Rect2(x,y+i*55,167,45)
		buttons.append(box)
		draw_rect(box,Color("245b64") if i==focus or (mode==5 and board.kind==i) else Color("101c31ef"))
		text_at(x+16,box.position.y+29,entries[i])
	if pointer.x>=0 and mode!=5:
		draw_circle(pointer,9,Color("ff9850"))
	if mode==5:
		board.cursor=pointer
		board.queue_redraw()
