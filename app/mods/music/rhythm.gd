extends RefCounted

const Library = preload("res://mods/music/library.gd")
var songs:=Library.SONGS.duplicate()

# Optional local practice cuts reside outside both res:// and the release tree.
func load_local(root:String):
	var folder:=root.path_join("runtime/music-private" if OS.has_feature("editor") else "../../runtime/music-private").simplify_path()
	var manifest:=folder.path_join("songs.json")
	if not FileAccess.file_exists(manifest): return
	var tracks=JSON.parse_string(FileAccess.get_file_as_string(manifest))
	if not tracks is Array: return
	for track in tracks:
		if not track is Dictionary or not track.has_all(["file","title","bpm","bars","energy"]): continue
		if not track.file is String or not track.file.is_valid_filename(): continue
		if not track.title is String or not track.energy is String: continue
		if typeof(track.bpm) not in [TYPE_FLOAT,TYPE_INT] or typeof(track.bars) not in [TYPE_FLOAT,TYPE_INT]: continue
		track.bpm=int(track.bpm)
		track.bars=int(track.bars)
		if track.bpm<60 or track.bpm>240 or track.bars<4 or track.bars>120 or track.energy.length()!=track.bars: continue
		var path:=folder.path_join(track.file+".ogg")
		if not FileAccess.file_exists(path): continue
		var audio:=AudioStreamOggVorbis.load_from_file(path)
		if audio==null or absf(audio.get_length()-track.bars*240./track.bpm)>.1: continue
		track.audio=audio
		songs.append(track)

const ROUTES = [
	[1,2,0,3,1,3,0,2],
	[0,2,1,3,0,3,1,2],
	[2,1,3,0,3,1,2,0],
	[1,3,0,2,0,3,1,2],
	[2,0,3,1,2,1,3,0],
	[3,1,2,0,2,1,3,0]
]

# Beat strengths are measured offline. Keep phrase boundaries aligned to the audio.
func build(song:int, level:int) -> Array:
	var track = songs[song]
	var beat:float = 60.0/track.bpm
	var chart := []
	var route = ROUTES[song%ROUTES.size()]
	var cursor := 0
	var side := int(route[0])/2
	for bar in range(1,track.bars-1):
		var strength:int = int(track.energy[bar])
		var offsets := [0,2] if level==0 else [0,1,2,3]
		if level==0 and (bar%4==1 or strength<2): offsets=[0]
		if level==1 and (bar%3!=0 or strength<5): offsets=[0,2,3] if bar%2==0 else [0,2]
		var sparse:bool = (bar+song)%5==3 and level>0
		var inner_run:bool = level==2 and not sparse and (bar+song)%4==2
		if sparse: offsets=[0,3]
		for k in offsets:
			var lane:int = route[cursor%8]
			# Alternate sides, even after sparse phrases.
			if lane/2!=side: lane=3-lane
			if inner_run and k<3: lane=1+side
			var at:float = (bar*4+k)*beat
			chart.append([at,lane])
			if level==2 and k==3 and not sparse and not inner_run and bar%4==0 and strength>=4:
				chart.append([at,3-lane])
			side=1-side
			cursor+=1
	return chart

# Damp hand jitter at rest, but follow intentional movement with low latency.
var samples := {}

func filtered(i:int, hand:Vector3, axis:Vector3, now:int) -> Array:
	var old = samples.get(i)
	if old!=null and now>old.time and now-old.time<180:
		var dt:float = (now-old.time)*.001
		var delta:Vector3 = hand-old.hand
		var angle:float = old.axis.angle_to(axis)
		var planar:=Vector2(delta.x,delta.y).length()
		var fast := clampf(maxf(planar/.13,angle/.52),0.,1.)
		var weight := 1.-exp(-dt*lerpf(6.,64.,fast*fast))
		hand = old.hand+Vector3(delta.x,delta.y,delta.z*.48)*weight
		if angle<2.75:
			axis=old.axis.slerp(axis,weight).normalized()
	samples[i]={"hand":hand,"axis":axis,"time":now}
	return [hand,axis]

static func view(stage, first:bool):
	stage.avatar.visible=not first
	stage.cam.fov=103 if first else 44
	stage.cam.position=Vector3(0,1.62,.45) if first else Vector3(0,3.55,3.39)
	stage.cam.look_at(Vector3(0,1.09,-1.55) if first else Vector3(0,1.01,-1.26))

static func make_note(game,lane:int) -> Node3D:
	var node:=Node3D.new()
	game.add_child(node)
	var c:Color=game.COLORS[lane/2]
	# Solid core, contrasting face and twelve illuminated edges.
	game.piece(node,Vector3.ONE*.54,c*.53,Vector3.ZERO,true)
	game.piece(node,Vector3(.48,.48,.012),c*.26,Vector3(0,0,.272))
	for x in [-1,1]:
		for y in [-1,1]:
			game.piece(node,Vector3(.54,.019,.019),c,Vector3(0,x*.265,y*.265))
			game.piece(node,Vector3(.019,.54,.019),c,Vector3(x*.265,0,y*.265))
			game.piece(node,Vector3(.019,.019,.54),c*.83,Vector3(x*.265,y*.265,0))
		var arm=game.piece(node,Vector3(.235,.064,.017),Color.WHITE,Vector3(x*.087,0,.286))
		arm.rotation.z=x*.72
	if lane in [0,3]: node.rotation.z=PI*.5*signf(lane-1.5)
	return node

# Selection uses shoulder-relative image coordinates, independent of avatar motion.
var anchors:={}
var unlock_at:=0

func swipe(points:Dictionary, now:int) -> Vector2i:
	if now<unlock_at or not points.has_all([11,12,40]):
		anchors.clear()
		return Vector2i.ZERO
	var span:float=points[11].distance_to(points[12])
	if span<12: return Vector2i.ZERO
	for id in [16,15]:
		if not points.has(id):
			anchors.erase(id)
			continue
		var pos:Vector2=(points[id]-points[40])/span
		var start=anchors.get(id)
		if start==null or now-start.time>460 or now-start.last>160:
			anchors[id]={"pos":pos,"time":now,"last":now}
			continue
		start.last=now
		var delta:Vector2=pos-start.pos
		if now-start.time<40 or minf(pos.y,start.pos.y)>1.05: continue
		if maxf(absf(delta.x),absf(delta.y))<.53: continue
		var step:=Vector2i.ZERO
		if absf(delta.y)>absf(delta.x)*1.18: step.y=signi(roundi(delta.y*10.))
		elif absf(delta.x)>absf(delta.y)*1.18: step.x=signi(roundi(delta.x*10.))
		if step!=Vector2i.ZERO:
			anchors.clear()
			unlock_at=now+550
			return step
	return Vector2i.ZERO
