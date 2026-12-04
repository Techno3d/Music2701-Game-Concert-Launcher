extends Control

@onready var password: LineEdit = %OBSPass
@onready var host: LineEdit = %Host
@onready var port: LineEdit = %Port
@onready var connect_bttn: Button = %ConnectButton
@onready var connected_lbl: Label = $ConnectedLbl
@onready var connected_lbl_server: Label = $ConnectedLbl2
var start_scene: PackedScene = preload("res://start_screen.tscn")

func _ready() -> void:
	connected_lbl.hide()
	connect_bttn.pressed.connect(func():
		ObsWebsocket.password = password.text
		ObsWebsocket.establish_connection()
		# if !port.text.is_empty():
		# 	BackendServer.port = port.text.to_int()
		# 	print("port is ", port.text.to_int())
		# if !host.text.is_empty():
		# 	BackendServer.host = host.text
		# 	print("host is ", host.text)
		BackendServer.start_connect()
	)
	BackendServer.connected.connect(connected_lbl_server.show)
	ObsWebsocket.connection_closed.connect(func():
		print("rip")
		ObsWebsocket.break_connection(""))
	ObsWebsocket.connection_authenticated.connect(func():
		connected_lbl.show()
		await get_tree().create_timer(2).timeout
		get_tree().change_scene_to_packed(start_scene)
	)
