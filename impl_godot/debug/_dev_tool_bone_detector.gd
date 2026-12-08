@tool
extends Skeleton3D
#在 Godot 中，將此腳本掛載到 Skeleton3D 節點上，並在檢查器（Inspector）中指定你想觀察的兩塊骨頭。
#
#@export var main_bone_name: String = "clavicle.L"   # 主控骨（A）
#@export var sub_bone_name: String = "shoulder01.L"    # 受控骨（B）

@export var main_bone_name: String = "shoulder01.L"   # 主控骨（A）
@export var sub_bone_name: String = "upperarm01.L"    # 受控骨（B）

# @export var main_bone_name: String = "shoulder01.L"   # 主控骨（A）
# @export var sub_bone_name: String = "upperarm01.L"    # 受控骨（B）

var main_idx: int
var sub_idx: int

func _ready():
	main_idx = find_bone(main_bone_name)
	sub_idx = find_bone(sub_bone_name)

	if main_idx == -1 or sub_idx == -1:
		push_error("找不到指定的骨頭名稱！")

#func _process(_delta):
func _input(event):
	if not (event is InputEventKey and event.pressed and not event.echo): return
	var step = 30.0 * (-1 if event.shift_pressed else 1)

	match event.keycode:
		KEY_2:
			if main_idx == -1 or sub_idx == -1: return

			# 1. 獲取兩者的局部旋轉（四元數）
			var q_a = get_bone_pose_rotation(main_idx)
			var q_b = get_bone_pose_rotation(sub_idx)

			# 2. 轉為歐拉角方便人類閱讀 (以 X 軸為例)
			var angle_a = q_a.get_euler().x
			var angle_b = q_b.get_euler().x

			# 3. 計算比例係數 k (避免除以零)
			if abs(angle_a) > 0.01:
				var k = angle_b / angle_a
				# 在畫面上打印結果
				print("主骨角度: %.2f | 子骨角度: %.2f | 約束係數 k: %.4f" % [deg_to_rad(angle_a), deg_to_rad(angle_b), k])
