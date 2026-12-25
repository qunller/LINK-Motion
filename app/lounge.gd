extends Node2D

var game
var phone=preload("res://mods/home/phone.gd").new()
var board
var mode=0
var buttons=[]
var focus=-1
var pointer=Vector2(-1,-1)
var since=0
var chosen=false
var pinch=false
var can_pinch=false
var held_cell=Vector2i(-1,-1)
var cell_since=0
var freeze=0
var mouse_drag=false

func _ready():
	game=get_parent()
	z_index=5
	add_child(phone)

func enter(value):
	phone.close()
	if is_instance_valid(board): board.cancel_hold()
	board=game.stage.board
	mode=value
	clear_hand()
	mouse_drag=false
	buttons.clear()
	visible=mode!=2
	if mode==5: board.rebuild()
	queue_redraw()

func toggle_pack(i):
	if not game.packs.toggle(i):
		queue_redraw()
		return
	var stage=game.stage
	if game.packs.active[i]:
		stage.mount(i,game.packs.create(i))
	else:
		var node=[null,stage.home,stage.rooms,stage.factory,null,stage.board][i]
		if node:
			stage.remove_child(node)
			node.queue_free()
		stage.mount(i,null)
	board=stage.board
	queue_redraw()
	game.queue_redraw()

func action(i):
	var home=game.stage.home
	match mode:
		1:
			if home.first:
				if i==0:
					if phone.pid>0: phone.close()
					else: phone.start()
				elif i==1: phone.send("next")
				else:
					phone.close()
					home.bed(0)
			elif i==7: home.change_view()
			elif i<5: home.toggle(i)
			else: home.bed(i-5)
		3:
			if i<2: game.rotate_factory(-1 if i==0 else 1)
			elif i==2: game.stage.factory.auto_walk=not game.stage.factory.auto_walk
			else: game.stage.factory.immersive=not game.stage.factory.immersive
		4:
			if i==game.packs.NAMES.size()*2:
				game.packs.open_library()
				queue_redraw()
				return
			var id=game.packs.NAMES.keys()[i/2]
			if i%2: toggle_pack(id)
			else: game.menu.room(id)
		5:
			if i<3: board.reset(i)
			elif i==3:
				board.first=not board.first
				board.camera()
			elif i==4:
				board.cancel_hold()
				board.undo()
				if board.side<0: board.undo()
			elif i==5: board.reset(board.kind)
			elif board.side==1: board.pass_go()
	queue_redraw()

func point(pos):
	for i in buttons.size():
		if buttons[i].has_point(pos): return i
	return -1

func click(pos):
	var i=point(pos)
	if i>=0:
		action(i)
	elif mode==1 and game.stage.home.first: game.stage.home.screen_click(pos,phone)
	elif mode==5:
		mouse_drag=true
		board.grab(pos)

func hands(p,now):
	if not visible or not p.has_all([40,11,12]) or not (p.has(15) or p.has(16)):
		clear_hand()
		return
	var span=maxf(12.,p[11].distance_to(p[12]))
	if mode==1 and game.stage.home.first and phone.gesture(p,now,span):
		clear_hand()
		return
	var wrist: Vector2=p.get(16,Vector2(0,1e5))
	if p.has(15) and p[15].y<wrist.y and (mode!=5 or not p.has(16)): wrist=p[15]
	var v: Vector2=(wrist-p[40])/span
	if v.y>.95:
		clear_hand()
		return
	var pos=Vector2(500+v.x*448,300+v.y*356)
	pointer=pos if pointer.x<0 else pointer.lerp(pos,.42)
	var i=point(pointer)
	if focus!=i:
		focus=i
		since=now
		chosen=false
	if mode==5 and i<0 and not mouse_drag:
		var cell=board.point(pointer)
		if cell!=held_cell:
			held_cell=cell
			cell_since=now
		if p.has_all([20,22]):
			var gap=p[20].distance_to(p[22])/span
			if gap>.145: can_pinch=true
			if can_pinch and gap<.075 and not pinch:
				can_pinch=false
				pinch=true
				if not board.carry: board.grab(pointer)
			elif gap>.145 and pinch:
				pinch=false
				if board.carry: board.drop(pointer)
				freeze=now+550
		if not pinch and now>freeze and now-cell_since>=850:
			if board.carry and (board.kind==2 or cell!=board.pick): board.drop(pointer)
			elif not board.carry: board.grab(pointer)
			cell_since=now
			freeze=now+500
	elif i>=0 and not chosen and now-since>=1050:
		chosen=true
		action(i)
	queue_redraw()

func clear_hand():
	focus=-1
	pointer=Vector2(-1,-1)
	held_cell=Vector2i(-1,-1)
	pinch=false
	can_pinch=false
	queue_redraw()

func text_at(x,y,t,size_px=16,color=Color.WHITE):
	draw_string(game.font,Vector2(x,y),t,0,-1,size_px,color)

func button(rect,t,on=false):
	var i=buttons.size()
	buttons.append(rect)
	draw_rect(rect,Color("286f74") if i==focus or on else Color("101c31ef"))
	text_at(rect.position.x+15,rect.position.y+28,t)
	if i==focus and not chosen:
		draw_rect(Rect2(rect.position+Vector2(0,rect.size.y-3),Vector2(rect.size.x*clampf((Time.get_ticks_msec()-since)/1050.,0,1),3)),game.LEFT)

func _draw():
	buttons.clear()
	var home=game.stage.home
	var entries=[]
	var x=18
	var y=170
	match mode:
		1:
			if home.first:
				entries=["收起手机" if phone.pid>0 else "打开抖音","滑到下一条","起床"]
				if not phone.texture:
					text_at(437,328,"正在连接抖音…" if phone.pid>0 else "右手举至脸旁",18,game.LEFT)
					text_at(439,367,"左手上滑翻页",17)
			else:
				for j in 5: entries.append(("关  " if home.opened[j] else "开  ")+home.NAMES[j])
				entries.append_array(["躺下 · 主卧","躺下 · 次卧","俯视全屋  F" if home.follow_view else "跟随视角  F"])
				for j in 5:
					if home.follow_view: break
					var pos: Vector2=game.stage.cam.unproject_position(home.DOORS[j]+Vector3.UP*.9)
					draw_rect(Rect2(pos-Vector2(36,16),Vector2(72,25)),Color("132132be"))
					text_at(pos.x-23,pos.y+3,home.NAMES[j],14)
		3:
			y=235
			entries=["←  左转 90°","→  右转 90°","停止前进" if game.stage.factory.auto_walk else "自动前进","第三人称  F" if game.stage.factory.immersive else "第一人称  F"]
		4:
			draw_rect(Rect2(0,0,1000,636),Color("0b1426"))
			text_at(186,95,"LINK    /    模块管理",30)
			text_at(186,141,"将同版本 .link 文件放入安装目录，点击「安装」。卸载后可直接装回。",16,game.LEFT)
			var row=0
			for id in game.packs.NAMES:
				var on=game.packs.active[id]
				button(Rect2(186,192+row*83,420,57),str(id)+"     "+game.packs.TITLES[id]+("     /  进入" if on else "     /  未安装"),on)
				button(Rect2(625,192+row*83,172,57),"卸载" if on else "安装")
				row+=1
			if not OS.has_feature("editor"):
				button(Rect2(625,536,172,46),"打开安装目录")
			text_at(186,564,game.packs.error,16,game.RIGHT)
		5:
			y=129
			x=826
			entries=["国际象棋","中国象棋","围棋 · 9 路","俯视" if board.first else "第一人称","悔棋","重新开局"]
			if board.kind==2: entries.append("停一手")
			draw_rect(Rect2(16,22,198,118),Color("101c31ec"))
			text_at(31,54,"棋房    /    "+entries[board.kind],19)
			text_at(31,87,"对局结束" if board.finished else ("机器人思考中" if board.side<0 else ("松开落子" if board.carry else "捏合或悬停拿子")),16,game.LEFT)
			text_at(31,118,board.note if board.note else "F 切换视角",15)
	for j in entries.size(): button(Rect2(x,y+54*j,167,44),entries[j],mode==5 and board.kind==j)
	if pointer.x>=0: draw_circle(pointer,8,Color("ff9850"))
