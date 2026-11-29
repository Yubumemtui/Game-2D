extends TileMapLayer

func _ready() -> void:
	for layer_name in ["../grass", "../Houses"]:
		var layer := get_node_or_null(layer_name) as TileMapLayer
		if layer == null:
			continue
		for cell in layer.get_used_cells():
			erase_cell(cell)
