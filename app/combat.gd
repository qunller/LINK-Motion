extends Node3D

const COLORS = [Color("39f2dc"),Color("ffa24b")]
const LINE = -1.08
const ARRIVAL = 1.4
const Rhythm = preload("res://mods/music/rhythm.gd")
var rhythm_input = Rhythm.new()
var song := 0
var first := false
var duration := 0.0
var peak := 0
var misses := 0
var pool := {}
var flashes := [0.,0.,0.,0.]
var music := AudioStreamPlayer.new()
var level := 0
var chart := []
var notes := []
var total := 0
const WINDOW = .26
const LATE = .32
var fx = preload("res://impact.gd").new()
var combo := 0
var impact_point := Vector3.ZERO
var assist := false
const STICK_LENGTH = 1.56
const SWORD_LENGTH = 1.12
var rhythm := false
var mode := 3
var weapons := []
var elapsed := 0.
var running := false
var score := 0
var wave := -1
var blades := []
var trails := []
var ribbons := [[],[]]

var markers := []
var history := {}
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
	rhythm_input.load_local(get_parent().root)
	stage = world
	add_child(fx)
	add_child(music)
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
		material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		streak.material_override = material
		streak.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(streak)
		trails.append(streak)
		piece(blade,Vector3(.066,.22,.066),Color("26344c"),Vector3.ZERO)
		for y in [-.1,.075,.116]:
			piece(blade,Vector3(.09,.02,.09),COLORS[i],Vector3.UP*y)
		for width in [.115,.076,.045]:
			var core:bool=width<.05
			var rod=piece(blade,Vector3(width,SWORD_LENGTH-.12,width),Color.WHITE if core else COLORS[i],Vector3.UP*(SWORD_LENGTH+.12)*.5)
			var tube:=CapsuleMesh.new()
			tube.radius=width*.5
			tube.height=SWORD_LENGTH-.12
			rod.mesh=tube
			rod.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if not core:
				var mat=rod.material_override
				mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
				mat.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
				mat.albedo_color=Color(COLORS[i],.24 if width>.1 else .78)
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
		var side = i==0 or i==3
		var x: float = [-1.12,-.43,.43,1.12][i]
		markers.append(piece(self,Vector3(.75 if side else .85,.04,.08),COLORS[i/2],Vector3(x,1.12 if side else .035,LINE)))

	set_mode(1 if get_parent().packs.active[1] else 4)

func cancel():
	history.clear()
	for ribbon in ribbons: ribbon.clear()
	rhythm_input.samples.clear()
	for streak in trails:
		streak.hide()
	for blade in blades:
		blade.hide()

func set_mode(index):
	mode = index
	rhythm = index==2
	stage.switch_room(index)
	if rhythm:
		stage.calibrate()
		Rhythm.view(stage,first)
	music.stop()
	stage.reset()
	for weapon in weapons:
		for item in weapon[1]:
			item.visible = rhythm
		weapon[2].visible = index==3
	combo = 0
	cancel()
	for line in markers: line.visible = rhythm
	for note in notes: note.node.hide()
	notes.clear()
	flashes.fill(0.)
	peak=0
	misses=0
	running = false
	elapsed = 0.
	wave = -1
	score = 0
	chart.clear()
	if rhythm:
		var track = rhythm_input.songs[song]
		music.stream=track.audio if track.has("audio") else load("res://mods/music/"+track.file+".ogg")
		duration=track.bars*240./track.bpm
		chart=rhythm_input.build(song,level)
	total=chart.size()

func change_view():
	first=not first
	Rhythm.view(stage,first)

func spawn_note(event):
	var key:int=event[1]
	if not pool.has(key): pool[key]=[]
	var node=null
	for item in pool[key]:
		if not item.visible:
			node=item
			break
	if node==null:
		node=Rhythm.make_note(self,key)
		pool[key].append(node)
	node.show()
	notes.append({"node":node,"at":event[0],"lane":key})

func resolve(note, cut:=Vector3.ZERO):
	var lane:int=note.lane
	note.node.hide()
	notes.erase(note)
	if cut==Vector3.ZERO:
		misses+=1
		combo=0
		return
	score+=1
	combo+=1
	peak=maxi(combo,peak)
	flashes[lane]=1.
	fx.burst(note.node.position,COLORS[lane/2],lane/2,cut)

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
	draw_ribbons(Time.get_ticks_msec())
	if not running: return
	var previous:=elapsed
	elapsed+=dt
	if music.playing and dt>0 and dt<.1:
		var at := music.get_playback_position()+AudioServer.get_time_since_last_mix()-AudioServer.get_output_latency()
		if at>0: elapsed=maxf(previous,at)
	while wave+1<chart.size() and chart[wave+1][0]-ARRIVAL<=elapsed:
		wave+=1
		spawn_note(chart[wave])
	for lane in 4:
		flashes[lane]=move_toward(flashes[lane],0.,dt*3.4)
	for note in notes.duplicate():
		var lag:float=elapsed-note.at
		var lane:int=note.lane
		var pos:=Vector3(markers[lane].position.x,1.48 if lane in [0,3] else .74,lane_z(lag))
		note.node.position=pos
		if lag>LATE:
			resolve(note)
	if elapsed>=duration:
		elapsed=duration
		running=false
		music.stop()
		for note in notes.duplicate(): resolve(note)

# Use projected cutting motion, not motion toward the camera. Raising the
# sword through an inner lane must leave the next low cube untouched.
func contact(p:Vector3,q:Vector3,at:float,cut:Vector3) -> bool:
	var best=null
	var error:=INF
	for note in notes:
		var lag:float=at-note.at
		if lag < -WINDOW or lag>LATE or absf(lag)>=error: continue
		var low:bool=note.lane in [1,2]
		if low and (cut.y>-.48 or -cut.y<absf(cut.x)*.48): continue
		if not low and absf(cut.x)<.35: continue
		var center:Vector3=note.node.position
		center.z=LINE
		var half:=Vector3(.36,.34,.75 if assist else .68)
		if not low:
			center.y-=.09
			half=Vector3(.48,.46,.84 if assist else .78)
		if AABB(center-half,half*2.).intersects_segment(p.lerp(q,.16),q)==null: continue
		best=note
		error=absf(lag)
	if best==null: return false
	resolve(best,cut)
	return true

func draw_ribbons(now:int):
	for i in 2:
		var strip:Array=ribbons[i]
		while strip.size() and now-strip[0].time>=145: strip.pop_front()
		trails[i].hide()
		if not fx.enabled or strip.size()<2: continue
		var mesh:ImmediateMesh=trails[i].mesh
		mesh.clear_surfaces()
		mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for pair in strip:
			var fade:=clampf(1.-(now-pair.time)/145.,0.,1.)
			mesh.surface_set_color(Color(COLORS[i],.11*fade))
			mesh.surface_add_vertex(pair.a)
			mesh.surface_set_color(Color(COLORS[i],.84*fade))
			mesh.surface_add_vertex(pair.b)
		mesh.surface_end()
		# Narrow luminous edge follows the actual tip path.
		mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for pair in strip:
			var fade:=clampf(1.-(now-pair.time)/145.,0.,1.)
			mesh.surface_set_color(Color(COLORS[i],.15*fade))
			mesh.surface_add_vertex(pair.b.lerp(pair.a,.072))
			mesh.surface_set_color(Color(Color.WHITE,.86*fade))
			mesh.surface_add_vertex(pair.b)
		mesh.surface_end()
		trails[i].show()

func follow(now):
	if mode not in [2,3] or (mode==3 and stage.factory.turning):
		cancel()
		return
	for i in 2:
		var wrist := i+15
		if not stage.last_body.has_all([wrist,wrist-2]):
			history.erase(i)
			ribbons[i].clear()
			rhythm_input.samples.erase(i)
			blades[i].hide()
			continue
		var hand: Vector3 = stage.avatar.hands.get(i,stage.parts[wrist].position if stage.parts.has(wrist) else Vector3.ZERO)
		var axis: Vector3 = stage.last_body[wrist]-stage.last_body[wrist-2]
		axis.z = -axis.z
		if axis.length()<.075:
			history.erase(i)
			ribbons[i].clear()
			rhythm_input.samples.erase(i)
			blades[i].hide()
			continue
		var dir := axis.normalized()
		# Soft assist projects mostly sideways swings slightly toward the target.
		if assist and dir.z<.38:
			dir = (dir+Vector3.FORWARD*.19).normalized()
		if rhythm:
			var filtered=rhythm_input.filtered(i,hand,dir,now)
			hand=filtered[0]
			dir=filtered[1]
		var blade = blades[i]
		blade.show()
		blade.transform = Transform3D(Basis(Quaternion(Vector3.UP,dir)),hand)
		step(i,hand+dir*.12,hand+dir*(SWORD_LENGTH if rhythm else STICK_LENGTH),now)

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
	entry.armed = old.armed or entry.quiet>90 or now-old.cool>(170 if rhythm else 340)
	var moving:bool=speed>=(1.05 if rhythm else 1.38) and travel>=(.032 if rhythm else .043) and entry.armed and now>=entry.cool
	var cut:Vector3=(a.lerp(b,.72)-old.a.lerp(old.b,.72))*1000./dt
	if rhythm and fx.enabled and travel>.018:
		var strip:Array=ribbons[i]
		if strip.is_empty() or strip.back().time!=old.time:
			strip.clear()
			strip.append({"a":old.a,"b":old.b,"time":old.time})
		if (old.b-old.a).normalized().dot((b-a).normalized())>-.89:
			strip.append({"a":a,"b":b,"time":now})
	if not moving: return
	var before: Vector3 = (old.b-old.a).normalized()
	var after: Vector3 = (b-a).normalized()
	if before.dot(after)<-.89:
		return
	var steps := maxi(1,ceili(travel/.035))
	var smashed := 0
	for n in range(1,steps+1):
		var f := float(n)/steps
		var p: Vector3 = old.a.lerp(a,f)
		var q: Vector3 = p+before.slerp(after,f)*lerpf(old.a.distance_to(old.b),a.distance_to(b),f)
		if rhythm:
			if not running: return
			if contact(p,q,elapsed-(1.-f)*dt*.001,cut):
				entry.cool=now+135
				entry.armed=false
				return
		elif mode==3:
			if stage.factory.strike(p,q,(b-old.b)*1000./dt,fx):
				smashed += 1
				entry.cool = now+65
				if smashed>=3:
					return
