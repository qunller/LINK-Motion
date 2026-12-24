extends Node3D
const NAMES = ["主卧","次卧","厨房","卫浴","入户门"]
const DOORS = [Vector3(-2,0,-.55),Vector3(1.6,0,-.55),Vector3(-2.13,0,1.14),Vector3(2.16,0,1.14),Vector3(0,0,3.64)]
var hinges := []
var opened := [false,false,false,false,false]
var location := -1
var sleep_in := -1
var route := []
var paw := Vector3.ZERO
var bed_spots := [Vector3(-3.17,.61,-2.36),Vector3(3.22,.61,-2.42)]
var handset: MeshInstance3D
var stage
var elapsed := 0.

func block(x,y,z,w,h,d,color,parent=self):
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(w,h,d)
	node.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color)
	node.material_override = mat
	node.position = Vector3(x,y,z)
	parent.add_child(node)
	return node

func _ready():
	stage = get_parent()
	handset=block(0,0,0,.125,.024,.232,"111b29")
	block(0,.014,0,.102,.006,.192,"37445b",handset)
	block(0,.019,-.076,.042,.003,.01,"52e7db",handset)
	handset.hide()
	block(0,-.14,0,9.4,.28,7.4,"b17d54")
	for i in 29:
		block(0,.002,-3.5+i*.25,9.29,.018,.243,["d6a372","d39c67","d39f71"][i%3])
	for s in [-1,1]:
		block(4.69*s,.48,0,.13,.96,7.4,"fff0d2")
		block(2.59*s,.35,3.66,4.16,.7,.14,"fae9cb")
		block(s*3.67,.03,2.37,1.90,.05,2.41,"92babc" if s>0 else "ceb98a")
		for r in 4:
			block(s*3.66,.06,1.4+r*.61,1.9,.015,.02,"f9e7da")
	block(0,.67,-3.66,9.4,1.34,.16,"f3e8cf")
	block(.22,.54,-2.1,.14,1.08,3.1,"f5ecd9")
	for x in [-2.73,2.76]:
		block(x,.83,-3.55,2.21,.77,.08,"a0dbe7")
		for xp in [-1.,0.,1.]:
			block(x+xp,.83,-3.49,.048,.8,.06,"ffffff")
		block(x,.43,-3.48,2.3,.07,.16,"faf0da")
	for j in 2:
		var x: float = bed_spots[j].x
		var w := 1.86 if not j else 1.43
		block(x,.21,-2.36,w,.42,2.17,"805742")
		block(x,.47,-2.36,w-.06,.16,2.10,"fff1dc")
		block(x,.56,-2.07,w,.11,1.46,"418d8b" if not j else "cb7859")
		for i in [-1,1]:
			block(x+i*w*.22,.60,-3.11,w*.38,.15,.42,"fff7dc")
		block(x,.63,-2.57,w,.055,.11,"d1d8c3")
		var table_x := x+1.32*(1 if j==0 else -1)
		block(table_x,.26,-3,.56,.52,.63,"9c603a")
		block(table_x,.69,-3,.09,.37,.09,"553e33")
		block(table_x,.88,-3,.34,.24,.34,"ffcc69")
		block(-4.31 if not j else .67,.63,-2.77,.56,1.26,1.24,"b57c50")
	for i in 4:
		var d: Vector3 = DOORS[i]
		var a := -4.65 if i==0 else (.22 if i==1 else (-2.72 if i==2 else 1.42))
		var b := .22 if i==0 else (4.65 if i==1 else (-1.47 if i==2 else 2.72))
		for interval in [[a,d.x-.49],[d.x+.49,b]]:
			block((interval[0]+interval[1])*.5,.425,d.z,interval[1]-interval[0],.85,.1,"f8e8cb")
	for i in 5:
		var hinge := Node3D.new()
		hinge.position = DOORS[i]-Vector3(.48,0,0)
		add_child(hinge)
		hinges.append(hinge)
		block(.48,.49,0,.953,.98,.092,"875034",hinge)
		block(.48,.988,0,.94,.04,.10,"efb659",hinge)
		block(.83,.54,.08,.085,.09,.09,"ffd374",hinge)
	for s in [-1,1]:
		block(s*1.43,.44,2.38,.11,.88,2.49,"f7e4c8")
		block(s*3.67,.42,1.14,1.94,.84,.10,"f7e4c8")
	# Kitchen, cooktop and sink.
	block(-4.18,.41,2.4,.89,.76,2.38,"35605a")
	block(-4.18,.84,2.4,.92,.12,2.38,"faf1dd")
	block(-4.19,.91,1.85,.59,.04,.76,"778e9a")
	block(-4.19,.91,2.91,.68,.04,.90,"272f36")
	for z in [2.7,3.12]:
		block(-4.19,.941,z,.27,.02,.26,"697577")
	block(-1.94,.68,3.1,.71,1.35,.75,"b5c4c6")
	block(-1.94,.96,2.71,.71,.034,.05,"465661")
	# Shower, toilet and vanity.
	block(4,.11,1.88,1.18,.16,1.17,"d5eeeb")
	block(4.42,.95,1.56,.06,1.75,.06,"91b9bc")
	block(4.25,1.72,1.56,.42,.07,.33,"799899")
	block(3.35,.53,1.73,.048,1.05,1.08,"86c7cb")
	block(2.07,.42,3.18,.84,.84,.71,"579091")
	block(2.07,.87,3.18,.87,.12,.75,"fafaf2")
	block(2.07,.94,3.18,.57,.03,.47,"80b0bb")
	block(3.63,.23,3.06,.6,.45,.74,"fffaf3")
	block(3.63,.48,3.39,.62,.96,.22,"edf3f2")
	block(3.63,.456,2.98,.36,.02,.36,"85bfca")
	# Entry, bench, rug, lounge.
	block(0,.025,3.13,1.64,.026,.76,"526a75")
	block(-.99,.31,2.73,.51,.62,1.43,"875a43")
	block(-3.99,.27,.29,.8,.54,1.40,"448c85")
	block(-4.38,.5,.29,.2,1.,1.42,"377572")
	block(-3.12,.34,.29,.44,.13,.86,"844f32")
	block(4.39,.59,.28,.15,1.,1.45,"233443")
	block(4.19,.19,.28,.49,.36,1.6,"956544")
	block(.15,.022,.29,2.36,.02,1.28,"9a5750")

func toggle(i):
	if sleep_in>=0 or route.size(): return
	if i==location and opened[i]:
		route.append(DOORS[i]+Vector3(0,0,.7 if i<2 else -.7))
		location = -1
	opened[i] = not opened[i]
	if opened[i]:
		walk(i)

func walk(i):
	if location>=0 and location!=i:
		route.append(DOORS[location]+Vector3(0,0,.7 if location<2 else -.7))
	if i<0:
		route.append(Vector3.ZERO)
	if i>=0:
		var d: Vector3 = DOORS[i]
		var dz := Vector3(0,0,.73 if i<2 else -.73)
		if i==4:
			route.append(Vector3(0,0,.34))
			route.append(Vector3(0,0,2.83))
		else:
			if location==4: route.append(Vector3(0,0,.34))
			route.append(d+dz)
			route.append(d-dz)
	location = i

func bed(i):
	if route.size(): return
	if sleep_in>=0:
		sleep_in = -1
		paw = DOORS[location]+Vector3(0,0,-.73)
		return
	opened[i] = true
	walk(i)
	route.append(bed_spots[i])
	sleep_in = i

func advance(dt):
	for i in 5:
		hinges[i].rotation.y = move_toward(hinges[i].rotation.y,(-1. if i>=2 else 1.)*1.52 if opened[i] else 0.,dt*4.)
	elapsed += dt
	var moving := not route.is_empty()
	if moving:
		paw = paw.move_toward(route[0],dt*4.)
		if paw.distance_to(route[0])<.01: route.pop_front()
	var lying := sleep_in>=0 and route.is_empty()
	if not lying and not moving and paw.y>.1:
		paw = DOORS[location]+Vector3(0,0,-.73)
	var person = stage.avatar
	var tilt := Basis(Vector3.RIGHT,-PI*.5)*Basis(Vector3.UP,PI)
	person.quaternion=person.quaternion.slerp(tilt.get_rotation_quaternion() if lying else Quaternion.IDENTITY,minf(1.,dt*10))
	handset.visible=lying and person.rig!=null
	if lying:
		person.sync({12:Vector3.ZERO,14:Vector3(.15,-.22,-.16),16:Vector3(-.05,-.06,-.41)},paw+Vector3(0,.22,.89),0.)
		if person.hands.has(1):
			handset.global_position=person.hands[1]+Vector3(.04,.025,-.05)
			handset.rotation.x=.47
	else:
		person.sync({},paw,0.)
	person.position = paw+Vector3(0,.22,.89) if lying else paw+Vector3.UP*(.04*abs(sin(elapsed*9)) if moving else .0)
