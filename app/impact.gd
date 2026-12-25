extends Node3D

var chime: AudioStreamWAV
var clang: AudioStreamWAV
var enabled := true
var volume := .65
var particles := []

func synth(bell):
	var wav := AudioStreamWAV.new()
	wav.mix_rate = 24000
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	var buffer := PackedByteArray()
	buffer.resize(24000)
	var rng := RandomNumberGenerator.new()
	rng.seed = 46
	for n in 12000:
		var t := n/24000.
		var a := TAU*t
		var amplitude: float
		if bell:
			amplitude = (.52*sin(a*1318.51)+.2*sin(a*1975.53)+.12*sin(a*2641.))*exp(-10.*t)
		else:
			amplitude = (.38*sin(a*323.)+.17*sin(a*913.)+.18*sin(a*1580.))*exp(-16.*t)+.42*rng.randf_range(-1.,1.)*exp(-64.*t)
		buffer.encode_s16(2*n,int(clampf(amplitude*minf(1.,t*650.),-.98,.98)*30000))
	wav.data = buffer
	return wav

func _ready():
	chime = synth(true)
	clang = synth(false)

func sound(bell,side):
	if volume<=0:
		return
	var player := AudioStreamPlayer.new()
	add_child(player)
	player.stream = chime if bell else clang
	player.volume_db = linear_to_db(volume)-5.
	player.pitch_scale = 1.19 if side==1 else 1.
	player.finished.connect(player.queue_free)
	player.play()

func burst(at,color,side,cut:Vector3):
	sound(true,side)
	if not enabled:
		return
	var direction:=Vector3(cut.x,cut.y,0.).normalized()
	var normal:=Vector3(-direction.y,direction.x,0.)
	# Eight spinning pieces retain the volume of the cube at impact.
	for n in 8:
		var chunk:=MeshInstance3D.new()
		var shape:=BoxMesh.new()
		shape.size=Vector3.ONE*.255
		chunk.mesh=shape
		var mat:=StandardMaterial3D.new()
		mat.albedo_color=color
		mat.emission_enabled=true
		mat.emission=color*(.72 if n%3==0 else .26)
		chunk.material_override=mat
		add_child(chunk)
		var offset:=Vector3(1 if n&1 else -1,1 if n&2 else -1,1 if n&4 else -1)
		chunk.position=at+offset*.13
		var launch:=offset*.78+normal*signf(offset.dot(normal))*1.46+direction*.83
		particles.append([chunk,launch,.42,offset*randf_range(4.,10.)])
	for n in 32:
		var particle := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(.03,.03,randf_range(.06,.23))
		particle.mesh = mesh
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color.WHITE if n%3==0 else color
		particle.material_override = mat
		add_child(particle)
		var v := Vector3(randf_range(-1,1),randf_range(-.55,1.3),randf_range(-1,1)).normalized()
		particle.position = at
		particle.look_at(at+v)
		particles.append([particle,v*randf_range(1.,4.),.34])

func advance(dt):
	for i in range(particles.size()-1,-1,-1):
		var p = particles[i]
		p[2] -= dt
		if p[2]<=0:
			p[0].queue_free()
			particles.remove_at(i)
		else:
			p[1].y -= dt*6.
			p[0].position += dt*p[1]
			if p.size()>3:
				p[0].rotation+=p[3]*dt
				p[0].scale=Vector3.ONE*minf(1.,p[2]/.34)
			else:
				p[0].scale=Vector3.ONE*(p[2]/.34)
