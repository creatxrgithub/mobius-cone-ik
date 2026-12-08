extends Node


@onready var skel_node: Skeleton3D = get_parent()


var test_points = [ Vector3(0.1, 1, -0.0) ]


func _ready():
	print("func _ready(): ")

	for point in test_points:
		print(point)
		var v_data = MobiusMath.get_sphere_data(point, 0.1)
		var node_for_draw = skel_node.get_tree().root.find_child("draw", true, false)
		MobiusDrawer.draw(node_for_draw, v_data, Color.RED)

	#algo_mesh = _setup_algo_layer()
	pass




var test_deg_rotate = 0
var test_deg_swing = 0

func _input(event):
	if event is InputEventKey and event.pressed:
		var step = 30.0 * (-1 if event.shift_pressed else 1)

		match event.keycode:
			KEY_KP_4:
				skel_node.rotate_y(deg_to_rad(step));
			KEY_KP_6:
				skel_node.rotate_y(deg_to_rad(-step));

#
# # 			KEY_F1:
# # 				MobiusLocalCore.get_body_navigation_data(skel_node)
# # 				MobiusLocalCore.debug_draw_arm_triple_axes(skel_node, true)
# # 				MobiusLocalCore.debug_draw_arm_triple_axes(skel_node, false)


			KEY_F2:
				var bone_name = "spine03"
				var bone_idx = skel_node.find_bone(bone_name)

				var nav = MobiusLocalCore.get_body_navigation(skel_node)

				# --- 關鍵修正：使用當前骨頭的模型空間位姿 (Global Pose) ---
				# get_bone_global_pose 拿到的是該骨頭相對於 Skeleton3D 根部的變換
				var bone_global_pose = skel_node.get_bone_global_pose(bone_idx)
				var inv_bone_basis = bone_global_pose.basis.inverse()

				# 將「模型空間的前向」轉換為「當前骨頭局部空間的前向」
				var local_fwd = inv_bone_basis * nav.nav_fwd
				var local_right = inv_bone_basis * nav.nav_right
				var local_up = inv_bone_basis * nav.nav_up

				# 這樣繪製出來的藍線，不論骨頭怎麼轉，都會指向「模型的前方」
				MobiusDrawer.draw_line_on_bone(skel_node, bone_name, Vector3.ZERO, local_fwd * 0.5, Color.BLUE, "Gizmo_fwd")
				MobiusDrawer.draw_line_on_bone(skel_node, bone_name, Vector3.ZERO, local_right * 0.5, Color.RED, "Gizmo_right")
				MobiusDrawer.draw_line_on_bone(skel_node, bone_name, Vector3.ZERO, local_up * 0.5, Color.GREEN, "Gizmo_up")

# 				var upperarm01_l_centerline = MobiusLocalCore.get_mobius_drive_axis(skel_node, "upperarm01.L", nav, Vector3(0, -45, 0)) # 向右偏 15 度發勁
# 				MobiusDrawer.draw_line_on_bone(skel_node, "upperarm01.L", Vector3.ZERO, upperarm01_l_centerline * 0.5, Color.GOLD, "upperarm01_l")
#
# 				var upperarm01_r_centerline = MobiusLocalCore.get_mobius_drive_axis(skel_node, "upperarm01.R", nav, Vector3(0, 45, 0)) # 向右偏 15 度發勁
# 				MobiusDrawer.draw_line_on_bone(skel_node, "upperarm01.R", Vector3.ZERO, upperarm01_r_centerline * 0.5, Color.GOLD, "upperarm01_r")


			KEY_1:
# #
# # 				var point_spine01 = skel_node.get_bone_global_pose(skel_node.find_bone("spine01.L")).origin
# # 				var point_clavicle = skel_node.get_bone_global_pose(skel_node.find_bone("clavicle.L")).origin
# # 				var point_shoulder01 = skel_node.get_bone_global_pose(skel_node.find_bone("shoulder01.L")).origin
# # 				var point_upperarm01 = skel_node.get_bone_global_pose(skel_node.find_bone("upperarm01.L")).origin
# # 				var point_upperarm02 = skel_node.get_bone_global_pose(skel_node.find_bone("upperarm02.L")).origin
# # 				var point_lowerarm01 = skel_node.get_bone_global_pose(skel_node.find_bone("lowerarm01.L")).origin
# # 				var point_wrist = skel_node.get_bone_global_pose(skel_node.find_bone("wrist.L")).origin
# # 				var point_finger1 = skel_node.get_bone_global_pose(skel_node.find_bone("finger1-1.L")).origin
# #
# # 				var point_spine01_to_world = MobiusLocalCore.bone_local_vector_to_world(skel_node, "spine01.L",point_spine01)
# # 				var point_clavicle_to_world = MobiusLocalCore.bone_local_vector_to_world(skel_node, "clavicle.L",point_clavicle)
# # 				var point_shoulder01_to_world = MobiusLocalCore.bone_local_vector_to_world(skel_node, "shoulder01.L",point_shoulder01)
# # 				var point_upperarm01_to_world = MobiusLocalCore.bone_local_vector_to_world(skel_node, "upperarm01L",point_upperarm01)
# # 				var point_lowerarm_to_world = MobiusLocalCore.bone_local_vector_to_world(skel_node, "lowerarm01.L",point_lowerarm01)
# #
# #
# #
# # 				#var ref_plane = MobiusLocalCore.get_plane_robust(point_clavicle, point_shoulder01, point_upperarm01, point_spine01)
# # 				var ref_plane = MobiusLocalCore.get_plane_robust(point_clavicle_to_world, point_shoulder01_to_world, point_upperarm01_to_world, point_spine01_to_world)
# # 				# 計算頂點：2.0 米大小，分為 4x4 網格
# # 				#var v_data = MobiusMath.get_plane_grid_at_point(ref_plane, point_upperarm01, 2.0, 30)
# # 				var v_data = MobiusMath.get_plane_grid_at_point(ref_plane, point_upperarm01_to_world, 2.0, 30)
# #
# # 				# 繪製：藍色，50% 透明度
# #
# # 				var node_for_draw = skel_node.get_tree().root.find_child("draw", true, false)
# # 				MobiusDrawer.draw(node_for_draw, v_data, Color(0.2, 0.5, 1.0, 0.5), 1.0, 2.0)

				var nav = MobiusLocalCore.get_body_navigation(skel_node)

				var is_left = true
				var suffix = ""

				var bone_name = "upperarm01"
				if is_left:
					suffix= ".L"
				else:
					suffix= ".R"
				bone_name += suffix

#				var centerline = MobiusLocalCore.get_upperarm_centerline(skel_node, is_left)
#
#				var result_behavior = MobiusLocalCore.get_bone_mobius_cone_quaternion(skel_node, bone_name, test_deg_rotate, 0, centerline.axis_rotate)
#				skel_node.set_bone_pose_rotation(skel_node.find_bone(bone_name), result_behavior)
#
#				var local_dir = MobiusLocalCore.translate_nav_to_bone_local(skel_node, bone_name, centerline.axis_rotate) * 0.5
#				MobiusDrawer.draw_line_with_arrow_on_bone(skel_node,
#					bone_name,
#					Vector3.ZERO,
#					#MobiusLocalCore.translate_nav_to_bone_local(skel_node, bone_name, centerline.axis_rotate) * 0.5,
#					local_dir,
#					Color.GOLD,
#					bone_name.replace(".", "_"))

				var intent_config = IntentConfig.new()
				intent_config.deg_rotate = test_deg_rotate
				intent_config.deg_swing = test_deg_swing

				var bone_config = BoneConfig.new()
				bone_config.bone_name = "upperarm01.L"

				var result = MobiusLocalCore.apply_mobius_behavior_upperarm(skel_node, intent_config, [bone_config], Callable())
				MobiusLocalCore.execute_fk_stack(skel_node, result)




# # 				var point_to_draw = skel_node.get_bone_global_pose(skel_node.find_bone(bone_name)).origin
# # 				var v_data = MobiusMath.get_mobius_cone_data(point_to_draw, centerline.axis_rotate, 0.5, 30)
# # 				var node_for_draw = skel_node.get_tree().root.find_child("draw", true, false)
# # 				MobiusDrawer.draw_to_bone(skel_node, bone_name, v_data,
# # 					Color(1.0, 0.8, 0.0),
# # #					Color(0.4, 0.2, 1.0),
# # 					0.5
# # 					)

				test_deg_rotate = wrap_720(test_deg_rotate + 30)


# # 				var centerline_l = MobiusLocalCore.get_upperarm_centerline(skel_node, true)
# # 				MobiusDrawer.draw_line_on_bone(skel_node, "upperarm01.L", Vector3.ZERO, centerline_l.axis_rotate * 0.5, Color.GOLD, "upperarm01_l")
# #
# # 				var centerline_r = MobiusLocalCore.get_upperarm_centerline(skel_node, false)
# # 				MobiusDrawer.draw_line_on_bone(skel_node, "upperarm01.R", Vector3.ZERO, centerline_r.axis_rotate * 0.5, Color.GOLD, "upperarm01_r")


			KEY_2:
				var nav = MobiusLocalCore.get_body_navigation(skel_node)

				var is_left = true
				var suffix = ""

				var bone_name = "upperarm01"
				if is_left:
					suffix= ".L"
				else:
					suffix= ".R"
				bone_name += suffix

#				var centerline = MobiusLocalCore.get_upperarm_centerline(skel_node, is_left)
#
#				var result_behavior = MobiusLocalCore.get_bone_mobius_cone_quaternion(skel_node, bone_name, 0, test_deg_swing, centerline.axis_rotate)
#				skel_node.set_bone_pose_rotation(skel_node.find_bone(bone_name), result_behavior)
#
#				var local_dir = MobiusLocalCore.translate_nav_to_bone_local(skel_node, bone_name, centerline.axis_rotate) * 0.5
#				MobiusDrawer.draw_line_with_arrow_on_bone(skel_node,
#					bone_name,
#					Vector3.ZERO,
#					#MobiusLocalCore.translate_nav_to_bone_local(skel_node, bone_name, centerline.axis_rotate) * 0.5,
#					local_dir,
#					Color.GOLD,
#					bone_name.replace(".", "_"))

				var intent_config = IntentConfig.new()
				intent_config.deg_rotate = test_deg_rotate
				intent_config.deg_swing = test_deg_swing

				var bone_config = BoneConfig.new()
				bone_config.bone_name = "upperarm01.L"

				var result = MobiusLocalCore.apply_mobius_behavior_upperarm(skel_node, intent_config, [bone_config], Callable())
				MobiusLocalCore.execute_fk_stack(skel_node, result)


				test_deg_swing = wrap_720(test_deg_swing + 30)

			KEY_3:
				var nav = MobiusLocalCore.get_body_navigation(skel_node)

				var is_left = true
				var suffix = ""

				var bone_name = "lowerarm01"
				if is_left:
					suffix= ".L"
				else:
					suffix= ".R"
				bone_name += suffix
# #
# # 				var centerline_dual = MobiusLocalCore.get_lowerarm_dual_centerline(skel_node, is_left)
# # 				#print(centerline_dual)
# #
# # 				var axis_rotate = centerline_dual.axis_rotate
# # 				MobiusDrawer.draw_line_with_arrow_on_bone(skel_node,
# # 					"lowerarm01" + suffix ,
# # 					Vector3.ZERO,
# # 					nav.nav_to_raw * axis_rotate * 0.5,
# # 					Color.PURPLE,
# # 					"lowerarm_rotate" + suffix.replace(".", "_"))
# #
# # 				var result_behavior = MobiusLocalCore.get_bone_mobius_cone_quaternion(skel_node, bone_name, test_deg_rotate, 0, axis_rotate)
# # 				skel_node.set_bone_pose_rotation(skel_node.find_bone(bone_name), result_behavior)
# #
# #


				var intent_config = IntentConfig.new()
				intent_config.deg_rotate = test_deg_rotate
				intent_config.deg_swing = test_deg_swing

				var bone_config = BoneConfig.new()
				bone_config.bone_name = "lowerarm01" + suffix

				var result = MobiusLocalCore.apply_mobius_behavior_lowerarm(skel_node, intent_config, [bone_config], Callable())
				MobiusLocalCore.execute_fk_stack(skel_node, result)


				test_deg_rotate = wrap_720(test_deg_rotate + 30)
# # 				var point_upperarm01 = skel_node.get_bone_global_pose(skel_node.find_bone("upperarm01.L")).origin
# # 				var point_lowerarm01 = skel_node.get_bone_global_pose(skel_node.find_bone("lowerarm01.L")).origin
# # 				var point_wrist = skel_node.get_bone_global_pose(skel_node.find_bone("wrist.L")).origin
# # 				var point_finger1 = skel_node.get_bone_global_pose(skel_node.find_bone("finger1-1.L")).origin
# # 				#print(point_upperarm01, " ", point_lowerarm01, " ", point_wrist, " ", point_finger1, " ")
# #
# # # 				var ref_plane = MobiusLocalCore.get_plane_robust(point_upperarm01, point_lowerarm01, point_wrist, point_finger1)
# # # 				print("ref_plane: ", ref_plane)
# # # 				var ref_axis = MobiusLocalCore.get_vertical_vector_to_plane(ref_plane, point_lowerarm01)
# # # 				print("ref_axis: ", ref_axis)
# # # 				var ref_axis_to_world = MobiusLocalCore.bone_local_vector_to_world(skel_node, "lowerarm01.L",ref_axis)
# # # 				print("ref_axis_to_world: ", ref_axis_to_world)
# #
# # 				var axis_lowerarm = MobiusLocalCore.get_bone_segment_vector(skel_node, "lowerarm01.L", "wrist.L")
# # 				var axis_lowerarm_to_world = MobiusLocalCore.bone_local_vector_to_world(skel_node, "lowerarm01.L",axis_lowerarm)
# #
# # 				var v_data = MobiusMath.get_vector_data(point_lowerarm01, axis_lowerarm_to_world)
# # 				var node_for_draw = skel_node.get_tree().root.find_child("draw", true, false)
# # 				MobiusDrawer.draw(node_for_draw, v_data, Color.RED, 1, 1)
# #
# # 				var result_behavior = MobiusLocalCore.get_bone_mobius_cone_quaternion(skel_node, "lowerarm01.L", test_deg_rotate, 0, axis_lowerarm)
# # 				skel_node.set_bone_pose_rotation(skel_node.find_bone("lowerarm01.L"), result_behavior)
# # 				test_deg_rotate = wrap_720(test_deg_rotate + 30)
# #
# # 				var cone = MobiusLocalCore.get_mobius_cone_quaternion(90, 10, axis_lowerarm_to_world)
# # 				#v_data = MobiusMath.get_mobius_cone_data(point_lowerarm01, axis_lowerarm_to_world, 0.5, 10)
# # 				#MobiusDrawer.draw(node_for_draw, v_data, Color.YELLOW, 1, 1)
# # 				v_data = MobiusMath.get_mobius_cone_mesh_data(point_lowerarm01, axis_lowerarm_to_world, 0.5, 30)
# # 				MobiusDrawer.draw_double_sided_cone(node_for_draw, v_data,
# # 					Color(1.0, 0.8, 0.0), # 正面：金色
# # 					Color(0.4, 0.2, 1.0), # 背面：紫色
# # 					0.5
# # 					)



			KEY_4:
				var nav = MobiusLocalCore.get_body_navigation(skel_node)

				var is_left = true
				var suffix = ""

				var bone_name = "lowerarm01"
				if is_left:
					suffix= ".L"
				else:
					suffix= ".R"
				bone_name += suffix
# #
# # 				var centerline_dual = MobiusLocalCore.get_lowerarm_dual_centerline(skel_node, is_left)
# # 				#print(centerline_dual)
# #
# # 				var axis_swing = centerline_dual.axis_swing
# # 				## 畫指向時要負號 -axis_swing
# # 				MobiusDrawer.draw_line_with_arrow_on_bone(skel_node,
# # 					"upperarm02" + suffix,
# # 					Vector3.ZERO,
# # 					nav.nav_to_raw * -axis_swing * 0.5,
# # 					Color.CYAN,
# # 					"lowerarm_swing" + suffix.replace(".", "_"))
# #
# # 				var result_behavior = MobiusLocalCore.get_bone_mobius_cone_quaternion(skel_node, bone_name, 0, test_deg_swing, axis_swing)
# # 				skel_node.set_bone_pose_rotation(skel_node.find_bone(bone_name), result_behavior)



				var intent_config = IntentConfig.new()
				intent_config.deg_rotate = test_deg_rotate
				intent_config.deg_swing = test_deg_swing

				var bone_config = BoneConfig.new()
				bone_config.bone_name = "lowerarm01" + suffix

				var result = MobiusLocalCore.apply_mobius_behavior_lowerarm(skel_node, intent_config, [bone_config], Callable())
				MobiusLocalCore.execute_fk_stack(skel_node, result)


				test_deg_swing = wrap_720(test_deg_swing + 30)

# # 				var point_upperarm01 = skel_node.get_bone_global_pose(skel_node.find_bone("upperarm01.L")).origin
# # 				var point_upperarm02 = skel_node.get_bone_global_pose(skel_node.find_bone("upperarm02.L")).origin
# # 				var point_lowerarm01 = skel_node.get_bone_global_pose(skel_node.find_bone("lowerarm01.L")).origin
# # 				var point_wrist = skel_node.get_bone_global_pose(skel_node.find_bone("wrist.L")).origin
# # 				var point_finger1 = skel_node.get_bone_global_pose(skel_node.find_bone("finger1-1.L")).origin
# # 				#print(point_upperarm01, " ", point_lowerarm01, " ", point_wrist, " ", point_finger1, " ")
# #
# # 				## 小臂的摺疊根據上臂的指向
# # 				#若從上臂指向小臂，正負 axis_upperarm 都不可用，小臂摺疊的角度和方向錯了。
# # 				var axis_upperarm = MobiusLocalCore.get_bone_segment_vector(skel_node, "lowerarm01.L", "upperarm01.L") #這兩個參數不可以對調
# # 				#var axis_upperarm = MobiusLocalCore.get_bone_segment_vector(skel_node, "upperarm01.L", "lowerarm01.L") #若從上臂指向小臂
# #
# # 				var axis_upperarm_to_world = MobiusLocalCore.bone_local_vector_to_world(skel_node, "upperarm01.L", -axis_upperarm)
# #
# # 				## 不可以畫在小臂的關節點，否則這個指向會亂跑，不會穩定地指向肩部。
# # 				var v_data = MobiusMath.get_vector_data(point_upperarm02, axis_upperarm_to_world)
# # 				var node_for_draw = skel_node.get_tree().root.find_child("draw", true, false)
# # 				MobiusDrawer.draw(node_for_draw, v_data, Color.RED, 1, 1)
# #
# # 				var result_behavior = MobiusLocalCore.get_bone_mobius_cone_quaternion(skel_node, "lowerarm01.L", 0, test_deg_swing, axis_upperarm)
# # 				#若從上臂指向小臂，正負 axis_upperarm 都不可用，小臂摺疊的角度和方向錯了。
# # 				#var result_behavior = MobiusLocalCore.get_bone_mobius_cone_quaternion(skel_node, "lowerarm01.L", 0, test_deg_swing, -axis_upperarm)
# # 				skel_node.set_bone_pose_rotation(skel_node.find_bone("lowerarm01.L"), result_behavior)
# # 				test_deg_swing = wrap_720(test_deg_swing + 30)





# #
# # # #
# # 			KEY_4:
# # 				var context = {
# # 					"swing_angle": test_deg_rotate,
# # 					"rotate_angle": 0
# # 				}
# # 				test_deg_rotate = test_deg_rotate + 30
# # 				# 呼叫原子函數（不使用協調器，直接驅動單一骨骼）
# # 				var node_chain = [{"bone_name": "lowerarm01.L"}]
# # 				#MobiusLocalCore.apply_mobius_behavior_lowerarm01(skel_node, context, node_chain)
# # 				var result_behavior = MobiusLocalCore.apply_mobius_behavior_forearm(skel_node, context, node_chain)
# # 				MobiusLocalCore.execute_fk_stack(skel_node, result_behavior)



#
# 			KEY_Q:
# 				MobiusLocalCore.apply_mobius_behavior_full_arm(
# 					skel_node,
# 					touch_context,
# 					my_arm_nodes,
# 					MobiusLocalCore.shoulder_arm_touch_coordinator # 傳入協調邏輯
# 				)

# #
# # 			KEY_W:
# # 				var test_data_arm = {
# # 					"p_val": 45.0,             # 全局夾角意圖 (離中軸 45 度)
# # 					"r_val": 30.0,             # 全局旋角意圖 (相位 30 度)
# # 					"reach_factor": 0.75,      # 你設定的有效打擊距離比例
# # 					"target_name": "nose",     # 小臂指向目標：鼻子
# # 					"speed_sequence": [1.0, 0.9, 0.7, 0.5, 0.3], # 從根部到末端的動力遞減
# # 					"global_speed": 1.0        # 全局速度系數
# # 				}
# #
# # 				var test_arms = [
# # 						{
# # 							"bone_name": "upperarm01.L",
# # 							"speed": 1.0,
# # 							"behavior_type": "shoulder" # 會觸發 55 度肩錐邏輯
# # 						},
# # 						{
# # 							"bone_name": "upperarm02.L",
# # 							"speed": 0.8
# # 						},
# # 						{
# # 							"bone_name": "lowerarm01.L",
# # 							"speed": 1.0,
# # 							"behavior_type": "elbow"    # 會觸發雙中軸「摸鼻子」邏輯
# # 						},
# # 						{
# # 							"bone_name": "lowerarm02.L",
# # 							"speed": 0.8
# # 						},
# # 						{
# # 							"bone_name": "wrist.L",
# # 							"speed": 0.6
# # 						}
# # 					]
# #
# # 				var result_behavior = MobiusLocalCore.apply_mobius_behavior_full_arm(
# # 					skel_node,
# # 					test_data_arm,
# # 					test_arms
# # 					#,MobiusLocalCore.body_to_shoulder_coordinator
# # 				)
# # 				MobiusLocalCore.execute_fk_stack(skel_node, result_behavior)
# #








func wrap_720(value: float) -> float:
	# 1440 是總長度 (720 - (-720))
	# fposmod 確保負數也能正確循環到正數區間
	return fposmod(value + 720.0, 1440.0) - 720.0
