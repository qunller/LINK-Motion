extends Node3D

const COLORS = [Color("39f2dc"),Color("ffa24b")]
const LINE = -1.24
const ARRIVAL = 1.4
const DURATION = 30.0
var music := AudioStreamPlayer.new()
var level := 0
var chart := []
var notes := []
var total := 0
const WINDOW = .21
var fx = preload("res://impact.gd").new()
var combo := 0
var perfect := 0
var impact_point := Vector3.ZERO
var assist := false
const LENGTH = 1.56
var rhythm := false
var mode := 3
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
	add_child(music)
	music.stream = load("res://mods/music/dance.ogg")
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
		weapons.append([null,light_parts,stick])
	for i in 4:
		var cube := Node3D.new()
		add_child(cube)
		cubes.append(cube)
		piece(cube,Vector3(.67,.87,.28),COLORS[i/2]*Color(.56,.56,.56),Vector3.ZERO,true)
		for s in [-1,1]:
			piece(cube,Vector3(.036,.87,.3),COLORS[i/2],Vector3(.32*s,0,0))
			piece(cube,Vector3(.67,.036,.3),COLORS[i/2],Vector3(0,.42*s,0))
			var bar = piece(cube,Vector3(.27,.055,.02),Color.WHITE,Vector3(s*.09,0,.15))
			bar.rotation.z = s*.65
		var side = i==0 or i==3
		var x: float = [-1.12,-.43,.43,1.12][i]
		if side: cube.rotation.z=PI*.5*signf(x)
		cube.scale=Vector3(1.,.84,1.) if side else Vector3(1.21,.89,1.)
		markers.append(piece(self,Vector3(.75 if side else .85,.04,.08),COLORS[i/2],Vector3(x,1.12 if side else .035,LINE)))
		notes.append(-100.)
	set_mode(1 if get_parent().packs.active[1] else 4)

func cancel():
	history.clear()
	for streak in trails:
		streak.hide()
	for blade in blades:
		blade.hide()

func set_mode(index):
	mode = index
	rhythm = index==2
	stage.switch_room(index)
	music.stop()
	stage.reset()
	for weapon in weapons:
		for item in weapon[1]:
			item.visible = rhythm
		weapon[2].visible = index==3
	combo = 0
	perfect = 0
	cancel()
	for line in markers: line.visible = rhythm
	for cube in cubes: cube.hide()
	running = false
	elapsed = 0.
	feedback.clear()
	wave = -1
	score = 0
	chart.clear()
	notes.fill(-100.)
	var pattern := [1,2,0,3,2,1,3,0]
	var beat := 4
	while beat<63:
		var lane: int = pattern[chart.size()%pattern.size()]
		chart.append([beat*60./128.,lane])
		if level==2 and beat%16==12:
			chart.append([beat*60./128.,3-lane])
		beat += [6,4,3][level]
	total = chart.size()

func restart():
	if mode==3:
		stage.factory.reset()
	elif rhythm:
		set_mode(2)
		running = true
		music.volume_db = linear_to_db(fx.volume*.64)
		music.play()
		tick(0.)

func lane_z(lag):
	return LINE+lag*2.+minf(lag,0.)**3*2.4

func tick(dt):
	if not running: return
	elapsed = minf(DURATION,elapsed+dt)
	if music.playing and dt>0 and dt<.1:
		var at := music.get_playback_position()+AudioServer.get_time_since_last_mix()-AudioServer.get_output_latency()
		if at>0: elapsed = maxf(elapsed-dt,at)
	if elapsed>=DURATION:
		running = false
		music.stop()
		feedback.clear()
		for cube in cubes: cube.hide()
		return
	while wave+1<chart.size() and chart[wave+1][0]-ARRIVAL<=elapsed:
		wave+=1
		var lane = chart[wave][1]
		notes[lane] = chart[wave][0]
		cubes[lane].show()
	for i in 4:
		var cube = cubes[i]
		if not cube.visible: continue
		var lag: float = elapsed-notes[i]
		cube.position = Vector3(markers[i].position.x,1.48 if i in [0,3] else .74,lane_z(lag))
		var fade := clampf((lag-WINDOW)/.30,0.,1.)
		if fade>=1.:
			combo = 0
			cube.hide()
		for mesh in cube.get_children():
			var mat = mesh.material_override
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if fade>0 else BaseMaterial3D.TRANSPARENCY_DISABLED
			mat.albedo_color.a = 1.-fade
	while feedback.size() and elapsed-feedback[0].time>.55: feedback.pop_front()

func follow(now):
	if mode not in [2,3] or (mode==3 and stage.factory.turning):
		cancel()
		return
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
			if not running: return
			for cube in cubes:
				if not cube.visible: continue
				var lag: float = elapsed-notes[cubes.find(cube)]-(1.-f)*dt*.001
				if absf(lag)>WINDOW: continue
				var pos: Vector3 = cube.position
				pos.z = lane_z(lag)
				var half := Vector3(.43,.36,.25) if pos.y>1. else Vector3(.45,.415,.25)
				var bounds := AABB(pos-half,half*2.)
				if cube.visible and bounds.intersects_segment(p,q)!=null:
					cube.hide()
					score += 1
					var exact := absf(lag)<=.135
					combo += 1
					if exact:
						perfect += 1
					feedback.append({"time":elapsed,"pos":pos,"grade":"Perfect" if exact else "Good"})
					fx.burst(pos,COLORS[cubes.find(cube)/2],exact,i)
					entry.cool = now+180
					entry.armed = false
					return
		elif mode==3:
			if stage.factory.strike(p,q,(b-old.b)*1000./dt,fx):
				smashed += 1
				entry.cool = now+65
				if smashed>=3:
					return
