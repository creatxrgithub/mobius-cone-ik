extends Camera3D

@export var target_node_path: NodePath
@export var obs_offset: Vector3 = Vector3(2.5, 3.0, 5.0) # 默認右後高遠
@export var obs_lerp_speed: float = 3.0

@onready var target = get_node_or_null(target_node_path)

func _process(delta):
	if not target: return
	
	var target_pos = target.global_transform.origin + \
					 target.global_transform.basis.x * obs_offset.x + \
					 target.global_transform.basis.y * obs_offset.y + \
					 target.global_transform.basis.z * obs_offset.z
	
	global_position = global_position.lerp(target_pos, obs_lerp_speed * delta)
	
	# 盯住身體前方 4 單位處，看清劍尖
	var look_target = target.global_transform.origin - target.global_transform.basis.z * 4.0
	look_at(look_target)
