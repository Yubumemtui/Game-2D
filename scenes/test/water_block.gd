extends TileMapLayer

func _ready() -> void:
	for layer_name in ["../grass", "../Houses"]:
		var layer := get_node_or_null(layer_name) as TileMapLayer
		if layer == null:
			continue
		for cell in layer.get_used_cells():
			erase_cell(cell)
	_spawn_underlay.call_deferred()


func _spawn_underlay() -> void:
	var parent := get_parent()
	var under := parent.get_node_or_null("WaterUnder") as TileMapLayer
	if under == null:
		under = TileMapLayer.new()
		under.name = "WaterUnder"
		under.tile_set = tile_set
		under.collision_enabled = false
		parent.add_child(under)
		parent.move_child(under, get_index() + 1)
	var own := get_used_cells()
	if own.is_empty():
		return
	var c: Vector2i = own[0]
	var source_id := get_cell_source_id(c)
	var atlas := get_cell_atlas_coords(c)
	var alt := get_cell_alternative_tile(c)
	for layer_name in ["../grass", "../Houses"]:
		var layer := get_node_or_null(layer_name) as TileMapLayer
		if layer == null:
			continue
		for cell in layer.get_used_cells():
			under.set_cell(cell, source_id, atlas, alt)
