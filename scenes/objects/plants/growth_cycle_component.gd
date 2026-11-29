class_name GrowthCycleComponent
extends Node

@export var current_growth_state: DataTypes.GrowthStates = DataTypes.GrowthStates.Germination
@export_range(5, 365) var days_until_harvest: int = 7

signal crop_maturity
signal crop_harvesting

var is_watered: bool
var starting_day: int
var current_day: int

func _ready() -> void:
	DayAndNightCycleManager.time_tick_day.connect(on_time_tick_day)


func on_time_tick_day(day: int) -> void:
	if is_watered:
		if starting_day == 0:
			starting_day = day
		
		growth_states(starting_day, day)
		harvest_state(starting_day, day)


func growth_states(starting_day: int, current_day: int) -> void:
	if current_growth_state >= DataTypes.GrowthStates.Maturity:
		return
	
	var days_passed := current_day - starting_day
	current_growth_state = mini(days_passed, 3) + DataTypes.GrowthStates.Germination
	
	if current_growth_state == DataTypes.GrowthStates.Maturity:
		crop_maturity.emit()


func harvest_state(starting_day: int, current_day: int) -> void:
	if current_growth_state == DataTypes.GrowthStates.Harvesting:
		return
	
	if current_growth_state == DataTypes.GrowthStates.Maturity and current_day - starting_day >= days_until_harvest:
		current_growth_state = DataTypes.GrowthStates.Harvesting
		crop_harvesting.emit()


func get_current_growth_state() -> DataTypes.GrowthStates:
	return current_growth_state
