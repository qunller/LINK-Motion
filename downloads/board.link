extends Node3D
# Local tabletop. Positive pieces move first.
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
	furnish()
	reset(0)

func reset(index):
	cancel_hold()
	thinking=0.
	dirty=true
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
	dirty=true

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
	dirty=true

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
	dirty=true

func play(b):
	if not valid(b) or finished: return
	dirty=true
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


var dirty=true
var models=Node3D.new()
var player=Node3D.new()
var pawn_nodes={}
var first=false
var thinking=0.
var carry=null
var aim_cell=Vector2i(-1,-1)
var hover_time=0.
var locked=false
var pointer3=Vector3.ZERO
var palm=Node3D.new()
var robot_arm=Node3D.new()
var actuator
var robot_time=0.
var bot_from=Vector3.ZERO
var pitch=.2
var materials={}

func solid(parent,pos,size,c,type=0):
	var n=MeshInstance3D.new()
	if type==0:
		n.mesh=BoxMesh.new()
	elif type==1:
		n.mesh=CylinderMesh.new()
		n.mesh.radial_segments=24
		size.y*=.5
	else:
		n.mesh=SphereMesh.new()
		n.mesh.radial_segments=16
		n.mesh.rings=8
	n.position=pos
	n.scale=size
	if not materials.has(c):
		var mat=StandardMaterial3D.new()
		mat.albedo_color=Color(c)
		mat.roughness=.45
		if c=="58f4de" or c=="ffdb91":
			mat.emission_enabled=true
			mat.emission=Color(c)
		materials[c]=mat
	n.material_override=materials[c]
	parent.add_child(n)
	return n

func furnish():
	add_child(models)
	add_child(player)
	add_child(palm)
	add_child(robot_arm)
	for x in range(-8,9):
		solid(self,Vector3(x*.5,-.05,0),Vector3(.49,.1,9),"84513a" if x%2 else "774832")
	solid(self,Vector3(0,2,-3.9),Vector3(9,4,.12),"283b43")
	for i in range(-12,13):
		solid(self,Vector3(i*.32,1.7,-3.78),Vector3(.1,3.4,.1),"86543c")
	for side_id in [-1,1]:
		solid(self,Vector3(side_id*2.5,1.64,-3.57),Vector3(1.35,2.2,.1),"ffdb91")
		for j in 5: solid(self,Vector3(side_id*2.5,.7+j*.48,-3.46),Vector3(1.4,.04,.1),"533325")
		solid(self,Vector3(side_id*3.8,2,0),Vector3(.1,4,8),"324952")
		solid(self,Vector3(side_id*1.02,.4,0),Vector3(.19,.8,1.95),"542f21")
	solid(self,Vector3(0,.81,0),Vector3(2.8,.15,2.26),"683925")
	for j in 14:
		solid(self,Vector3((j-6.5)*.199,.90,0),Vector3(.197,.035,2.22),"ae7447" if j%3 else "9d6541")
	for s in [-1,1]:
		var owner=self if s<0 else player
		var coat="d7e5ea" if s<0 else "396683"
		var face="243746" if s<0 else "edb286"
		solid(owner,Vector3(0,.49,s*1.58),Vector3(.86,.12,.82),"4d2b1e")
		solid(owner,Vector3(0,.89,s*1.91),Vector3(.82,.98,.12),"613725")
		solid(owner,Vector3(0,1.,s*1.58),Vector3(.73,1.,.52),coat,2)
		solid(owner,Vector3(0,1.67,s*1.55),Vector3(.64,.6,.57),coat if s<0 else face,2)
		if s<0:
			solid(owner,Vector3(0,1.67,-1.36),Vector3(.55,.34,.24),face,2)
			for x in [-.105,.105]:
				solid(owner,Vector3(x,1.67,-1.24),Vector3(.052,.115,.04),"58f4de",2)
		else: solid(owner,Vector3(0,1.81,1.61),Vector3(.68,.48,.63),"202a41",2)
		for d in [-1,1]:
			solid(owner,Vector3(.31*d,.25,s*1.69),Vector3(.07,.5,.07),"442820")
			solid(owner,Vector3(.19*d,.65,s*1.32),Vector3(.29,.26,.65),"233446",2)
			solid(owner,Vector3(.19*d,.38,s*1.1),Vector3(.24,.7,.22),"233446",2)
			solid(owner,Vector3(.38*d,1.12,s*1.37),Vector3(.21,.24,.6),coat,2)
			if s>0 or d==1: solid(owner,Vector3(.41*d,1.,s*1.11),Vector3(.19,.15,.21),face,2)
	actuator=solid(self,Vector3.ZERO,Vector3(.08,.08,.1),"71878f")
	solid(robot_arm,Vector3.ZERO,Vector3(.2,.14,.19),"273a49",2)
	solid(palm,Vector3(.046,.12,.12),Vector3(.15,.075,.18),"edb286",2)
	for d in [-1,1]: solid(palm,Vector3(.074*d,.075,.028),Vector3(.041,.059,.132),"ffcc9d",2)
	palm.hide()

func camera():
	var cam=get_parent().cam
	cam.projection=Camera3D.PROJECTION_PERSPECTIVE
	cam.fov=50
	player.visible=not first
	cam.position=Vector3(0,2.42,2.19) if first else Vector3(0,4.65,2.41)
	cam.look_at(Vector3(0,.95,-.09))
	get_parent().sun.light_energy=.31
	get_parent().sun.shadow_enabled=false

func coord(p):
	return Vector3((p.x-(width-1)*.5)*pitch,.96,(p.y-(height-1)*.5)*pitch)

func symbol(n,txt,c,y):
	var label=Label3D.new()
	label.font=font
	label.text=txt
	label.font_size=64
	label.pixel_size=.00148
	label.outline_size=0
	label.modulate=Color(c)
	label.position.y=y
	label.rotation.x=-PI/2
	n.add_child(label)

func make_piece(p,v):
	var n=Node3D.new()
	models.add_child(n)
	n.position=coord(p)
	var c="fff0c5" if v>0 else "233142"
	var id=absi(v)
	if kind==0:
		var h=[0,.068,.10,.119,.09,.14,.16][id]
		solid(n,Vector3(0,.016,0),Vector3(.162,.032,.162),c,1)
		solid(n,Vector3(0,h*.5+.02,0),Vector3(.077,h,.077),c,1)
		solid(n,Vector3(0,h+.025,0),Vector3(.119,.052,.119),c,1)
		if id==4:
			for j in 4: solid(n,Vector3(.046*cos(j*PI/2),h+.058,.046*sin(j*PI/2)),Vector3(.031,.036,.031),c)
		elif id==6:
			solid(n,Vector3(0,h+.08,0),Vector3(.022,.085,.025),c)
			solid(n,Vector3(0,h+.09,0),Vector3(.071,.018,.025),c)
		elif id==2: solid(n,Vector3(0,h+.074,-.022*signi(v)),Vector3(.072,.081,.135),c).rotation.x=.32
		else: solid(n,Vector3(0,h+.06,0),Vector3(.085,.084 if id==1 else .113,.085),c,2)
		if id==5: solid(n,Vector3(0,h+.122,0),Vector3(.05,.05,.05),"d99438",2)
	elif kind==1:
		solid(n,Vector3(0,.03,0),Vector3(.161,.06,.161),"f2ca86",1)
		symbol(n,(" 兵马相车仕帅炮" if v>0 else " 卒马象车士将炮")[id],"af211d" if v>0 else "142531",.032+.03)
	else:
		solid(n,Vector3(0,.028,0),Vector3(.18,.062,.18),"16202c" if v>0 else "fff4dc",2)
	return n

func rebuild():
	for part in models.get_children():
		models.remove_child(part)
		part.queue_free()
	pawn_nodes.clear()
	pitch=[.242,.211,.215][kind]
	solid(models,Vector3(0,.935,0),Vector3(2.04,.036,2.1),"e4af6a")
	for x in width:
		for y in height:
			var p=Vector2i(x,y)
			var loc=coord(p)
			if kind==0: solid(models,loc-Vector3.UP*.005,Vector3(pitch,.009,pitch),"684632" if (x+y)%2 else "f7dbab")
			else:
				if y<height-1 and not (kind==1 and y==4 and x>0 and x<8): solid(models,loc+Vector3(0,-.005,pitch*.5),Vector3(.006,.004,pitch),"503220")
				if x<width-1: solid(models,loc+Vector3(pitch*.5,-.005,0),Vector3(pitch,.004,.006),"503220")
			if p==last: solid(models,loc,Vector3(.193,.008,.193),"ffdb91",1)
			if grid.has(p): pawn_nodes[p]=make_piece(p,grid[p])
	if kind==1:
		for y in [1,8]:
			for d in [-1,1]: solid(models,coord(Vector2i(4,y))-Vector3.UP*.005,Vector3(.007,.004,pitch*2.83),"503220").rotation.y=d*PI/4
	if kind==2: make_piece(Vector2i(9,6),1)
	dirty=false

func cancel_hold():
	robot_time=0.
	carry=null
	pick=Vector2i(-1,-1)
	hover_time=0.
	locked=false
	dirty=true

func point(pos):
	var cam=get_parent().cam
	var hit=Plane(Vector3.UP,.96).intersects_ray(cam.project_ray_origin(pos),cam.project_ray_normal(pos))
	if hit==null: return Vector2i(-1,-1)
	pointer3=hit
	var rel=(hit-coord(Vector2i.ZERO))/pitch
	return Vector2i(roundi(rel.x),roundi(rel.z))

func grab(pos):
	if dirty: rebuild()
	if side!=1 or finished or carry: return
	var p=point(pos)
	if kind==2:
		if not valid(p) and p!=Vector2i(9,6): return
		carry=make_piece(p,1)
	elif grid.get(p,0)>0:
		pick=p
		carry=pawn_nodes[p]
		for x in width:
			for y in height:
				var q=Vector2i(x,y)
				if legal(p,q): solid(models,coord(q)+Vector3.UP*.008,Vector3(.076,.013,.076),"58f4de",1)

func drop(pos):
	if not carry: return
	var p=point(pos)
	if valid(p): play(p)
	cancel_hold()
	if side<0: thinking=.72

func bot():
	if kind==2:
		bot_from=Vector3(1.13,1.04,-.62)
		var choices=[]
		for x in width:
			for y in height:
				var p=Vector2i(x,y)
				if not grid.has(p): choices.append(p)
		choices.shuffle()
		for p in choices:
			play(p)
			if side==1: break
		if side==-1: pass_go()
	else:
		var best=-1.
		var move=[]
		for a in grid.keys():
			if grid[a]>=0: continue
			for x in width:
				for y in height:
					var b=Vector2i(x,y)
					if not legal(a,b): continue
					var score=randf()+[0,1,3,3,5,8,0,4][absi(grid.get(b,0))]
					if score>best:
						best=score
						move=[a,b]
		if move.size():
			bot_from=coord(move[0])
			pick=move[0]
			play(move[1])
	robot_time=.68

func advance(dt,pos):
	if dirty: rebuild()
	if not finished and side<0:
		thinking-=dt
		if thinking<=0: bot()
	robot_time=maxf(0.,robot_time-dt)
	if dirty: rebuild()
	var t=1.-robot_time/.68
	var rest=Vector3(-.4,1.04,-1.1)
	if robot_time>0. and pawn_nodes.has(last):
		var w=clampf((t-.18)/.57,0.,1.)
		var pt=bot_from.lerp(coord(last),w)+Vector3.UP*.26*sin(w*PI)
		pawn_nodes[last].position=pt
		robot_arm.position=rest.lerp(pt+Vector3.UP*.22,clampf(minf(t/.18,(1.-t)/.25),0.,1.))
	else:
		robot_arm.position=rest
		if pawn_nodes.has(last) and pawn_nodes[last]!=carry: pawn_nodes[last].position=coord(last)
	var base=Vector3(-.38,1.12,-1.37)
	actuator.position=base.lerp(robot_arm.position,.5)
	actuator.scale.z=robot_arm.position.distance_to(base)
	actuator.look_at(robot_arm.position)
	var cell=point(pos)
	palm.visible=valid(cell) or carry!=null or (kind==2 and cell==Vector2i(9,6))
	palm.position=pointer3+Vector3.UP*(.29 if carry else .17)
	if carry: carry.position=pointer3+Vector3.UP*.24
