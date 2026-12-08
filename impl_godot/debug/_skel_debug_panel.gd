extends CanvasLayer

@export var skeleton_path: NodePath = "../../Skeleton3D"
var skel_node: Skeleton3D




var current_logic: int = 0  # 0: 肩部, 1: 肘部, 2: 默認






# 當前調試參數
var current_bone: String = "upperarm01.L"
var current_phase: float = 0.0
var current_radius: float = 0.0


var bone_configs = {
	"upperarm01_L": {"name": "upperarm01.L", "min_f": -360.0, "max_b": 360.0, "cur_phase": 0, "cur_radius": 0},
	"upperarm02_L": {"name": "upperarm02.L", "min_f": -360.0, "max_b": 360.0, "cur_phase": 0, "cur_radius": 0},
	"lowerarm01_L": {"name": "lowerarm01.L", "min_f": -360.0, "max_b": 360.0, "cur_phase": 0, "cur_radius": 0},
	"lowerarm02_L": {"name": "lowerarm02.L", "min_f": -360.0, "max_b": 360.0, "cur_phase": 0, "cur_radius": 0},
	"clavicle_L": {"name": "clavicle.L",   "min_f": -360.0,  "max_b": 360.0, "cur_phase": 0, "cur_radius": 0},
	"shoulder01_L": {"name": "shoulder01.L",   "min_f": -360.0,  "max_b": 360.0, "cur_phase": 0, "cur_radius": 0},

	"upperarm01_R": {"name": "upperarm01.R", "min_f": -360.0, "max_b": 360.0, "cur_phase": 0, "cur_radius": 0},
	"upperarm02_R": {"name": "upperarm02.R", "min_f": -360.0, "max_b": 360.0, "cur_phase": 0, "cur_radius": 0},
	"lowerarm01_R": {"name": "lowerarm01.R", "min_f": -360.0, "max_b": 360.0, "cur_phase": 0, "cur_radius": 0},
	"lowerarm02_R": {"name": "lowerarm02.R", "min_f": -360.0, "max_b": 360.0, "cur_phase": 0, "cur_radius": 0},
	"clavicle_R": {"name": "clavicle.R",   "min_f": -360.0,  "max_b": 360.0, "cur_phase": 0, "cur_radius": 0},
	"shoulder01_R": {"name": "shoulder01.R",   "min_f": -360.0,  "max_b": 360.0, "cur_phase": 0, "cur_radius": 0}
}
var current_bone_name: String = ""
var current_min_limit: float = 0
var current_max_limit: float = 0

func _on_item_selected(index: int, node: OptionButton):
	var selected_name = node.get_item_text(index)
	print(selected_name)
	#var config = bone_configs[index]
	var config = bone_configs[selected_name]
	#current_bone_name = config.name
	#current_bone_name = selected_name
	current_bone_name = selected_name
	current_bone = bone_configs[selected_name].name

	# 自動更新你的調試邊界
	current_min_limit = config.min_f
	current_max_limit = config.max_b
	print("切換至: ", current_bone_name, " | 限制區間: ", current_min_limit, "~", current_max_limit)
	#_update_bone_axes(skel_node, bone_configs[selected_name].name)
	#_draw_mobius_cone(skel_node, bone_configs[selected_name].name, 1, 30, Vector3.FORWARD)
	#draw_bone_comparison_advanced(skel_node, bone_configs[current_bone_name].name, Vector3.FORWARD)


# UI 引用
var window: Window
var label_val: Label
var gold_dir: Vector3 = Vector3(1, 0, -0.6).normalized() # 你的初始金線





func _setup_algo_layer() -> ImmediateMesh:
	var inst = MeshInstance3D.new()
	inst.name = "AlgoLayer_Mobius"

	# 建立專屬材質
	var mat = StandardMaterial3D.new()
	mat.shading_mode = StandardMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.transparency = StandardMaterial3D.TRANSPARENCY_ALPHA
	mat.no_depth_test = true      # X-Ray 效果，讓算法幾何永遠置頂
	mat.cull_mode = StandardMaterial3D.CULL_DISABLED # 畫錐體必備！

	inst.material_override = mat
	inst.mesh = ImmediateMesh.new()

	add_child(inst)
	return inst.mesh # 直接返回 mesh 方便賦值









func _ready():
	skel_node = get_node(skeleton_path)
	_setup_ui()







func _setup_ui():
	window = Window.new()
	window.title = "莫比烏斯圓錐調試器"
	window.size = Vector2i(250, 300)
	window.position = Vector2i(200, 200)
	add_child(window)

	var vbox = VBoxContainer.new()
	vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 10)
	window.add_child(vbox)

	# 1. 選擇骨骼
	var opt = OptionButton.new()
# 	opt.add_item("upperarm01.L")
# 	opt.add_item("upperarm01.R")
# 	opt.add_item("clavicle.L")
# 	opt.item_selected.connect(func(i): current_bone = opt.get_item_text(i))
# 2. 將數組內容「填充」進下拉菜單
	for bone in bone_configs.keys():
		opt.add_item(bone)
	# 3. 關聯選擇事件
	#opt.item_selected.connect(_on_item_selected)
	opt.item_selected.connect(_on_item_selected.bind(opt))
	# 初始化默認值
	_on_item_selected(0, opt)

	var label_bone = Label.new()
	label_bone.text = "選擇骨骼:"  # 直接訪問屬性更簡潔
	vbox.add_child(label_bone)
	vbox.add_child(opt)



	# ... 1. 選擇骨骼之後 ...
	var label_logic = Label.new()
	label_logic.text = "活動邏輯 (Logic Type):"
	vbox.add_child(label_logic)

	var logic_opt = OptionButton.new()
	logic_opt.add_item("肩部 55° 錐", 0)
	logic_opt.add_item("肘部 扇面", 1)
	logic_opt.add_item("默認 莫比烏斯錐", 2)

	# 這裡修正：直接改變 current_logic 並觸發刷新
	logic_opt.item_selected.connect(func(i):
		current_logic = logic_opt.get_item_id(i)
		#_update_display() # 觸發重新繪製和數值更新
	)
	vbox.add_child(logic_opt)
		# ... 接下來是 Phase 滑動條 ...





	# 2. 相位滑動條 (Phase: 0 - 360)
	var label_phase = Label.new()
	label_phase.text = "轉角 Phase (-360~360):"  # 直接訪問屬性更簡潔
	vbox.add_child(label_phase)
	var s_phase = HSlider.new()
	s_phase.min_value = -360
	s_phase.max_value = 360
	s_phase.step = 30
	s_phase.value_changed.connect(_on_phase_changed)
	vbox.add_child(s_phase)

	# 3. 半徑滑動條 (Radius / 夾角: 0 - 180)
	var label_radius = Label.new()
	label_radius.text = "夾角 Radius (-180~180):"  # 直接訪問屬性更簡潔
	vbox.add_child(label_radius)
	var s_radius = HSlider.new()
	s_radius.min_value = -180
	s_radius.max_value = 180
	s_radius.step = 30
	s_radius.value_changed.connect(_on_radius_changed)
	vbox.add_child(s_radius)

	# 4. 數值顯示與複製
	label_val = Label.new()
	vbox.add_child(label_val)

	var btn_copy = Button.new()
	btn_copy.text = "複製當前參數"
	btn_copy.pressed.connect(_copy_to_clipboard)
	vbox.add_child(btn_copy)

	#window.transparent = true # 必須開啟透明支持
	#window.modulate.a = 0.7   # 設置 Alpha 通道
	#window.modulate.a = 0.7
	#window.mouse_passthrough = false # 確保還能點擊按鈕

func _on_phase_changed(val):
	print_rich("[color=yellow]_on_phase_changed[/color]")
	current_phase = val
	bone_configs[current_bone_name].cur_phase = int(val)
	_update_pose()

func _on_radius_changed(val):
	print_rich("[color=yellow]_on_radius_changed[/color]")
	current_radius = val
	bone_configs[current_bone_name].cur_radius = int(val)
	_update_pose()


func _update_pose():
	print_rich("[color=yellow]_update_pose[/color]")
	# 直接調用你之前的核心映射函數 (假設該函數在主腳本或單例中)
	# 這裡演示如何直接應用
	#print("_update_pose", current_bone)
	print(current_bone)
	match current_bone:
		var t when t.begins_with("lowerarm"):
			var intent_config = IntentConfig.new()
			intent_config.deg_rotate = current_phase
			intent_config.deg_swing = current_radius

			var bone_config = BoneConfig.new()
			bone_config.bone_name = current_bone

			var result = MobiusLocalCore.apply_mobius_behavior_lowerarm(skel_node, intent_config, [bone_config], Callable())
			MobiusLocalCore.execute_fk_stack(skel_node, result)
			pass

		var t when t.begins_with("upperarm"):
			var intent_config = IntentConfig.new()
			intent_config.deg_rotate = current_phase
			intent_config.deg_swing = current_radius

			var bone_config = BoneConfig.new()
			bone_config.bone_name = current_bone

			var result = MobiusLocalCore.apply_mobius_behavior_upperarm(skel_node, intent_config, [bone_config], Callable())
			MobiusLocalCore.execute_fk_stack(skel_node, result)
			pass

		_: _apply_mobius_to_bone(current_bone, current_phase, current_radius)

	label_val.text = "Phase: %.1f | Radius: %.1f" % [current_phase, current_radius]
	#_draw_mobius_cone(skel_node, bone_configs[current_bone_name].name, 0.5, 30, Vector3.FORWARD)









# 這是兼容左右肩的最終版本
func apply_mobius_cone_drive(skel: Skeleton3D, b_name: String, phase: float, radius: float, s_dir: Vector3):
	var idx = skel.find_bone(b_name)
	var q_rest = skel.get_bone_rest(idx).basis.get_rotation_quaternion()

	# 判斷左右手性
	var is_right = b_name.ends_with(".R")

	# --- 關鍵修正 1：基準軸對齊 ---
	# 你測試發現：右肩用 DOWN 才行，左肩用 UP 才行
	var base_axis = Vector3.DOWN if is_right else Vector3.UP
	var q_dir = Quaternion(base_axis, s_dir.normalized())

	# --- 關鍵修正 2：自旋與擺動軸 ---
	# 自旋統一用 UP (由 q_dir 的基準決定方向)
	var q_t = Quaternion(Vector3.UP, deg_to_rad(phase))

	# 你測試發現：右肩用 RIGHT（向外盪），左肩用 LEFT（向外盪）
	var swing_axis = Vector3.RIGHT if is_right else Vector3.LEFT
	var q_s = Quaternion(swing_axis, deg_to_rad(radius))

	var q_final = q_rest * q_dir * (q_t * q_s)
	skel.set_bone_pose_rotation(idx, q_final)









#
#
func _apply_mobius_to_bone(b_name: String, p: float, r: float):
	var b_idx = skel_node.find_bone(b_name)
	if b_idx == -1: return
#
	var rb = skel_node.get_bone_rest(b_idx).basis
	# 根據左右手自動翻轉金線
	var side_dir = gold_dir
	if b_name.ends_with(".R"): side_dir.x *= -1
#
	# 這裡複用你最成功的 mapped_angle 邏輯
	var mapped_angle = deg_to_rad(p + 270.0)
#
	# 計算偏離金線的向量 (垂直於金線的輔助向量)
	var ortho = Vector3.UP if abs(side_dir.dot(Vector3.UP)) < 0.9 else Vector3.RIGHT
	var lateral = side_dir.cross(ortho).normalized()
#
	# 最終旋轉：金線旋轉 * 夾角偏移
	var q_radius = Quaternion(lateral, deg_to_rad(r))

	var q_circle = Quaternion(side_dir, mapped_angle)

	var final_q = q_circle * q_radius
	#var final_q = q_circle * q_radius
#
	skel_node.set_bone_pose_rotation(b_idx, final_q)
#
	#_update_bone_axes(skel_node, b_name)
	#draw_bone_comparison_advanced(skel_node, bone_configs[current_bone_name].name, Vector3.FORWARD)
#


func _copy_to_clipboard():
	var text = "Bone: %s, Phase: %.1f, Radius: %.1f" % [current_bone, current_phase, current_radius]
	DisplayServer.clipboard_set(text)
	_print_bone_table(bone_configs)




############################################################
##############################------------------------------
func _print_bone_table(data_obj: Dictionary):
	# 1. 打印表頭（讓你一眼看清哪一列是什麼）
	# %-15s 是骨骼名寬度, %-10s 是屬性寬度
	print("%-18s | %-12s | %-10s | %-10s" % ["Bone_Key", "Name", "Phase", "Radius"])
	print("------------------------------------------------------------------")

	for key in data_obj.keys():
		var d = data_obj[key]

		# 2. 獲取數值（如果不存在則給個默認值防止報錯）
		var b_name   = str(d.get("name", "N/A"))
		var b_phase  = "%.1f" % d.get("cur_phase", 0.0)
		var b_radius = "%.1f" % d.get("cur_radius", 0.0)

		# 3. 單行格式化打印（過濾掉 min_f，只留關鍵數據）
		# 這裡完全不打印字典括號，只打印乾淨的數值
		print("%-18s | %-12s | %-10s | %-10s" % [key, b_name, b_phase, b_radius])
##############################==============================



############################################################
##############################------------------------------
func _input(event):
	if not (event is InputEventKey and event.pressed and not event.echo): return

	var step = 30.0 * (-1 if event.shift_pressed else 1)

	match event.keycode:
		# 轉身/側身/彎腰
		KEY_ESCAPE: skel_node.rotation = Vector3.ZERO

		KEY_KP_4: skel_node.rotate_y(deg_to_rad(step))
		KEY_KP_6: skel_node.rotate_y(deg_to_rad(-step))
		KEY_LEFT: skel_node.rotate_z(deg_to_rad(step))
		KEY_RIGHT: skel_node.rotate_z(deg_to_rad(-step))
		KEY_UP: skel_node.rotate_x(deg_to_rad(-step))
		KEY_DOWN: skel_node.rotate_x(deg_to_rad(step))
##############################==============================



############################################################
##############################------------------------------
##############################==============================


############################################################
##############################------------------------------
##############################==============================


############################################################
##############################------------------------------
##############################==============================
