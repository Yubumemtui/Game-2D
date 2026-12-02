class_name FieldCursorComponent
extends Node

@export var grass_tilemap_layer: TileMapLayer
@export var tilled_soil_tilemap_layer: TileMapLayer
@export var terrain_set: int = 0
@export var terrain: int = 1
@export var reach: float = 28.0
@export var cursor_speed: float = 15.0
@export var hoe_sound: AudioStream = preload("res://assets/Audio/hoe.wav")
@export var plant_sound: AudioStream = preload("res://assets/Audio/action.wav")

const INVALID_CELL := Vector2i(-2147483648, -2147483648)

var player: Player
var cursor: Line2D
var cursor_target := Vector2.ZERO
var dirt_texture: Texture2D


func _ready() -> void:
	await get_tree().process_frame
	player = get_tree().get_first_node_in_group("player")
	_build_cursor()


func _process(delta: float) -> void:
	if cursor == null:
		return
	cursor.position = cursor.position.lerp(cursor_target, minf(1.0, delta * cursor_speed))


func _physics_process(_delta: float) -> void:
	if player == null or grass_tilemap_layer == null or tilled_soil_tilemap_layer == null:
		return
	update_cursor()
	var tool := ToolManager.selected_tool
	if tool == DataTypes.Tools.TillGround:
		if Input.is_action_just_pressed("hit"):
			till_target_cell()
		elif Input.is_action_just_pressed("remove_dirt"):
			until_target_cell()
	elif tool == DataTypes.Tools.PlantCorn or tool == DataTypes.Tools.PlantTomato:
		if Input.is_action_just_pressed("hit"):
			plant_seed(tool)


func _build_cursor() -> void:
	cursor = Line2D.new()
	cursor.width = 2.0
	cursor.default_color = Color(1.0, 0.85, 0.2, 0.9)
	cursor.points = PackedVector2Array([
		Vector2(-8, -8), Vector2(8, -8), Vector2(8, 8),
		Vector2(-8, 8), Vector2(-8, -8)
	])
	add_child(cursor)


func update_cursor() -> void:
	var cell := cursor_cell()
	if cell == INVALID_CELL:
		cursor.visible = false
		return
	cursor.visible = true
	cursor_target = cell_center_world(cell)


func is_field_tool(tool: DataTypes.Tools) -> bool:
	return tool == DataTypes.Tools.TillGround or tool == DataTypes.Tools.PlantCorn or tool == DataTypes.Tools.PlantTomato or tool == DataTypes.Tools.AxeWood or tool == DataTypes.Tools.WaterCrops


func facing_direction() -> Vector2i:
	var direction := player.player_direction
	if direction == Vector2.ZERO:
		return Vector2i(0, 1)
	return Vector2i(int(direction.x), int(direction.y))


func player_cell() -> Vector2i:
	return grass_tilemap_layer.local_to_map(grass_tilemap_layer.to_local(player.global_position))


func in_reach(cell: Vector2i) -> bool:
	return player.global_position.distance_to(cell_center_world(cell)) <= reach + 16.0


func valid_cell_for(tool: DataTypes.Tools) -> Vector2i:
	var anchor := player_cell() + facing_direction()
	if not cell_matches(tool, anchor):
		anchor = player_cell()
		if not cell_matches(tool, anchor):
			return INVALID_CELL
	if not in_reach(anchor):
		return INVALID_CELL
	return anchor


func cell_matches(tool: DataTypes.Tools, cell: Vector2i) -> bool:
	match tool:
		DataTypes.Tools.TillGround:
			return grass_tilemap_layer.get_cell_source_id(cell) != -1
		DataTypes.Tools.PlantCorn, DataTypes.Tools.PlantTomato:
			return tilled_soil_tilemap_layer.get_cell_source_id(cell) != -1
		DataTypes.Tools.AxeWood, DataTypes.Tools.WaterCrops:
			return true
	return false


func cursor_cell() -> Vector2i:
	var tool := ToolManager.selected_tool
	if not is_field_tool(tool):
		return INVALID_CELL
	return valid_cell_for(tool)


func cell_center_world(cell: Vector2i) -> Vector2:
	return grass_tilemap_layer.to_global(grass_tilemap_layer.map_to_local(cell))


func till_target_cell() -> void:
	var cell := valid_cell_for(DataTypes.Tools.TillGround)
	if cell == INVALID_CELL:
		return
	if grass_tilemap_layer.get_cell_source_id(cell) != -1:
		tilled_soil_tilemap_layer.set_cells_terrain_connect([cell], terrain_set, terrain, false)
	play_effect(cell, hoe_sound)


func until_target_cell() -> void:
	var cell := valid_cell_for(DataTypes.Tools.TillGround)
	if cell == INVALID_CELL:
		return
	tilled_soil_tilemap_layer.set_cells_terrain_connect([cell], terrain_set, -1, true)
	play_effect(cell, hoe_sound)


func plant_seed(tool: DataTypes.Tools) -> void:
	var cell := valid_cell_for(tool)
	if cell == INVALID_CELL:
		return
	var scene: PackedScene = preload("res://scenes/objects/plants/corn.tscn") if tool == DataTypes.Tools.PlantCorn else preload("res://scenes/objects/plants/tomato.tscn")
	var plant := scene.instantiate() as Node2D
	get_parent().add_child(plant)
	plant.global_position = cell_center_world(cell)
	play_effect(cell, plant_sound)


func play_effect(cell: Vector2i, sound_stream: AudioStream) -> void:
	var world_position := cell_center_world(cell)
	spawn_dirt_particles(world_position)
	play_sound(world_position, sound_stream)


func spawn_dirt_particles(world_position: Vector2) -> void:
	var particles := CPUParticles2D.new()
	particles.texture = get_dirt_texture()
	particles.one_shot = true
	particles.explosiveness = 1.0
	particles.amount = 10
	particles.lifetime = 0.4
	particles.direction = Vector2(0, -1)
	particles.spread = 180.0
	particles.initial_velocity_min = 20.0
	particles.initial_velocity_max = 70.0
	particles.gravity = Vector2(0, 300)
	particles.color = Color(0.55, 0.4, 0.25)
	particles.position = world_position
	add_child(particles)
	particles.emitting = true
	get_tree().create_timer(0.8).timeout.connect(particles.queue_free)


func play_sound(world_position: Vector2, sound_stream: AudioStream) -> void:
	var sound := AudioStreamPlayer2D.new()
	sound.stream = sound_stream
	sound.volume_db = -8.0
	sound.position = world_position
	add_child(sound)
	sound.finished.connect(sound.queue_free)
	sound.play()


func get_dirt_texture() -> Texture2D:
	if dirt_texture == null:
		var image := Image.create(4, 4, false, Image.FORMAT_RGBA8)
		image.fill(Color(0.6, 0.45, 0.3))
		dirt_texture = ImageTexture.create_from_image(image)
	return dirt_texture
