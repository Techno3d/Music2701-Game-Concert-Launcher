# Heavily inspired by: https://www.bytesnsprites.com/posts/2021/creating-a-tcp-client-in-godot/
# Thank you Thomas Langford

extends Node

signal connected()
signal data(curr_data: String)
signal disconnected()
signal error()

var stream: StreamPeerTCP = StreamPeerTCP.new()
var status := 0
@export var host: String = "167.172.193.63"
@export var port: int = 8071

func _ready() -> void:
	_connect_to_socket()

func _connect_to_socket():
	var new_status = stream.connect_to_host(host, port)
	if new_status != OK:
		print("Error connecting to backend")
		error.emit()

func _process(_delta: float) -> void:
	stream.poll()
	if status != stream.get_status():
		status = stream.get_status()
		match status:
			stream.STATUS_NONE:
				print("Disconnected from host.")
				disconnected.emit()
			stream.STATUS_CONNECTING:
				print("Connecting to host.")
				pass
			stream.STATUS_CONNECTED:
				print("Connected to host.")
				print(stream.get_connected_host(), stream.get_connected_port())
				connected.emit()
			stream.STATUS_ERROR:
				print("Error with socket stream.")
				error.emit()
	if status == stream.STATUS_CONNECTED:
		var available_bytes: int = stream.get_available_bytes()
		if available_bytes > 0:
			print("available bytes: ", available_bytes)
			var curr_data: Array = stream.get_partial_data(available_bytes)
			if curr_data[0] != OK:
				print("Error getting data from stream: ", curr_data[0])
				error.emit()
			else:
				var thing := (curr_data[1] as PackedByteArray).get_string_from_utf8()
				print(thing)
				data.emit(thing)

func _send(request_data: String) -> bool:
	if status != StreamPeerTCP.STATUS_CONNECTED:
		return false
	if stream.put_data(request_data.to_utf8_buffer()) != OK:
		return false
	return true

# Public methods

# start a vote with certain candidates
func send_voting_start(group_elems: Array, candidates: Array):
	var request = JSON.stringify({"command": "start voting", "group_elements": group_elems, "candidates": candidates})
	if !_send(request):
		print("failed to send voting start")

# poll status
func poll_status():
	print("am i doing")
	var request = JSON.stringify({"command": "get status"})
	if !_send(request):
		print("failed to send poll status")

# Will end the vote on server side.
func get_result():
	var request = JSON.stringify({"command": "get result"})
	if !_send(request):
		print("failed to send get result")

# start a vote with certain candidates
func start_encore():
	var request = JSON.stringify({"command": "start encore"})
	if !_send(request):
		print("failed to send encore start")

# poll status
func poll_encore_status():
	print("am i doing")
	var request = JSON.stringify({"command": "get encore status"})
	if !_send(request):
		print("failed to send poll encore status")

# Will end the vote on server side.
func get_encore_result():
	var request = JSON.stringify({"command": "get encore result"})
	if !_send(request):
		print("failed to send get encore result")

func start_connect() -> void:
	status = stream.get_status()
	_connect_to_socket()
