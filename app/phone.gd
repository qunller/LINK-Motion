extends Node

var socket := PacketPeerUDP.new()
var pid := -1
var token := ""
var raised := 0
var armed := true
var low := 0.
var at := 0
var cooldown := 0
var linked := false
var texture: ImageTexture
var frame := PackedByteArray()
var seq := -1
var index := 0
var count := 0

func send(action):
	if linked:
		var status=socket.put_packet((token+action).to_ascii_buffer())
		if "--preview" in OS.get_cmdline_user_args(): print("Phone command ",action," ",status)

func close():
	send("close")
	if pid>0 and not linked and OS.is_process_running(pid): OS.kill(pid)
	texture=null
	socket.close()
	pid=-1
	linked=false
	raised=0
	at=0

func _exit_tree():
	close()

func _process(_dt):
	if pid<=0: return
	if not OS.is_process_running(pid):
		close()
		get_parent().queue_redraw()
	else:
		while socket.get_available_packet_count():
			var buf=socket.get_packet()
			if not linked:
				if buf.size()==32 and buf.get_string_from_ascii()==token:
					socket.connect_to_host("127.0.0.1",socket.get_packet_port())
					linked=true
				continue
			if buf.size()<4: continue
			if buf[0]==112 and buf[1]==114:
				print(buf.get_string_from_ascii())
				continue
			if buf[1]==0:
				seq=buf[0]
				index=0
				frame.clear()
			if seq!=buf[0] or index!=buf[1]: continue
			frame.append_array(buf.slice(3))
			index+=1
			if index==buf[2]:
				count+=1
				var img=Image.new()
				if img.load_jpg_from_buffer(frame)==OK:
					if not texture or texture.get_size()!=Vector2(img.get_size()): texture=ImageTexture.create_from_image(img)
					else: texture.update(img)
					get_parent().queue_redraw()

func start():
	if pid>0 or socket.bind(0,"127.0.0.1",2097152)!=OK: return
	token=Crypto.new().generate_random_bytes(16).hex_encode()
	var path: String = get_parent().game.root.path_join("runtime/Phone.exe")
	var args=[str(OS.get_process_id()),str(socket.get_local_port()),token]
	if "--preview" in OS.get_cmdline_user_args(): args.append("--preview")
	pid=OS.create_process(path,args)
	if pid<=0: close()

func swipe(y,now):
	if now<cooldown: return false
	if not at or now-at>750 or y>low:
		low=y
		at=now
	elif now-at>=70 and low-y>.52:
		cooldown=now+850
		at=0
		return true
	return false

func gesture(p,now,span):
	if pid>0:
		if p.has(15) and swipe((p[15].y-p[40].y)/span,now): send("next")
		return true
	if p.has_all([0,16]) and p[16].distance_to(p[0])<.63*span and p[16].y<p[40].y:
		if not raised: raised=now
		if armed and now-raised>800:
			armed=false
			start()
		return true
	raised=0
	armed=true
	return false
