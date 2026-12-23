extends Node3D

const COLORS = [Color("39f2dc"),Color("ffa24b")]
const LINE = -1.24
const ARRIVAL = 1.4
const WINDOW = .21
var fx = preload("res://impact.gd").new()
var combo := 0
var perfect := 0
var impact_point := Vector3.ZERO
var assist := false
const LENGTH = 1.56
var hp := {"头部":100,"躯干":100,"左臂":100,"右臂":100,"左腿":100,"右腿":100}
var hit := ""
var last_hit := -1000
var rhythm := false
var mode := 1
var weapons := []
var elapsed := 0.
var running := false
var score := 0
var wave := -1
var blades := []
var trails := []
var cubes := []
var markers := []
var history := {}
var feedback := []
var stage

func piece(parent, size, color, at, lit=false):
	var obj := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	obj.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color*(.27 if lit else 1.)
	if not lit:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	obj.material_override = mat
	parent.add_child(obj)
	obj.position = at
	return obj

func setup(world):
	stage = world
	add_child(fx)
	for i in 2:
		var blade := Node3D.new()
		add_child(blade)
		blades.append(blade)
		var streak := MeshInstance3D.new()
		streak.mesh = ImmediateMesh.new()
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		material.vertex_color_use_as_albedo = true
		streak.material_override = material
		streak.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(streak)
		trails.append(streak)
		piece(blade,Vector3(.061,.23,.061),Color("243351"),Vector3.ZERO)
		piece(blade,Vector3(.21,.041,.07),COLORS[i],Vector3.UP*.11)
		piece(blade,Vector3(.057,LENGTH-.12,.057),COLORS[i],Vector3.UP*(LENGTH+.12)*.5)
		piece(blade,Vector3(.026,LENGTH-.12,.065),Color.WHITE,Vector3.UP*(LENGTH+.12)*.5)
		var light_parts = blade.get_children()
		var sword := Node3D.new()
		blade.add_child(sword)
		piece(sword,Vector3(.052,.30,.052),Color("50241e"),Vector3.ZERO,true)
		piece(sword,Vector3(.31,.046,.075),Color("cb9c46"),Vector3.UP*.14,true)
		piece(sword,Vector3(.092,1.38,.038),Color("60758e"),Vector3.UP*.845,true)
		piece(sword,Vector3(.019,1.38,.042),Color("eefaff"),Vector3(.038,.845,0))
		var stick := Node3D.new()
		blade.add_child(stick)
		for j in 2:
			var bar := MeshInstance3D.new()
			var wood := CylinderMesh.new()
			wood.top_radius = .068 if j==0 else .037
			wood.bottom_radius = .032
			wood.height = 1.37 if j==0 else .36
			bar.mesh = wood
			bar.position.y = .865 if j==0 else 0.
			var wrap := StandardMaterial3D.new()
			wrap.albedo_color = Color("bf7842" if j==0 else "251e24")
			bar.material_override = wrap
			stick.add_child(bar)
		weapons.append([sword,light_parts,stick])
		var cube := Node3D.new()
		add_child(cube)
		cubes.append(cube)
		piece(cube,Vector3(1,1,.28),COLORS[i]*Color(.56,.56,.56),Vector3.ZERO,true)
		for s in [-1,1]:
			piece(cube,Vector3(.036,1,.3),COLORS[i],Vector3(.48*s,0,0))
			piece(cube,Vector3(1,.036,.3),COLORS[i],Vector3(0,.48*s,0))
			var bar = piece(cube,Vector3(.27,.055,.02),Color.WHITE,Vector3(s*.09,0,.15))
			bar.rotation.z = s*.65
		var x := (2*i-1)*.65
		markers.append(piece(self,Vector3(1.26,.016,.055),COLORS[i],Vector3(x,.02,LINE)))
		for s in [-1,1]:
			markers.append(piece(self,Vector3(.019,.012,4.2),COLORS[i]*Color(.45,.45,.45),Vector3(x+.52*s,.015,LINE-1.6)))
		for z in [-.42,.42]:
			markers.append(piece(self,Vector3(1.04,.01,.02),COLORS[i],Vector3(x,.02,LINE+z)))
	set_mode(false)

func cancel():
	history.clear()
	for streak in trails:
		streak.hide()
	for blade in blades:
		blade.hide()

func set_mode(value,smash=false):
	mode = 3 if smash else (2 if value else 1)
	rhythm = value
	stage.switch_room(value,smash)
	for weapon in weapons:
		weapon[0].visible = mode==1
		for item in weapon[1]:
			item.visible = mode==2
		weapon[2].visible = mode==3
	combo = 0
	perfect = 0
	cancel()
	for item in stage.dummy_parts.values():
		item.visible = mode==1
	for line in markers:
		line.visible = value
	for cube in cubes:
		cube.hide()
	running = false
	elapsed = 0.
	feedback.clear()
	wave = -1
	score = 0

func restart():
	set_mode(rhythm,mode==3)
	if mode==3:
		stage.factory.reset()
		return
	if rhythm:
		running = true
		tick(0.)
	else:
		for key in hp:
			hp[key] = 100
		hit = ""
		stage.tint_target(hp,"")

func lane_z(lag):
	return LINE+lag*2.+minf(lag,0.)**3*2.4

func tick(dt):
	if not running:
		return
	elapsed = minf(10.,elapsed+dt)
	if elapsed>=10.:
		running = false
		feedback.clear()
		for cube in cubes:
			cube.hide()
		return
	var index := floori(elapsed/2.)
	var age := elapsed-2.*index
	for i in 2:
		var cube = cubes[i]
		if wave!=index:
			if wave>=0 and cube.visible:
				combo = 0
			cube.show()
		cube.position = Vector3((2*i-1)*.65,1.07,lane_z(age-ARRIVAL))
		var fade := clampf((age-ARRIVAL-WINDOW)/.38,0.,1.)
		for mesh in cube.get_children():
			var mat = mesh.material_override
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if fade>0 else BaseMaterial3D.TRANSPARENCY_DISABLED
			mat.albedo_color.a = 1.-fade
	wave = index
	while feedback.size() and elapsed-feedback[0].time>.55:
		feedback.pop_front()

func follow(now):
	for i in 2:
		trails[i].hide()
		var wrist := i+15
		if not stage.last_body.has_all([wrist,wrist-2]):
			history.erase(i)
			blades[i].hide()
			continue
		var hand: Vector3 = stage.avatar.hands.get(i,stage.parts[wrist].position if stage.parts.has(wrist) else Vector3.ZERO)
		var axis: Vector3 = stage.last_body[wrist]-stage.last_body[wrist-2]
		axis.z = -axis.z
		if axis.length()<.075:
			history.erase(i)
			blades[i].hide()
			continue
		var dir := axis.normalized()
		# Soft assist projects mostly sideways swings slightly toward the target.
		if assist and dir.z<.38:
			dir = (dir+Vector3.FORWARD*.19).normalized()
		var blade = blades[i]
		blade.show()
		blade.transform = Transform3D(Basis(Quaternion(Vector3.UP,dir)),hand)
		step(i,hand+dir*.12,hand+dir*LENGTH,now)

func step(i,a,b,now):
	var old = history.get(i)
	history[i] = {"a":a,"b":b,"time":now,"cool":0,"armed":true,"quiet":0}
	if old==null or now-old.time>210 or now<=old.time:
		return
	var entry = history[i]
	var dt: int = now-old.time
	var travel := maxf(a.distance_to(old.a),b.distance_to(old.b))
	var speed := travel*1000./dt
	if not rhythm and a.distance_to(old.a)<.012 and travel<.09:
		speed = 0.
	entry.cool = old.cool
	entry.quiet = old.quiet+dt if speed<1.05 else 0
	entry.armed = old.armed or entry.quiet>90 or now-old.cool>340
	if speed<1.38 or travel<.043 or not entry.armed or now<entry.cool:
		return
	var before: Vector3 = (old.b-old.a).normalized()
	var after: Vector3 = (b-a).normalized()
	if before.dot(after)<-.89:
		return
	var steps := maxi(1,ceili(travel/.035))
	if fx.enabled and mode!=3:
		var mesh: ImmediateMesh = trails[i].mesh
		mesh.clear_surfaces()
		mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for j in range(steps+1):
			var weight := float(j)/steps
			var base: Vector3 = old.a.lerp(a,weight)
			var direction := before.slerp(after,weight)
			mesh.surface_set_color(Color(COLORS[i],.02))
			mesh.surface_add_vertex(base+direction*.1)
			mesh.surface_set_color(Color(COLORS[i],.52*weight))
			mesh.surface_add_vertex(base+direction*(LENGTH-.12))
		mesh.surface_end()
		trails[i].show()
	var smashed := 0
	for n in range(1,steps+1):
		var f := float(n)/steps
		var p: Vector3 = old.a.lerp(a,f)
		var q: Vector3 = p+before.slerp(after,f)*lerpf(old.a.distance_to(old.b),a.distance_to(b),f)
		if rhythm:
			var lag: float = elapsed-wave*2.-ARRIVAL-(1.-f)*dt*.001
			if not running or absf(lag)>WINDOW:
				continue
			for cube in cubes:
				var pos: Vector3 = cube.position
				pos.z = lane_z(lag)
				var bounds := AABB(pos-Vector3(.53,.53,.18),Vector3(1.06,1.06,.36))
				if cube.visible and bounds.intersects_segment(p,q)!=null:
					cube.hide()
					score += 1
					var exact := absf(lag)<=.135
					combo += 1
					if exact:
						perfect += 1
					feedback.append({"time":elapsed,"pos":pos,"grade":"Perfect" if exact else "Good"})
					fx.burst(pos,COLORS[cubes.find(cube)],exact,i)
					entry.cool = now+180
					entry.armed = false
					return
		elif mode==3:
			if stage.factory.strike(p,q,(b-old.b)*1000./dt,fx):
				smashed += 1
				entry.cool = now+65
				if smashed>=3:
					return
		else:
			var region := contact(p,q)
			if region!="":
				hit = region
				hp[region] = maxi(0,hp[region]-25)
				last_hit = now
				fx.burst(impact_point,Color("ffb337"),false,i)
				entry.cool = now+320
				entry.armed = false
				return

func contact(a,b) -> String:
	var best := INF
	var result := ""
	for region in stage.zones:
		if hp[region]<=0:
			continue
		var line = stage.zones[region]
		for j in range(1,line.size()):
			var p: Vector3 = line[j-1]
			var q: Vector3 = line[j]
			var pair = Geometry3D.get_closest_points_between_segments(a,b,p,q)
			if p==q:
				pair[0] = Geometry3D.get_closest_point_to_segment(p,a,b)
				pair[1] = p
			var dist: float = pair[0].distance_to(pair[1])
			var radius := .235 if region=="头部" else (.22 if region=="躯干" else .133)
			if dist<radius and dist<best:
				result = region
				best = dist
				impact_point = pair[0]
	return result
