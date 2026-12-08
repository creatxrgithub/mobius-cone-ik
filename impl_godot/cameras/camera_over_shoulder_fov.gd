extends Camera3D

@export var target_node_path: NodePath
@onready var target = get_node_or_null(target_node_path)

func _process(delta):
	if not target: return
	
	# 這裡假設你的玩家腳本里有一個 in_combat 變量
	var in_combat = target.get("in_combat") if "in_combat" in target else false
	
	var target_offset = Vector3(0.0, 1.8, 3.0) if in_combat else Vector3(0.0, 3.5, 6.0)
	var target_pos = target.global_transform.origin + \
					 target.global_transform.basis.y * target_offset.y + \
					 target.global_transform.basis.z * target_offset.z
	
	# 粘滯邏輯
	var lerp_val = 10.0 if in_combat else 0.0000001
	global_position = global_position.lerp(target_pos, lerp_val * delta)
	
	# 盯住前方
	look_at(target.global_transform.origin - target.global_transform.basis.z * 5.0)
	
	# 處理玩家透明度 (如果玩家有 MeshInstance)
	if "mesh_instance" in target:
		var mat = target.mesh_instance.get_active_material(0)
		if mat:
			mat.albedo_color.a = lerp(mat.albedo_color.a, 0.1 if in_combat else 1.0, 5.0 * delta)
