extends Node

var socket := PacketPeerUDP.new()
var pid := -1
var status := "关"
var token := ""
var game
var last_command := -1000

func stop():
	if pid>0 and OS.is_process_running(pid):
		OS.kill(pid)
	pid = -1
	socket.close()
	status = "关"

func _exit_tree():
	stop()

func toggle():
	if pid>0:
		stop()
		return
	token = Crypto.new().generate_random_bytes(16).hex_encode()
	if socket.bind(0,"127.0.0.1")!=OK:
		status = "不可用"
		return
	var path: String = game.root.path_join("runtime/LocalSpeech.exe")
	pid = OS.create_process(path,[str(socket.get_local_port()),str(OS.get_process_id()),token])
	status = "启动中" if pid>0 else "不可用"

func _process(_delta):
	if pid<=0:
		return
	if not OS.is_process_running(pid):
		stop()
		status = "不可用"
		game.menu.queue_redraw()
		game.queue_redraw()
		return
	while socket.get_available_packet_count()>0:
		var text := socket.get_packet().get_string_from_utf8()
		if not text.begins_with(token):
			continue
		var cmd := text.trim_prefix(token)
		if cmd=="OK":
			status = "开"
		elif Time.get_ticks_msec()-last_command>700:
			last_command = Time.get_ticks_msec()
			game.menu.command(cmd)
		game.menu.queue_redraw()
		game.queue_redraw()
