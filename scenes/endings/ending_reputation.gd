extends Control

var arr: Array[TextureRect]
var n: int = 1


func _ready() -> void:
	for i in get_children():
		if i is TextureRect:
			arr.append(i)

func _on_button_pressed() -> void:
	for i in arr:
		i.hide()
	arr[n].show()
	n += 1
	if n > len(arr) - 1:
		get_tree().change_scene_to_file("res://scenes/menu.tscn")


func _on_button_button_up() -> void:
	pass # Replace with function body.
