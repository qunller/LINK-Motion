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

func send(action):
	if linked: socket.put_packet((token+action).to_ascii_buffer())

func close():
	send("close")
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
	elif not linked and socket.get_available_packet_count():
		if socket.get_packet().get_string_from_ascii()==token:
			socket.set_dest_address("127.0.0.1",socket.get_packet_port())
			linked=true

func start():
	if pid>0 or socket.bind(0,"127.0.0.1")!=OK: return
	token=Crypto.new().generate_random_bytes(16).hex_encode()
	var path: String = get_parent().game.root.path_join("runtime/Phone.exe")
	pid=OS.create_process(path,[str(OS.get_process_id()),str(socket.get_local_port()),token])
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
