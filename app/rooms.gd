extends Node3D

var lodge := Node3D.new()
var hall := Node3D.new()
var room: Node3D
var rng := RandomNumberGenerator.new()
var lights := []
var materials := {}
const NEON = [Color("18e6ea"),Color("ff764c")]

func block(pos, size, color, kind=0):
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	var key := str(color,kind)
	if not materials.has(key):
		if kind==1:
			var wood := ShaderMaterial.new()
			wood.shader = preload("res://oak.gdshader")
			wood.set_shader_parameter("tint",color)
			wood.set_shader_parameter("variant",rng.randf()*100.)
			materials[key] = wood
		else:
			var mat := StandardMaterial3D.new()
			mat.albedo_color = color
			if kind==2:
				mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			materials[key] = mat
	node.material_override = materials[key]
	node.position = pos
	room.add_child(node)
	return node

func box(x,y,z,w,h,d,hex,kind=0):
	return block(Vector3(x,y,z),Vector3(w,h,d),Color(hex),kind)

func lamp(x,y,z,c,power,radius):
	var light := OmniLight3D.new()
	light.position = Vector3(x,y,z)
	light.light_color = Color(c)
	light.light_energy = power
	light.omni_range = radius
	room.add_child(light)

func _ready():
	rng.seed = 632
	add_child(lodge)
	add_child(hall)
	room = lodge
	cabin()
	room = hall
	arena()
	hall.hide()

func cabin():
	var oak := ["b57647","c48750","ae6941","b97543","bb7e4a"]
	for row in 21:
		for col in 6:
			box(-4.5+col*1.82+(row%2)*.91,-.066,-3.32+row*.32,1.816,.13,.317,oak[rng.randi_range(0,4)],1)
	for i in 13:
		box(0,.14+i*.28,-3.55,8.8,.276,.18,oak[i%5],1)
	box(0,.14,-3.37,8,.28,.22,"5e3024",1)
	for i in [-1,1]:
		box(i*3.85,1.72,-.3,.23,3.5,6.5,"8c5031",1)
		box(i*1.98,3.57,-1.6,4.28,.2,3.88,"663427",1).rotation.z = -i*.27
		for z in [-3.14,-2.3,-1.46]:
			box(i*1.98,3.4,z,4.28,.18,.24,"44272a",1).rotation.z = -i*.27
		for x in [.72,2.68,3.65]:
			box(x*i,1.75,-3.33,.23,3.5,.26,"603725",1)
			box(x*i,.26,-3.29,.34,.52,.37,"482b28",1)
		var cx: float = i*1.72
		box(cx,1.64,-3.39,1.63,1.86,.06,"a2dffa",2)
		for j in 8:
			var px: float = cx-.70+j*.2
			var h := .41+.25*cos(j*1.2)
			box(px,.70+h*.5,-3.34,.2,h,.018,"518a88",2)
			if j%3==0:
				box(px,1.22,-3.31,.16,.8,.03,"36675d",2)
				box(px,1.22,-3.30,.36,.47,.03,"36675d",2)
		for j in [-1,0,1]:
			box(cx+.81*j,1.65,-3.25,.075 if j==0 else .128,1.98,.1,"533127",1)
			box(cx,1.65+.91*j,-3.24,1.76,.084,.11,"64372a",1)
		box(cx,.68,-3.2,1.98,.14,.37,"794027",1)
		var lx: float = i*2.74
		box(lx,2.2,-3.,.065,1.9,.065,"392635")
		box(lx,1.29,-3.,.27,.38,.27,"ffdd76",2)
		for y in [1.06,1.52]:
			box(lx,y,-3.,.39,.095,.39,"472835")
		lamp(lx,1.27,-2.74,"ffac48",2.2,2.2)
		for j in 3:
			var x: float = i*(2.76+.59*(j%2))
			var y := .315+.62*floorf(j/2.)
			box(x,y,-2.13,.585,.605,.62,"965632",1)
			for s in [-1,1]:
				box(x,y+.241*s,-1.8,.58,.074,.048,"55372a",1)
				box(x+.238*s,y,-1.80,.075,.55,.051,"613828",1)
			box(x,y,-1.78,.061,.62,.05,"b87e49",1).rotation.z = .78
	box(0,2.75,-3.23,8.4,.25,.33,"4b2924",1)
	box(0,1.83,-3.18,1.,1.78,.055,"862c32")
	for s in [-1,1]:
		box(.431*s,1.83,-3.14,.035,1.76,.04,"ffb552")
		box(0,1.85,-3.07,.076,.93,.045,"ffd180").rotation.z = .65*s
		box(0,1.03,-3.12,.62,.62,.045,"862c32").rotation.z = PI/4
	box(0,.006,-.92,2.52,.012,3.81,"8c3433")
	for s in [-1,1]:
		for d in [1.12,1.19]:
			box(s*d,.015,-.92,.029,.006,3.78,"efb563")
		for j in 14:
			box(s*1.026,.016,-2.65+j*.26,.079,.006,.079,"c68b53").rotation.y = PI/4
	for z in [-2.71,.86]:
		box(0,.016,z,2.34,.006,.03,"fbc169")
	lamp(-1.75,2.5,-2.85,"ffdfaa",1.3,4.)

func arena():
	box(0,-.12,-8.,30,.22,28,"060812")
	box(0,3,-12,26,10,.14,"080a1c")
	for i in 2:
		var s := i*2-1
		var c: Color = NEON[i]
		box(.65*s,0,-5.,1.11,.02,11.3,"15192f")
		for x in [.09,1.2,1.42,3.25]:
			block(Vector3(x*s,.014,-5),Vector3(.023,.016,11.5),c,2)
		for j in 26:
			block(Vector3(1.325*s,.025,-j*.42),Vector3(.11,.012,.064),c,2)
			box(.65*s,.012,-j*.42,1.1,.006,.016,"414261")
		for j in 6:
			var z := -3.-1.54*j
			var x: float = (3.22+.13*j)*s
			box(x,1.9,z,.24,4.1,.25,"242344")
			block(Vector3(x-.13*s,1.9,z+.13),Vector3(.043,4.1,.04),c,2)
			block(Vector3(x*.67,4.7,z),Vector3(3.35,.063,.04),c,2).rotation.z = -.56*s
		for j in 2:
			var x: float = s*(2.24+j*1.04)
			var z := -4.8-j*1.4
			box(x,1.37,z,1.04,2.75,.94,"202338")
			box(x,1.37,z+.48,.94,2.63,.07,"0b0b18")
			for y in [.62,1.62,2.32]:
				var r := .4 if y<2 else .192
				for k in 4:
					var disc := MeshInstance3D.new()
					var mesh := CylinderMesh.new()
					mesh.height = .042
					mesh.top_radius = r*[1.,.9,.82,.36][k]
					mesh.bottom_radius = mesh.top_radius
					disc.mesh = mesh
					var mat := StandardMaterial3D.new()
					mat.albedo_color = [Color("292942"),c,Color("121428"),Color("414467")][k]
					mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
					disc.material_override = mat
					room.add_child(disc)
					disc.position = Vector3(x,y,z+.54+.042*k)
					disc.rotation.x = PI/2
		for j in 18:
			var led = block(Vector3(s*(.12+j*.175),.5,-9.),Vector3(.122,1,.14),c,2)
			lights.append(led)
		lamp(s*1.9,1.05,-1.45,"29aaff" if i==0 else "ff3879",2.,3.)
	for j in 100:
		box(rng.randf_range(-6,6),rng.randf_range(.3,6),-10,.024,.024,.024,"91b7ff",2)

func animate(t):
	if not hall.visible:
		return
	for i in lights.size():
		var h := .32+1.7*absf(sin(i*.63+t*3.))*absf(cos(t*2.+i*.22))
		lights[i].scale.y = h
		lights[i].position.y = h*.5
