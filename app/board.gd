extends Node2D
# Local two-player boards. Positive pieces move first.
var cursor = Vector2(-1,-1)
var kind = 0
var grid = {}
var moves = []
var side = 1
var pick = Vector2i(-1,-1)
var width = 8
var height = 8
var step = 66
var note = ""
var finished = false
var previous = {}
var last = Vector2i(-1,-1)
var rights = {}
var ep = Vector2i(-1,-1)
var passes = 0
var font = SystemFont.new()
var symbols = SystemFont.new()
const DIRS = [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]

func _ready():
	font.font_names = ["Microsoft YaHei UI","Microsoft YaHei"]
	symbols.font_names = ["Segoe UI Symbol","DejaVu Sans"]
	reset(0)

func reset(index):
	kind = index
	width = [8,9,9][kind]
	height = [8,10,9][kind]
	step = [66,57,62][kind]
	grid.clear()
	previous.clear()
	rights.clear()
	moves.clear()
	side = 1
	passes = 0
	note = ""
	finished = false
	pick = Vector2i(-1,-1)
	ep = pick
	last = pick
	if kind!=2:
		var back = [[4,2,3,5,6,3,2,4],[4,2,3,5,6,5,3,2,4]][kind]
		for x in width:
			for s in [1,-1]:
				var y = height-1 if s==1 else 0
				grid[Vector2i(x,y)] = back[x]*s
				if kind==0 or x%2==0:
					grid[Vector2i(x,y-s*(1 if kind==0 else 3))] = s
				if kind==1 and x in [1,7]:
					grid[Vector2i(x,y-2*s)] = s*7
	queue_redraw()

func valid(p):
	return p.x>=0 and p.y>=0 and p.x<width and p.y<height

func between(a,b):
	var d = (b-a).sign()
	var total = 0
	var p = a+d
	while p!=b:
		if grid.has(p): total+=1
		p+=d
	return total

func pattern(a,b,attack=false):
	var piece: int = grid.get(a,0)
	var s = signi(piece)
	var dx: int = absi(b.x-a.x)
	var dy: int = absi(b.y-a.y)
	if a==b or not valid(b) or grid.get(b,0)*s>0: return false
	var straight = dx*dy==0
	var forward: int = (a.y-b.y)*s
	var castle: bool = absi(b.x-4)<=1 and (b.y>=7 if s>0 else b.y<=2)
	match absi(piece):
		1:
			if kind==1:
				return (dx==0 and forward==1) or (dy==0 and dx==1 and (a.y<=4 if s>0 else a.y>=5))
			if attack: return dx==1 and forward==1
			if dx==1: return forward==1 and (grid.has(b) or b==ep)
			return dx==0 and not grid.has(b) and (forward==1 or (forward==2 and a.y==(6 if s>0 else 1) and between(a,b)==0))
		2:
			if dx*dy!=2: return false
			return kind==0 or not grid.has(a+Vector2i((b.x-a.x)/2,(b.y-a.y)/2))
		3:
			if kind==0: return dx==dy and between(a,b)==0
			return dx==2 and dy==2 and (b.y>=5 if s>0 else b.y<=4) and not grid.has((a+b)/2)
		4: return straight and between(a,b)==0
		5:
			if kind==1: return castle and dx==1 and dy==1
			return (straight or dx==dy) and between(a,b)==0
		6:
			if kind==1:
				if dx==0 and grid.get(b,0)==-6*s and between(a,b)==0: return true
				return castle and dx+dy==1
			if dx<=1 and dy<=1: return true
			if attack or dy!=0 or dx!=2 or a.x!=4 or rights.has(a): return false
			var rook = Vector2i(7 if b.x==6 else 0,a.y)
			return grid.get(rook,0)==4*s and not rights.has(rook) and between(a,rook)==0 and not check(s) and legal(a,(a+b)/2)
		7: return straight and between(a,b)==(1 if grid.has(b) else 0)
	return false

func check(s):
	var k = grid.find_key(6*s)
	if k==null: return true
	for a in grid:
		if grid[a]*s<0 and pattern(a,k,true): return true
	return false

func perform(a,b):
	var piece: int = grid[a]
	grid.erase(a)
	if kind==0 and absi(piece)==1:
		if b==ep: grid.erase(Vector2i(b.x,a.y))
		if b.y in [0,7]: piece*=5
	if kind==0 and absi(piece)==6 and absi(a.x-b.x)==2:
		var r = Vector2i(7 if b.x==6 else 0,b.y)
		grid[(a+b)/2] = grid[r]
		grid.erase(r)
	grid[b] = piece

func legal(a,b):
	if not pattern(a,b) or absi(grid.get(b,0))==6: return false
	var old = grid
	grid = grid.duplicate()
	perform(a,b)
	var ok = not check(side)
	grid = old
	return ok

func any_move():
	for a in grid.keys():
		if grid[a]*side<0: continue
		for x in width:
			for y in height:
				if legal(a,Vector2i(x,y)): return true
	return false

func group(at):
	var todo = [at]
	var seen = {}
	var liberty = false
	while todo.size():
		var p = todo.pop_back()
		if seen.has(p): continue
		seen[p] = true
		for d in DIRS:
			var q = p+d
			if not valid(q): continue
			if not grid.has(q): liberty = true
			elif grid[q]==grid[at]: todo.append(q)
	return [] if liberty else seen.keys()

func snapshot():
	moves.append([grid.duplicate(),side,previous.duplicate(),rights.duplicate(),ep,last,passes])

func undo():
	if not moves.size(): return
	var old = moves.pop_back()
	grid=old[0]; side=old[1]; previous=old[2]; rights=old[3]; ep=old[4]; last=old[5]; passes=old[6]
	pick=Vector2i(-1,-1); finished=false; note=""
	queue_redraw()

func pass_go():
	if finished or kind!=2: return
	snapshot()
	previous=grid.duplicate()
	passes+=1
	side*=-1
	if passes==2:
		finished=true
		note="双方停着 · 请数子"
	else: note="停一手"
	queue_redraw()

func play(b):
	if not valid(b) or finished: return
	queue_redraw()
	if kind==2:
		if grid.has(b): return
		snapshot()
		grid[b]=side
		for d in DIRS:
			if grid.get(b+d,0)==-side:
				for p in group(b+d): grid.erase(p)
		if group(b).size() or grid==previous:
			undo()
			note="禁入点或打劫"
			return
		previous=moves.back()[0]
		passes=0
		note=""
	else:
		if grid.get(b,0)*side>0:
			pick=b
			return
		if not grid.has(pick) or not legal(pick,b): return
		snapshot()
		var two: bool = absi(grid[pick])==1 and absi(pick.y-b.y)==2
		perform(pick,b)
		ep=(pick+b)/2 if two else Vector2i(-1,-1)
		rights[pick]=true
		rights[b]=true
	last=b
	side*=-1
	pick=Vector2i(-1,-1)
	if kind!=2:
		finished=not any_move()
		note="将军" if check(side) else ""
		if finished: note="绝杀" if check(side) or kind==1 else "和棋"

func center(p):
	return Vector2(480,332)+(Vector2(p)-Vector2(width-1,height-1)*.5)*step

func click(pos):
	var dest = Vector2i(((pos-center(Vector2i.ZERO))/step).round())
	play(dest)

func _draw():
	draw_rect(Rect2(0,0,780,635),Color("16232a"))
	var corner = center(Vector2i.ZERO)-Vector2.ONE*step*.5
	draw_rect(Rect2(corner-Vector2.ONE*8,Vector2(width,height)*step+Vector2.ONE*16),Color("a37140"))
	draw_rect(Rect2(corner,Vector2(width,height)*step),Color("f0c789"))
	if kind!=0:
		for x in width:
			for y in height:
				var a = center(Vector2i(x,y))
				if y<height-1 and not (kind==1 and y==4 and x>0 and x<8): draw_line(a,a+Vector2.DOWN*step,Color("684526"),1.5)
				if x<width-1: draw_line(a,a+Vector2.RIGHT*step,Color("684526"),1.5)
		if kind==1:
			for y in [0,7]:
				for x in [3,5]: draw_line(center(Vector2i(x,y)),center(Vector2i(8-x,y+2)),Color("684526"),1.5)
	for x in width:
		for y in height:
			var p = Vector2i(x,y)
			var pos = center(p)
			if kind==0:
				draw_rect(Rect2(pos-Vector2.ONE*33,Vector2(66,66)),Color("648273" if (x+y)%2 else "ebe7d5"))
			if pick==p or p==last: draw_circle(pos,step*.49,Color("fca34f"))
			if grid.has(p):
				var v: int = grid[p]
				if kind==0:
					draw_string(symbols,pos+Vector2(-33,18)," ♟♞♝♜♛♚"[absi(v)],HORIZONTAL_ALIGNMENT_CENTER,66,48,Color("fffbf0") if v>0 else Color("182226"))
				else:
					draw_circle(pos,step*.43,Color("221d1a" if v>0 else "fff8ec") if kind==2 else Color("fce2af"),true,-1,true)
					if kind==1:
						draw_circle(pos,step*.41,Color("734c32"),false,2,true)
						draw_string(font,pos+Vector2(-26,10),(" 兵马相仕帅炮" if v>0 else " 卒马象士将炮").insert(4,"车")[absi(v)],HORIZONTAL_ALIGNMENT_CENTER,52,27,Color("ba3628" if v>0 else "192b31"))
			if kind!=2 and grid.has(pick) and legal(pick,p): draw_circle(pos,6,Color("ff733a"))
	draw_string(font,Vector2(26,323),["国际象棋","中国象棋","围棋 · 9 路"][kind],0,-1,23)
	draw_string(font,Vector2(26,372),("对局结束" if finished else ((["白方","红方","黑方"][kind] if side>0 else ("白方" if kind==2 else "黑方"))+"行棋")),0,-1,17,Color("75ebd3"))
	draw_string(font,Vector2(26,411),note,0,-1,15,Color("ffc174"))
	if cursor.x>=0: draw_circle(cursor,9,Color("ed8341"))
