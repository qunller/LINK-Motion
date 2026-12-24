extends Node3D

var items := []
var pieces := []
var sounds := []
var broken := 0
var heading := 0
var goal := 0.
var sectors := []
var turning := false
var noise := RandomNumberGenerator.new()

func shape(owner,pos,size,color,kind=0):
	var obj := MeshInstance3D.new()
	var mesh
	match kind:
		1:
			mesh = CylinderMesh.new()
			mesh.radial_segments = 12
		2: mesh = SphereMesh.new()
		_: mesh = BoxMesh.new()
	obj.mesh = mesh
	obj.scale = size*Vector3(1,.5 if kind==1 else 1.,1)
	obj.position = pos
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color)
	mat.roughness = .47
	if kind==3:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	obj.material_override = mat
	owner.add_child(obj)
	return obj

func _ready():
	noise.seed = 331
	for i in 4:
		sounds.append(crash(i))
	shape(self,Vector3(0,-.08,0),Vector3(10,.15,10),"424952")
	for k in 4:
		var sector := Node3D.new()
		add_child(sector)
		sector.rotation.y = -k*PI/2
		sectors.append(sector)
		var shade: String = ["a75539","206995","736090","387060"][k]
		shape(sector,Vector3(0,1.62,-3.82),Vector3(7.64,3.6,.23),"343945")
		for column in 13:
			var x := (column-6)*.57
			shape(sector,Vector3(x,1.3,-3.63),Vector3(.52,2.57,.14),shade)
			for row in 2:
				shape(sector,Vector3(x,2.38+.44*row,-3.53),Vector3(.49,.38,.08),"88afbf" if (row+column+k)%5!=0 else "243040",3)
		for side in [-1,1]:
			var x: float = 1.65*side
			shape(sector,Vector3(x,1.7,-3.21),Vector3(.23,3.4,.28),"212936")
			for stripe in 7:
				shape(sector,Vector3(x,.26+.22*stripe,-3.04),Vector3(.24,.105,.04),"ffaf37",3).rotation.z = -.37
			shape(sector,Vector3(x,2.48,-3.12),Vector3(.7,.09,.42),"ffe9a3",3)
			var lamp := OmniLight3D.new()
			lamp.position = Vector3(x,2.22,-2.67)
			lamp.light_color = Color(shade).lightened(.45)
			lamp.light_energy = 1.6
			lamp.omni_range = 3.6
			sector.add_child(lamp)
		for j in 7:
			shape(sector,Vector3(0,.15+.25*j,-3.3),Vector3(2.87,.23,.14),"222b36")
		var signpost := Label3D.new()
		signpost.text = ["01   FOUNDRY","02   PRESS","03   DEPOT","04   MILL"][k]
		signpost.font_size = 84
		signpost.pixel_size = .0044
		signpost.position = Vector3(0,1.92,-3.01)
		signpost.modulate = Color("ffe099")
		sector.add_child(signpost)
		for i in 6:
			var angle := -.68+i*.272
			for j in 2:
				var kind := (i+2*j+k)%4
				create_prop(kind,sin(angle)*1.48,-cos(angle)*1.48,sector,.47+.68*j)
		for i in 17:
			shape(sector,Vector3((i-8)*.21,.006,-1.94),Vector3(.10,.01,.19),"ffb739").rotation.y = -.56
	update_view()

func turn(dir):
	heading = posmod(heading+dir,4)
	goal += dir*PI/2
	turning = true

func update_view():
	for k in 4:
		sectors[k].visible = cos(rotation.y-k*PI/2)>-.08

func create_prop(kind,x,z,sector,y):
	var base := Node3D.new()
	sector.add_child(base)
	base.position = Vector3(x,y,z)
	if kind==3: base.scale=Vector3.ONE*.72
	var c: String = ["46ddb1","ff8147","eadac1","373747"][kind]
	var extent: Vector3 = [Vector3(.18,.51,.18),Vector3(.29,.39,.29),Vector3(.37,.66,.31),Vector3(.66,.57,.41)][kind]
	if kind==3: extent*=.72
	items.append({"size":base.scale.x,"cool":0.,"node":base,"type":kind,"color":Color(c),"bounds":AABB(base.position-Vector3(extent.x,0,extent.z)*.5,extent).grow(.052)})
	match kind:
		0:
			shape(base,Vector3(0,.155,0),Vector3(.166,.31,.166),c,1)
			shape(base,Vector3(0,.31,0),Vector3(.164,.112,.164),c,2)
			shape(base,Vector3(0,.405,0),Vector3(.071,.181,.071),c,1)
			shape(base,Vector3(0,.5,0),Vector3(.085,.035,.085),"efac3e",1)
			shape(base,Vector3(0,.16,0),Vector3(.17,.117,.17),"fff4c4",1)
		1:
			shape(base,Vector3(0,.174,0),Vector3(.30,.355,.3),c,2)
			shape(base,Vector3(0,.33,0),Vector3(.19,.083,.19),c,1)
			shape(base,Vector3(0,.384,0),Vector3(.23,.043,.23),"ffc796",1)
			shape(base,Vector3(0,.408,0),Vector3(.14,.008,.14),"502223",1)
		2:
			shape(base,Vector3(0,.051,0),Vector3(.32,.102,.28),"93867a")
			shape(base,Vector3(0,.198,0),Vector3(.22,.24,.2),c,1)
			shape(base,Vector3(0,.297,0),Vector3(.394,.243,.24),c,2)
			shape(base,Vector3(0,.474,0),Vector3(.245,.323,.252),c,2)
			shape(base,Vector3(0,.47,.128),Vector3(.045,.08,.045),c)
			shape(base,Vector3(0,.593,-.034),Vector3(.27,.163,.27),"c8bdac",2)
		3:
			shape(base,Vector3(0,.28,0),Vector3(.66,.53,.41),c)
			shape(base,Vector3(-.053,.28,.211),Vector3(.49,.393,.042),"181c24")
			for j in 7:
				shape(base,Vector3(j*.062-.243,.28,.236),Vector3(.063,.33,.016),["eeeecc","ffd64c","33d9c2","52d658","ee45ae","fa5644","455ac5"][j],3)
			for dial in [.248,.40]:
				shape(base,Vector3(.256,dial,.216),Vector3(.072,.072,.054),"cec1ae",2)
			for sign_x in [-1,1]:
				shape(base,Vector3(.1*sign_x,.66,0),Vector3(.016,.34,.016),"909690").rotation.z = -.61*sign_x

func crash(kind):
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = 24000
	var buf := PackedByteArray()
	buf.resize(33600)
	var pitch: float = [2210,819,183,396][kind]
	for i in 16800:
		var t := i/24000.
		var wave := sin(TAU*pitch*t)*.45*exp(-12.*t)
		var rand_sample := noise.randf_range(-1.,1.)
		wave += rand_sample*.62*exp(-22*t)+sin(490.*t)*.45*exp(-33*t)
		for j in 5:
			var b := t-.047*j
			if b>=0:
				wave += (rand_sample*.17+.22*sin(TAU*pitch*(1.1+.23*j)*b))*exp(-24.*b)
		buf.encode_s16(i*2,int(clampf(wave,-1.,1.)*26000))
	wav.data = buf
	return wav

func strike(p,q,velocity,fx):
	if turning:
		return false
	var target: Node3D
	var best := INF
	var found
	for item in items:
		var sector = item.node.get_parent()
		if not item.node.visible or not sector.visible: continue
		var local_p: Vector3 = sector.to_local(p)
		var point = item.bounds.intersects_segment(local_p,sector.to_local(q))
		if point!=null and local_p.distance_squared_to(point)<best:
			target=sector
			best = local_p.distance_squared_to(point)
			found = item
	if found==null:
		return false
	found.node.hide()
	found.cool = .24
	broken += 1
	if fx.volume>0.:
		var player := AudioStreamPlayer3D.new()
		add_child(player)
		player.global_position = target.to_global(found.node.position)
		player.unit_size = 5.
		player.stream = sounds[found.type]
		player.pitch_scale = randf_range(.91,1.12)
		player.volume_db = linear_to_db(fx.volume)-3.
		player.finished.connect(player.queue_free)
		player.play()
	for i in (30 if fx.enabled else 9):
		var dir := Vector3(randf_range(-1.,1.),randf_range(.05,1.4),randf_range(-1.,1.))
		var pos: Vector3 = to_local(target.to_global(found.bounds.get_center()+dir*.11))
		var color: Color = found.color.lightened(randf_range(0.,.32))
		if found.type==3 and i%3==0:
			color = Color("57e9ff")
		var size := randf_range(.034,.116)
		var shard = shape(self,pos,Vector3(size*.74,size,.026),color)
		pieces.append([shard,dir*2.2+(global_basis.inverse()*velocity).limit_length(5.)*.53,dir*10.,2.8])
	return true

func reset():
	for item in items:
		item.node.show()
		item.cool = 0.
		item.node.scale = Vector3.ONE*item.size
	for p in pieces:
		p[0].queue_free()
	pieces.clear()
	broken = 0

func advance(dt):
	if turning:
		rotation.y = move_toward(rotation.y,goal,dt*5.8)
		turning = absf(rotation.y-goal)>.001
		update_view()
	for item in items:
		if item.cool>0:
			item.cool -= dt
			if item.cool<=0:
				item.node.scale = Vector3.ONE*.22
				item.node.show()
		elif item.node.scale.x<item.size:
			item.node.scale = Vector3.ONE*minf(item.size,item.node.scale.x+dt*6.)
	for i in range(pieces.size()-1,-1,-1):
		var p = pieces[i]
		p[3] -= dt
		if p[3]<=0:
			p[0].queue_free()
			pieces.remove_at(i)
			continue
		p[1].y -= 9.8*dt
		var obj = p[0]

		obj.position += p[1]*dt
		obj.rotation += p[2]*dt
		var floor_y := .04

		if obj.position.y<floor_y:
			obj.position.y = floor_y
			p[1].y = absf(p[1].y)*.4
			p[1] *= .72
			p[2] *= .6
		if p[3]<.4:
			obj.scale *= exp(-8.*dt)
