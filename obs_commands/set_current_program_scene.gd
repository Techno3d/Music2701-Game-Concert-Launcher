class_name SetCurrentProgramSceneObs
extends Resource

var request_type := "SetCurrentProgramScene"
@export var scene_name: String

func send_request():
    ObsWebsocket.send_command(request_type, {
        "sceneName": scene_name
    })
