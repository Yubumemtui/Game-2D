class_name Player
extends CharacterBody2D
@onready var hit_component: HitComponent = $HitComponent

@export var current_tools: DataTypes.Tools = DataTypes.Tools.None
@export var step_speed: float = 100.0

var player_direction: Vector2
var grid_move_dir := Vector2.ZERO
var is_stepping := false
var step_target := Vector2.ZERO
var grid_layer: TileMapLayer

func _ready() -> void:
	ToolManager.tool_selected.connect(on_tool_selected)
	grid_layer = get_parent().get_node_or_null("GameTileMap/grass") as TileMapLayer
	snap_to_grid()

func _physics_process(delta: float) -> void:
	var direction := grid_move_dir
	grid_move_dir = Vector2.ZERO
	if is_stepping:
		var to_target := step_target - global_position
		var move := minf(step_speed * delta, to_target.length())
		if move >= to_target.length():
			global_position = step_target
			is_stepping = false
			velocity = Vector2.ZERO
		else:
			global_position += to_target.normalized() * move
		return
	if direction != Vector2.ZERO:
		try_step(direction)

func snap_to_grid() -> void:
	global_position = cell_to_world(world_to_cell(global_position))

func world_to_cell(world_pos: Vector2) -> Vector2i:
	if grid_layer:
		return grid_layer.local_to_map(grid_layer.to_local(world_pos))
	return Vector2i(floori(world_pos.x / 16.0), floori(world_pos.y / 16.0))

func cell_to_world(cell: Vector2i) -> Vector2:
	if grid_layer:
		return grid_layer.to_global(grid_layer.map_to_local(cell))
	return Vector2(cell.x * 16 + 8, cell.y * 16 + 8)

func try_step(direction: Vector2) -> void:
	var cell := world_to_cell(global_position)
	var next_cell := cell + Vector2i(int(direction.x), int(direction.y))
	var target := cell_to_world(next_cell)
	if test_move(global_transform, target - global_position):
		return
	player_direction = direction
	step_target = target
	is_stepping = true

func on_tool_selected(tool: DataTypes.Tools) -> void:
	current_tools = tool
	hit_component.current_tool = tool
	print("Tool:",tool)
