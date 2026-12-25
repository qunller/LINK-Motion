extends Node3D


var hall := Node3D.new()
var room: Node3D
var rng := RandomNumberGenerator.new()
var lights := []
var gates := []
var materials := {}
const NEON = [Color("13868e"),Color("a54429")]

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

	add_child(hall)

	room = hall
	arena()
	hall.hide()

func arena():
	box(0,-.12,-8.,30,.22,28,"060812")
	box(0,3,-12,26,10,.14,"080a1c")
	for i in 2:
		var s := i*2-1
		var c: Color = NEON[i]
		box(.43*s,0,-5.,.84,.02,11.3,"0b1020")
		for x in [.015,.87,3.25]:
			block(Vector3(x*s,.014,-5),Vector3(.023,.016,11.5),c,2)
		for x in [.76,1.48]:
			block(Vector3(x*s,1.10,-5),Vector3(.024,.024,11.3),c,2)
		for j in 26:
			block(Vector3(1.12*s,1.10,-j*.42),Vector3(.66,.014,.024),c,2)
			box(.43*s,.012,-j*.42,.84,.006,.016,"282d42")
		for j in 6:
			var z := -3.-1.54*j
			var x: float = (3.22+.13*j)*s
			box(x,1.9,z,.24,4.1,.25,"171830")
			block(Vector3(x-.13*s,1.9,z+.13),Vector3(.043,4.1,.04),c,2)
			block(Vector3(x*.67,4.7,z),Vector3(3.35,.063,.04),c,2).rotation.z = -.56*s
		for j in 2:
			var x: float = s*(2.24+j*1.04)
			var z := -4.8-j*1.4
			box(x,1.37,z,1.04,2.75,.94,"161a2d")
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
		lamp(s*1.9,1.05,-1.45,"29aaff" if i==0 else "ff3879",1.25,3.)
	for j in 100:
		box(rng.randf_range(-6,6),rng.randf_range(.3,6),-10,.024,.024,.024,"91b7ff",2)

	# Segmented neon halo framing the vanishing point.
	for j in 48:
		if j%12 in [0,1]: continue
		var angle:=TAU*j/48.
		var radial:=Vector3(cos(angle),sin(angle),0)
		var center:=Vector3(0,2.7,-10.6)
		var tint:Color=NEON[0 if radial.x<0 else 1]
		var tile=block(center+radial*2.08,Vector3(.048,.225,.06),tint,2)
		tile.rotation.z=angle
		var ray=block(center+radial*2.36,Vector3(.23,.035,.05),tint,2)
		ray.rotation.z=angle
		gates.append(ray)

func animate(t,bpm=128):
	if not hall.visible:
		return
	var beat:float=t*bpm/60.
	var pulse:=exp(-5.*fposmod(beat,1.))
	for i in gates.size():
		gates[i].scale.x=.55+pulse*1.25+.4*sin(beat*PI+i*.5)
	for i in lights.size():
		var h := .32+pulse*.48+1.7*absf(sin(i*.63+t*3.))*absf(cos(t*2.+i*.22))
		lights[i].scale.y = h
		lights[i].position.y = h*.5
