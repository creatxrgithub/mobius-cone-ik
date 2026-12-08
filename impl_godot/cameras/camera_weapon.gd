extends Camera3D

@export var base_fov: float = 75.0
@export var thrust_fov: float = 100.0
@export var fov_speed: float = 5.0

var is_thrusting: bool = false

func _ready():
	fov = base_fov

func _process(delta):
	# 平滑過渡 FOV
	var target_fov = thrust_fov if is_thrusting else base_fov
	fov = lerp(fov, target_fov, fov_speed * delta)
	
	# 如果 FOV 回到初始值且不再衝刺，可以考慮自動交回鏡頭權限
	# if !is_thrusting and abs(fov - base_fov) < 0.1:
	#    pass # 根據需求決定是否自動切換回主鏡頭

# 被玩家腳本調用
func start_thrust():
	is_thrusting = true
	make_current()

func stop_thrust():
	is_thrusting = false
