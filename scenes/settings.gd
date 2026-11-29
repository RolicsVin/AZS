extends Control


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
	$audio/MarginContainer2/Control/VBoxContainer/Control/Label2.text = str($audio/MarginContainer2/Control/VBoxContainer/Control/HSlider.value)
	$audio/MarginContainer2/Control/VBoxContainer/Control2/Label2.text = str($audio/MarginContainer2/Control/VBoxContainer/Control2/HSlider.value)
