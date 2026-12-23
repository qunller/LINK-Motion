extends Node3D

var items := []
var pieces := []
var sounds := []
var broken := 0
var refill := 0.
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
	for i in 9:
		for j in 7:
			shape(self,Vector3(i-4,-.052,j-4),Vector3(.993,.1,.993),["555657","535253","60605d"][noise.randi_range(0,2)])
	shape(self,Vector3(0,2,-3.65),Vector3(10,4,.2),"454b50")
	for i in range(-4,5):
		shape(self,Vector3(i,1.85,-3.48),Vector3(.1,3.8,.15),"2e3235")
		for j in 3:
			shape(self,Vector3(i+.5,1.4+.55*j,-3.49),Vector3(.88,.5,.04),"7badaf" if (i+j)%4 else "273345",3)
	for side in [-1,1]:
		var s: float = side
		shape(self,Vector3(s*3.45,1.6,-1.65),Vector3(.13,4,5),"394249")
		for x in [1.54,3.08]:
			shape(self,Vector3(s*x,1.79,-3.1),Vector3(.23,3.64,.23),"834435")
			for y in 6:
				shape(self,Vector3(s*x,.16+y*.196,-2.97),Vector3(.22,.10,.026),"e8aa38").rotation.z = -.37
		for z in [-1.7,-.87,-.04]:
			shape(self,Vector3(s*2.64,.53,z),Vector3(.77,1.06,.77),"954332",1)
			for y in [.16,.85,1.05]:
				shape(self,Vector3(s*2.64,y,z),Vector3(.8,.063,.8),"333c40",1)
		for j in 9:
			shape(self,Vector3(s*1.97,.006,j*.33-2.5),Vector3(.226,.01,.13),"ffb333").rotation.y = -.57
		var lamp := OmniLight3D.new()
		lamp.position = Vector3(2.1*s,1.88,-2.32)
		lamp.light_color = Color("ff8738" if s<0 else "69ddff")
		lamp.omni_range = 4.
		lamp.light_energy = 2.25
		add_child(lamp)
	for j in 2:
		shape(self,Vector3(0,2.53+j*.21,-2.95),Vector3(.185,7.5,.185),"884832",1).rotation.z = PI/2
	shape(self,Vector3(0,1.3,-3.04),Vector3(2.77,2.6,.25),"232c31")
	for j in 13:
		shape(self,Vector3(0,.1+j*.17,-2.9),Vector3(2.64,.151,.07),"39474b")
	var stencil := Label3D.new()
	stencil.text = "BAY   03"
	stencil.font_size = 116
	stencil.outline_size = 0
	stencil.modulate = Color("ffd27d")
	stencil.position = Vector3(0,1.64,-2.82)
	add_child(stencil)
	for x in [-1.58,1.58]:
		shape(self,Vector3(x,.385,-1.31),Vector3(.12,.77,.57),"2b3238")
	shape(self,Vector3(0,.758,-1.31),Vector3(3.72,.105,.79),"86634c")
	shape(self,Vector3(0,.715,-.91),Vector3(3.76,.139,.06),"363c3c")
	for i in 21:
		shape(self,Vector3(i*.177-1.76,.714,-.873),Vector3(.078,.13,.012),"eaa434").rotation.z = -.47
	for i in 9:
		create_prop([0,1,0,2,3,0,1,0,2][i],[-1.69,-1.39,-1.09,-.73,-.10,.43,.77,1.1,1.49][i],-1.24 if i%2 else -1.35)

func create_prop(kind,x,z):
	var base := Node3D.new()
	add_child(base)
	base.position = Vector3(x,.816,z)
	var c: String = ["46ddb1","ff8147","eadac1","373747"][kind]
	var extent: Vector3 = [Vector3(.18,.51,.18),Vector3(.29,.39,.29),Vector3(.37,.66,.31),Vector3(.66,.57,.41)][kind]
	items.append({"node":base,"type":kind,"color":Color(c),"bounds":AABB(base.position-Vector3(extent.x,0,extent.z)*.5,extent).grow(.052)})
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
			for y in [.248,.40]:
				shape(base,Vector3(.256,y,.216),Vector3(.072,.072,.054),"cec1ae",2)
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
	var best := INF
	var found
	for item in items:
		if not item.node.visible:
			continue
		var point = item.bounds.intersects_segment(p,q)
		if point!=null and p.distance_squared_to(point)<best:
			best = p.distance_squared_to(point)
			found = item
	if found==null:
		return false
	found.node.hide()
	broken += 1
	if fx.volume>0.:
		var player := AudioStreamPlayer3D.new()
		add_child(player)
		player.position = found.node.position
		player.unit_size = 5.
		player.stream = sounds[found.type]
		player.pitch_scale = randf_range(.91,1.12)
		player.volume_db = linear_to_db(fx.volume)-3.
		player.finished.connect(player.queue_free)
		player.play()
	for i in (30 if fx.enabled else 9):
		var dir := Vector3(randf_range(-1.,1.),randf_range(.05,1.4),randf_range(-1.,1.))
		var pos: Vector3 = found.bounds.get_center()+dir*.11
		var color: Color = found.color.lightened(randf_range(0.,.32))
		if found.type==3 and i%3==0:
			color = Color("57e9ff")
		var size := randf_range(.034,.116)
		var shard = shape(self,pos,Vector3(size*.74,size,.026),color)
		pieces.append([shard,dir*2.2+velocity.limit_length(5.)*.53,dir*10.,2.8])
	if broken==items.size():
		refill = 1.8
	return true

func reset():
	for item in items:
		item.node.show()
	for p in pieces:
		p[0].queue_free()
	pieces.clear()
	broken = 0
	refill = 0.

func advance(dt):
	if refill>0:
		refill -= dt
		if refill<=0:
			reset()
	for i in range(pieces.size()-1,-1,-1):
		var p = pieces[i]
		p[3] -= dt
		if p[3]<=0:
			p[0].queue_free()
			pieces.remove_at(i)
			continue
		p[1].y -= 9.8*dt
		var obj = p[0]
		var old_y: float = obj.position.y
		obj.position += p[1]*dt
		obj.rotation += p[2]*dt
		var floor_y := .04
		if old_y>=.849 and absf(obj.position.z+1.31)<.4 and absf(obj.position.x)<1.85:
			floor_y = .85
		if obj.position.y<floor_y:
			obj.position.y = floor_y
			p[1].y = absf(p[1].y)*.4
			p[1] *= .72
			p[2] *= .6
		if p[3]<.4:
			obj.scale *= exp(-8.*dt)
