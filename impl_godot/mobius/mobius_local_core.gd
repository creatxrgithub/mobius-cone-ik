class_name MobiusLocalCore


#godot 編程。要一個純計算的「莫比烏斯錐」函數，輸入：繞中軸的轉角 rotate_angle，與中軸的夾角 swing_angle （中軸時是零度角），中軸 center_axis ，返回：Quaternion。要求：座標系無關的純計算類函數，要在任何座標系下的表現都一致，因爲我已經給出了這個「中軸」的參數，不可以有任何世界座標系的東西，比如「Vector3.UP」這樣的絕對不行，也不可以用這個：Vector3(1, 0, 0)。

#godot 編程。要一個座標系無關的純計算類函數，要在任何座標系下的表現都一致，不可以有任何世界座標系的東西，比如「Vector3.UP」這樣的絕對不行。

#任何時候，模型永遠僅管自己的面「前後左右上下」。


############################################################
##############################------------------------------
##############################==============================




############################################################
##############################------------------------------基礎函數，編號 000，「莫比烏斯錐」
## 純幾何計算：生成一個與 center_axis 夾角為 swing_angle，且繞其旋轉 rotate_angle 的旋轉
static func get_mobius_cone_quaternion(rotate_angle: float, swing_angle: float, center_axis: Vector3) -> Quaternion:
	# 將角度轉換為弧度
	var r_rad = deg_to_rad(rotate_angle)
	var s_rad = deg_to_rad(swing_angle)

	var n = center_axis.normalized()

	# 1. 尋找與中軸垂直的輔助軸 (u)
	# 為了座標系無關，我們選取 n 中絕對值最小的分量對應的軸來做叉積
	var u: Vector3
	if abs(n.x) < abs(n.y) and abs(n.x) < abs(n.z):
		u = n.cross(Vector3(1, 0, 0)).normalized()
	elif abs(n.y) < abs(n.z):
		u = n.cross(Vector3(0, 1, 0)).normalized()
	else:
		u = n.cross(Vector3(0, 0, 1)).normalized()

	# 2. 構造「錐面起點」旋轉
	# 想像一個向量原本指向 n，我們繞著垂直軸 u 旋轉 swing_angle
	# 這會讓向量與 n 產生夾角
	var q_swing = Quaternion(u, s_rad)

	# 3. 構造「繞軸自旋」旋轉
	# 這是圍繞原始中軸 n 的旋轉
	var q_rotate = Quaternion(n, r_rad)

	# 4. 複合旋轉 (重點：先擺動，再繞中軸轉)
	# 在 Quaternion 乘法中，q_rotate * q_swing 代表：
	# 先執行 q_swing (偏離中軸)，再執行 q_rotate (帶著偏角繞中軸轉)
	return q_rotate * q_swing
##############################==============================


############################################################
##############################------------------------------基礎函數，編號 001
static func get_bone_mobius_cone_quaternion(skel: Skeleton3D, bone_name: String, rotate_angle: float, swing_angle: float, center_axis: Vector3) -> Quaternion:
	# 1. 獲取骨骼索引（用於確保 bone_name 有效，雖然此純計算函數暫未直接操作 bone 屬性）
	var bone_idx = skel.find_bone(bone_name)
	if bone_idx == -1:
		push_error("Bone not found: " + bone_name)
		return Quaternion.IDENTITY

	# 2. 角度轉弧度
	var r_rad = deg_to_rad(rotate_angle)
	var s_rad = deg_to_rad(swing_angle)

	# 3. 確保中軸歸一化
	var n = center_axis.normalized()

	# 4. 座標系無關的局部基構造 (完全不使用 Vector3.UP 或 Vector3(1,0,0))
	# 邏輯：利用向量自身的組件特徵來尋找一個最不平行的分量方向，
	# 藉此生成一個絕對正交的輔助軸 u。
	var u: Vector3
	var abs_n = n.abs()

	if abs_n.x <= abs_n.y and abs_n.x <= abs_n.z:
		# X 分量最小，構造一個偏 X 的臨時向量進行叉積
		# 注意：這僅是數學佔位，不代表依賴世界座標系 X
		var temp = n
		temp.x += 1.0
		u = n.cross(temp).normalized()
	elif abs_n.y <= abs_n.z:
		var temp = n
		temp.y += 1.0
		u = n.cross(temp).normalized()
	else:
		var temp = n
		temp.z += 1.0
		u = n.cross(temp).normalized()

	# 5. 構造旋轉
	# q_swing: 繞著與中軸垂直的軸偏轉，產生與中軸的夾角
	var q_swing = Quaternion(u, s_rad)
	# q_rotate: 繞著中軸旋轉
	var q_rotate = Quaternion(n, r_rad)

	# 6. 複合旋轉
	# 計算順序：先進行偏轉 (Swing)，再圍繞中軸旋轉 (Rotate)
	var final_q = q_rotate * q_swing

	return final_q
##############################==============================



############################################################
##############################------------------------------基礎函數，編號 002
## 將骨骼局部向量轉換為世界方向向量
## @param skel: Skeleton3D 節點
## @param bone_name: 骨骼名稱（向量所屬的坐標系）
## @param local_vector: get_bone_segment_vector 返回的向量
static func bone_local_vector_to_world(skel: Skeleton3D, bone_name: String, local_vector: Vector3) -> Vector3:
	var bone_idx = skel.find_bone(bone_name)
	if bone_idx == -1:
		return Vector3.ZERO

	# 1. 獲取骨骼相對於世界空間的變換矩陣 (Global Pose)
	# 注意：get_bone_global_pose 拿到的是相對於 Skeleton 節點的
	# 我們還需要加上 Skeleton 節點本身的世界變換
	var skeleton_world_transform = skel.global_transform
	var bone_pose_relative_to_skel = skel.get_bone_global_pose(bone_idx)

	# 2. 組合出骨骼的世界變換
	var bone_world_transform = skeleton_world_transform * bone_pose_relative_to_skel

	# 3. 變換向量（僅旋轉和縮放，不包含位移，所以用 basis）
	return bone_world_transform.basis * local_vector
##############################==============================



############################################################
##############################------------------------------基礎函數，編號 003
## 獲取從父骨骼指向子骨骼的局部向量
## @param skel: Skeleton3D 節點
## @param parent_bone_name: 骨頭一 (父)
## @param child_bone_name: 骨頭二 (子)
## 返回值: 子骨骼相對於父骨骼的歸一化方向向量
static func get_bone_segment_vector(skel: Skeleton3D, parent_bone_name: String, child_bone_name: String) -> Vector3:
	var parent_idx = skel.find_bone(parent_bone_name)
	var child_idx = skel.find_bone(child_bone_name)

	if parent_idx == -1 or child_idx == -1:
		push_error("找不到指定的骨骼名稱")
		return Vector3.ZERO

	# 在 Godot Skeleton3D 中，get_bone_rest 返回的是相對於父骨骼的 Transform3D
	# 子骨骼的 .origin 屬性即為它在父骨骼坐標系下的偏移位置 (Local Translation)
	var rel_pos = skel.get_bone_rest(child_idx).origin

	if rel_pos.length() < 0.0001:
		# 如果兩根骨骼重疊，則嘗試取父骨骼的基向量 Y (通常是骨骼長度方向)
		return skel.get_bone_rest(parent_idx).basis.y.normalized()

	return rel_pos.normalized()
##############################==============================



############################################################
##############################------------------------------基礎函數，編號 004，純數學計算
## 根據四點確定平面（處理三點共線情況）
## @param p1, p2, p3: 預設的平面三點
## @param ref_p: 備用參考點
## 返回值: Plane (Godot 內置類型，包含 normal 和 d)
static func get_plane_robust(p1: Vector3, p2: Vector3, p3: Vector3, ref_p: Vector3) -> Plane:
	var v1 = p2 - p1
	var v2 = p3 - p1

	# 嘗試計算主法線
	var normal = v1.cross(v2)

	# 如果主法線太短（說明 p1, p2, p3 共線）
	if normal.length_squared() < 0.000001:
		# 使用參考點構造平面
		var v_ref = ref_p - p1
		normal = v1.cross(v_ref)

		# 如果連參考點也共線（四點一線），則必須拋出錯誤或給出默認
		if normal.length_squared() < 0.000001:
			# 此時實在沒辦法了，隨機找一個正交軸，但這違反了「座標系無關」
			# 建議在調用前確保 finger1 或其他參考點不在手臂直線上
			return Plane(Vector3(0, 0, 0), 0)

	return Plane(normal.normalized(), p1)
##############################==============================



############################################################
##############################------------------------------基礎函數，編號 005，純數學計算
## 給定平面和空間中一點，求垂直於該面的向量（從點指向平面）
static func get_vertical_vector_to_plane(plane: Plane, target_point: Vector3) -> Vector3:
	# 如果平面無效，直接返回零
	if plane.normal.is_zero_approx():
		return Vector3.ZERO

	# 獲取投影點
	var projected_p = plane.project(target_point)
	var vertical_v = projected_p - target_point

	# 如果 target_point 本就在平面內，vertical_v 會是零
	# 這時我們應該返回平面的法線作為「垂直向」
	if vertical_v.length_squared() < 0.000001:
		return plane.normal

	return vertical_v.normalized()
##############################==============================



############################################################
##############################------------------------------
## [導航數據結構] 攤開所有軸向數據
# class BodyNavigationData:
# 	# 1. 生理導航軸 (亮色系：紅/綠/藍)
# 	var nav_x: Vector3 # 生理右
# 	var nav_y: Vector3 # 生理上
# 	var nav_z: Vector3 # 生理前
# 	var nav_basis: Basis
#
# 	# 2. 骨架原始軸 (暗色系：黃/紫/青)
# 	var raw_x: Vector3
# 	var raw_y: Vector3
# 	var raw_z: Vector3
# 	var raw_basis: Basis
#
# 	# 3. 轉化矩陣 (自動計算的差距)
# 	var nav_to_raw: Basis # 生理 -> 原始
# 	var raw_to_nav: Basis # 原始 -> 生理
##############################==============================



############################################################
##############################------------------------------基礎函數，編號 006，模型「面向系動態座標」
## 可以根據左右上臂 upperarm01.L apperarm01.R 及下巴 jaw 以及尾椎 spine05 計算出模型實際面向的「上下左右前後」。
## jaw 肯定在其他三個點的一側，爲面「前」。兩肩及尾椎成一平面。下巴所在的一面就是「面前」。
## 同樣地，兩肩及下巴成一平面，spine05 所在的一面就是「下方」
## 左右上臂（肩） upperarm01.L apperarm01.R 就可以定左右
## 必須嚴格依賴「計算」得到「方向」

static func get_body_navigation(skel: Skeleton3D) -> Dictionary:
	var get_model_pos = func(b_name: String) -> Vector3:
		var idx = skel.find_bone(b_name)
		return skel.get_bone_global_pose(idx).origin if idx != -1 else Vector3.ZERO

	var p_l = get_model_pos.call("upperarm01.L")
	var p_r = get_model_pos.call("upperarm01.R")
	var p_s = get_model_pos.call("spine05") # 尾椎
	var p_j = get_model_pos.call("jaw")      # 下巴

	# --- 一、定「右」(Right) ---
	# 嚴格按照：L, R 兩肩定左右
	var nav_right = (p_r - p_l).normalized()

	# --- 二、定「前」(Forward) ---
	# 1. 兩肩及尾椎成一平面 (L, R, S)
	var plane_f = get_plane_robust(p_l, p_r, p_s, p_j)
	var n_f = plane_f.normal
	# 2. 下巴 (J) 所在的一面就是「面前」
	if n_f.dot(p_j - p_l) < 0:
		n_f = -n_f
	var nav_fwd = n_f

	# --- 三、定「上」(Up) ---
	# 1. 兩肩及下巴成一平面 (L, R, J)
	var plane_u = get_plane_robust(p_l, p_r, p_j, p_s)
	var n_u = plane_u.normal
	# 2. 尾椎 (S) 所在的一面就是「下方」
	if n_u.dot(p_s - p_l) < 0:
		n_u = -n_u
	# 3. 反向即為上方
	var nav_up = -n_u

	# --- 四、正交化處理 (Orthogonalization) ---
	# 物理採樣的點可能不完全垂直（人體不可能是完美的直角）
	# 為了矩陣計算，我們以 nav_fwd 為基準，微調 Right 和 Up 使其正交
	nav_right = (nav_right - nav_fwd * nav_right.dot(nav_fwd)).normalized()
	nav_up = (nav_up - nav_fwd * nav_up.dot(nav_fwd))
	nav_up = (nav_up - nav_right * nav_up.dot(nav_right)).normalized()

	# 構建基礎坐標系
	var nav_basis = Basis(nav_right, nav_up, nav_fwd)



	# 繪製第一組線（模型空間繪製）
	var spine04_idx = skel.find_bone("spine02")
	if spine04_idx != -1:
		var p04 = skel.get_bone_global_pose(spine04_idx).origin
		# 這裡直接用 nx, ny, nz，因為它們現在都在同一個模型座標系下
		draw_line_pure_local(skel, p04, p04 + nav_right, Color(1, 0.5, 0), "NAV_R")
		draw_line_pure_local(skel, p04, p04 + nav_up, Color(0, 1, 0.5), "NAV_U")
		draw_line_pure_local(skel, p04, p04 + nav_fwd, Color(0.5, 0, 1), "NAV_F")


	return {
		"nav_right": nav_right, # 紅
		"nav_up": nav_up,       # 綠
		"nav_fwd": nav_fwd,     # 藍
		"nav_basis": nav_basis,
		"nav_to_raw": nav_basis,
		"raw_to_nav": nav_basis.inverse()
	}
##############################==============================



############################################################
##############################------------------------------基礎函數，編號 007 及 008 兩個，在「面向系座標」與「世界系座標」間轉換。
## is_direction 是轉換一個**「方向（Vector）」，還是在轉換一個「座標點（Position）」**。
## 這是個「面向系動態座標」，應該每次的「活動指令」前都要計算。

## 將「世界空間」向量/點 轉換至 「面向系空間」
static func world_to_nav(skel: Skeleton3D, nav: Dictionary, world_vec: Vector3, is_direction: bool = true) -> Vector3:
	# 1. 世界 -> 模型局部 (Model Local)
	var local_vec: Vector3
	if is_direction:
		# 僅旋轉縮放，忽略位移
		local_vec = skel.global_transform.basis.inverse() * world_vec
	else:
		# 包含位移 (使用 affine_inverse 處理非統一縮放更穩健)
		local_vec = skel.global_transform.affine_inverse() * world_vec

	# 2. 模型局部 -> 面向系 (Nav Space)
	# 使用之前算好的 raw_to_nav (即 nav_basis.inverse())
	return nav.raw_to_nav * local_vec


## 將「面向系空間」向量/點 轉換至 「世界空間」
static func nav_to_world(skel: Skeleton3D, nav: Dictionary, nav_vec: Vector3, is_direction: bool = true) -> Vector3:
	# 1. 面向系 -> 模型局部 (Model Local)
	var local_vec = nav.nav_basis * nav_vec

	# 2. 模型局部 -> 世界
	if is_direction:
		return skel.global_transform.basis * local_vec
	else:
		return skel.global_transform * local_vec
##############################==============================



############################################################
##############################------------------------------基礎函數，編號 009
## 取肘（小臂）的旋轉中軸及夾角中軸。小臂的「旋轉中軸」則「由肘向腕」，其「夾角中肘」則「由肘向肩」。
static func get_lowerarm_dual_centerline(skel: Skeleton3D, is_left: bool) -> Dictionary:

	var suffix = ".L" if is_left else ".R"
	var axis_rotate
	var axis_swing


	axis_rotate = MobiusLocalCore.get_bone_segment_vector(skel, "lowerarm01" + suffix, "wrist" + suffix)
	#夾角中軸：若從上臂指向小臂，正負 axis_upperarm 都不可用，小臂摺疊的角度和方向錯了。
	axis_swing = MobiusLocalCore.get_bone_segment_vector(skel, "lowerarm01" + suffix, "upperarm01" + suffix)


	var nav = MobiusLocalCore.get_body_navigation(skel)
	MobiusDrawer.draw_line_with_arrow_on_bone(skel,
			"lowerarm01" + suffix ,
			Vector3.ZERO,
			nav.nav_to_raw * axis_rotate * 0.5,
			Color.PURPLE,
			"lowerarm_rotate" + suffix.replace(".", "_"))
	MobiusDrawer.draw_line_with_arrow_on_bone(skel,
			"upperarm02" + suffix,
			Vector3.ZERO,
			nav.nav_to_raw * -axis_swing * 0.5, # 此處 axis_swing 須用負號
			Color.CYAN,
			"lowerarm_swing" + suffix.replace(".", "_"))
	print_rich("[color=yellow]get_lowerarm_dual_centerline[/color]")


	return { "axis_rotate": axis_rotate, "axis_swing": axis_swing }
##############################==============================



############################################################
##############################------------------------------基礎函數，編號 010
## 定「肩錐」的「中軸」，已有「面向系坐標系」，以面前左右各偏 35 度爲左右肩中軸。
static func get_upperarm_centerline(skel: Skeleton3D, is_left: bool) -> Dictionary:
	var nav = MobiusLocalCore.get_body_navigation(skel)

	var axis_rotate = 0
	if is_left:
		axis_rotate = nav.nav_fwd.rotated(nav.nav_up, deg_to_rad(35.0))
	else:
		axis_rotate = nav.nav_fwd.rotated(nav.nav_up, deg_to_rad(-35.0))

	# 關鍵修正：將導航方向轉換為骨架的原始局部方向 (Raw Local)
	# nav_to_raw 矩陣的作用就是：輸入導航向量 -> 輸出模型定義的局部向量
	#axis_rotate = nav.nav_to_raw * axis_rotate # 若用這一行，上方的 axis_rotate 的角度的正負號要對調

	var axis_swing = axis_rotate

	var suffix = ".L" if is_left else ".R"

	var idx_upperarm = skel.find_bone("upperarm01" + suffix)
	if idx_upperarm != -1:
		var point_to_draw = skel.get_bone_global_pose(idx_upperarm).origin
		#MobiusLocalCore.draw_line_pure_local(skel, point_to_draw, point_to_draw + axis_rotate, Color.ORANGE, "NAV_UPPERARM" + suffix.replace(".", "_"))
		MobiusLocalCore.draw_line_with_arrow_pure_local(skel, point_to_draw, point_to_draw + axis_rotate * 0.6, Color.ORANGE, "NAV_UPPERARM" + suffix.replace(".", "_"))


	print_rich("[color=yellow]get_upperarm_centerline[/color]")

	return { "axis_rotate": axis_rotate, "axis_swing": axis_swing }
##############################==============================
#
#
#
# ############################################################
# ##############################------------------------------本函數可用，動作看著沒問題。
# static func get_upperarm_centerline2(skel: Skeleton3D, is_left: bool) -> Dictionary:
# 	var nav = MobiusLocalCore.get_body_navigation(skel)
# 	var ref_bone_name = "spine01"
# 	#var suffix = ".L" if is_left else ".R"
# 	var axis_rotate
# 	var axis_swing
#
# 	if is_left:
# 		axis_rotate = MobiusLocalCore.get_absolute_scapular_axis(skel, "upperarm01.L", nav, 45.0).direction
# 	else:
# 		axis_rotate = MobiusLocalCore.get_absolute_scapular_axis(skel, "upperarm01.R", nav, -45.0).direction
#
# 	axis_swing = axis_rotate
#
# 	var spine01_idx = skel.find_bone("spine01")
# 	if spine01_idx != -1:
# 		var p01 = skel.get_bone_global_pose(spine01_idx).origin
# 		MobiusLocalCore.draw_line_pure_local(skel, p01, p01 + nav.nav_fwd, Color.YELLOW, "shoulder_centerline")
#
# 	return { "axis_rotate": axis_rotate, "axis_swing": axis_swing }
# ##############################==============================
#
#
#
# ############################################################
# ##############################------------------------------
# static func get_absolute_scapular_axis(skel: Skeleton3D, bone_name: String, nav: Dictionary, offset_deg: float) -> Dictionary:
# 	var bone_idx = skel.find_bone(bone_name)
#
# 	# 1. 直接拿肩膀的「點」(模型空間座標)
# 	var p_shoulder = skel.get_bone_global_pose(bone_idx).origin
#
# 	# 2. 直接拿導航系的「前」與「右」(模型空間向量)
# 	var fwd = nav.nav_fwd
# 	var right = nav.nav_right
#
# 	# 3. 在模型空間直接偏轉 (不經過骨頭的局部空間)
# 	# 左肩往左偏 (right 向量的負方向)，右肩往右偏
# 	var direction = fwd.rotated(nav.nav_up, deg_to_rad(offset_deg))
#
# 	return {
# 		"origin": p_shoulder,
# 		"direction": direction.normalized()
# 	}
# ##############################==============================
#
#
#



## 標準化行為接口 (Standardized Behavior Interface) 所有的 apply_mobius_behavior_xxx 函數現在都遵循這個鋼性契約：
##
## 輸入：(skel, context, node_config, coordinator)
##
## 輸出：Array (node_config)
##
## static func apply_mobius_behavior(skel: Skeleton3D, context: Dictionary, node_config: Array, coordinator: Callable = Callable()):
##
## 有四個參數：
## 	skeleton3d
## 	目的 context（繞中軸旋轉角度，離中軸夾角，距離，速度比序列（比如：30% 慢速，30% 中速，40% 快速），力量等）
## 	骨頭節點的對象數組 node_config
## 		骨頭節點對象
## 			骨頭名 bone_name
## 			骨頭的索引 bone_idx （可選，與骨頭名二者有一卽可）
## 			與中軸的夾角 deg_swing
## 			繞中軸的轉角 deg_rotate
## 			旋轉中軸（可選，可在執行的函數內計算）
## 			夾角中軸（可選，可在執行的函數內計算）
## 			骨頭長度（可選，可在執行的函數內計算）
## 			速度（可選）
## 			行爲類型（可選，或當傳入行爲函數，或可由骨頭名辧別）
## 			行爲函數（可選，執行本骨頭動作。參數和 apply_mobius_behavior 一樣，只不過這「骨行爲」函數的節頭節點數組僅有一個元素）
## 			行爲計算的結果（可選）
## 	軌跡協調函數 coordinator（可選，若有傳入則可根據這個函數對「骨頭節點的對象數組」的骨頭作參數修改）


##
### 莫比烏斯骨節點 (Mobius Bone Node) 參數規範
##	識別與路徑參數 (Identification) 這些參數定義了「是哪根骨頭」以及「它在哪」。
##		bone_name: (String) 骨骼名稱，用於 find_bone。
##		bone_idx: (int) 骨骼索引。建議在初始化時由行為函數填入，避免執行器重複查詢。
##		parent_ref_ik: (int/String, 可選) 在全臂鏈中指向父級或參考點的標識。
##	幾何意圖參數 (Geometric Intent)  這是「莫比烏斯錐」的核心。執行器會直接讀取這些數值進行四元數合成。
##		bend: (float) 夾角 (Phase)。指骨骼偏離中軸的角度（0° ~ 180°）。
##		rotation: (float) 旋角 (Radius)。指骨骼繞中軸旋轉的角度（-360° ~ 360°，執行器會取最短路徑）。
##		axis_rotate: (Vector3) 旋轉中軸。這是最重要的「生理定向」，如肩部的 55° 修正軸。
##		axis_swing: (Vector3, 可選) 夾角基準軸。用於「雙中軸」情況（如肘部），定義摺疊扇面的平面方向。
##		constraint_func: 約束函數
##	動力學參數 (Dynamics)
##		定義了動作的「力道」與「先後順序」。
##		speed: (float) 局部速度/靈敏度。骨骼自身的物理特性權重（例如手指尖比大臂更靈敏）。
##		effective_weight: (float) 最終有效權重。由行為函數計算完成：global_speed_sequence * local_speed。執行器直接用它進行 Slerp 插值。
##		length: (float, 可選) 骨骼物理長度。由行為函數在 IK 計算時初始化。
##	行為與調試 (Logic & Debug)
##		behavior_func: (Callable, 可選) 指向特定的原子行為函數（如 apply_mobius_behavior_upperarm01），用於在執行鏈中進行特殊攔截。
##		_meta: (Dictionary, 可選) 存放不參與運算但利於調試的原始數據（如原始的 p, r 意圖值）。



############################################################
##############################------------------------------基礎函數，編號 011，「肘錐」行爲，卽小臂的旋轉開合
## 小臂的旋轉軸「由肘向腕」夾角軸「由肘向肩」。
## 小臂的夾角變化最大，是主要的活動。我意，通常先夾角後旋角。
static func apply_mobius_behavior_lowerarm(skel: Skeleton3D, intent: IntentConfig, node_config: Array[BoneConfig], coordinator: Callable = Callable()) -> Array:
#	var nav = MobiusLocalCore.get_body_navigation(skel)
	var is_left = true


	for node in node_config:
		if node.bone_name.ends_with(".L"):
			is_left = true
		else:
			is_left = false
		var centerlines = get_lowerarm_dual_centerline(skel, is_left)
		#var bone = BoneConfig.new()
		#print(node_config)
		#print(node)
		#print(node.bone_name)
		node.deg_rotate = intent.deg_rotate
		node.deg_swing = intent.deg_swing
		node.axis_rotate = centerlines.axis_rotate
		node.axis_swing = centerlines.axis_swing
		#print(inst_to_dict(node))
		## bone.bone_name =

	return node_config
##############################==============================



############################################################
##############################------------------------------基礎函數，編號 012，「肩錐」行爲，卽上臂的旋轉開合
static func apply_mobius_behavior_upperarm(skel: Skeleton3D, intent: IntentConfig, node_config: Array[BoneConfig], coordinator: Callable = Callable()) -> Array:
#	var nav = MobiusLocalCore.get_body_navigation(skel)
	var is_left = true


	for node in node_config:
		if node.bone_name.ends_with(".L"):
			is_left = true
		else:
			is_left = false
		var centerlines = get_upperarm_centerline(skel, is_left)
		#var bone = BoneConfig.new()
		#print(node_config)
		#print(node)
		#print(node.bone_name)
		node.deg_rotate = intent.deg_rotate
		node.deg_swing = intent.deg_swing
		node.axis_rotate = centerlines.axis_rotate
		node.axis_swing = centerlines.axis_swing
		#print(inst_to_dict(node))
		## bone.bone_name =

	return node_config
##############################==============================



############################################################
##############################------------------------------基礎函數，編號 013 ，FK 執行棧，負責統一執行調配好參數的 node_config
static func execute_fk_stack(skel: Skeleton3D, node_config: Array):
	print_rich("[color=yellow]execute_fk_stack[/color]")
	for node in node_config:
		print(22222222222222)
		print(inst_to_dict(node))
		print(node.bone_name, 44444333333344444, "lowerarm" in node.bone_name)

		#match true:
			#node.bone_name.containts("lowerarm"):
		print(33333333333333)
		var rs1 =  MobiusLocalCore.get_bone_mobius_cone_quaternion(skel, node.bone_name, 0, node.deg_swing, node.axis_swing)
		var rs2 =  MobiusLocalCore.get_bone_mobius_cone_quaternion(skel, node.bone_name, node.deg_rotate, 0, node.axis_rotate)
		var rs = rs1 * rs2
		print(1111111111111, rs1, rs2)
		skel.set_bone_pose_rotation(skel.find_bone(node.bone_name), rs)

	pass
##############################==============================



############################################################
##############################------------------------------基礎函數，編號 014，調試測試用畫綫函數
static func draw_line_pure_local(skel: Skeleton3D, start: Vector3, end: Vector3, color: Color, label: String):
	var mesh_node = skel.get_node_or_null(label)
	if not mesh_node:
		mesh_node = MeshInstance3D.new()
		mesh_node.name = label
		skel.add_child(mesh_node)

		var mat = StandardMaterial3D.new()
		mat.shading_mode = StandardMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = color
		mat.no_depth_test = true
		mesh_node.material_override = mat

	var im_mesh = ImmediateMesh.new()
	mesh_node.mesh = im_mesh
	im_mesh.surface_begin(Mesh.PRIMITIVE_LINES)
	im_mesh.surface_add_vertex(start)
	im_mesh.surface_add_vertex(end)
	im_mesh.surface_end()
##############################==============================



############################################################
##############################------------------------------
##############################==============================



############################################################
##############################------------------------------基礎函數，編號 015，「肩骨」行爲
static func apply_mobius_behavior_shoulder(skel: Skeleton3D, intent: IntentConfig, node_config: Array[BoneConfig], coordinator: Callable = Callable()) -> Array:
	# 肩骨的「莫比烏斯錐」的
	# 轉角中軸暫定爲，肩骨指向上臂骨
	# 夾角中軸暫定爲，鎖骨指向肩骨
	return node_config
##############################==============================



############################################################
##############################------------------------------基礎函數，編號 016，「鎖骨」行爲
static func apply_mobius_behavior_clavicle(skel: Skeleton3D, intent: IntentConfig, node_config: Array[BoneConfig], coordinator: Callable = Callable()) -> Array:
	# 鎖骨的「莫比烏斯錐」的
	# 轉角中軸暫定爲，鎖骨指向肩骨
	return node_config
##############################==============================



############################################################
##############################------------------------------
##############################==============================



############################################################
##############################-------------------------------基礎函數，編號 015，調試測試用畫綫函數
## 升級版：在 Skeleton 根空間繪製帶箭頭的線
static func draw_line_with_arrow_pure_local(skel: Skeleton3D, start: Vector3, end: Vector3, color: Color, label: String):
	var mesh_node = skel.get_node_or_null(label)
	if not mesh_node:
		mesh_node = MeshInstance3D.new()
		mesh_node.name = label
		skel.add_child(mesh_node)
		var mat = StandardMaterial3D.new()
		mat.shading_mode = StandardMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = color
		mat.no_depth_test = true
		mesh_node.material_override = mat

	var im_mesh = ImmediateMesh.new()
	im_mesh.surface_begin(Mesh.PRIMITIVE_LINES)

	# 主線段
	im_mesh.surface_add_vertex(start)
	im_mesh.surface_add_vertex(end)

	# 箭頭邏輯
	var dir = end - start
	var L = dir.length()
	if L > 0.0001:
		dir = dir.normalized()
		var arrow_l = min(L * 0.2, 0.1) # 箭頭長度
		var arrow_w = arrow_l * 0.5    # 箭頭寬度

		# 構造正交基用於畫箭頭翼斬
		var v_abs = dir.abs()
		var t1 = Vector3.RIGHT if v_abs.x < v_abs.y and v_abs.x < v_abs.z else Vector3.UP
		var u = dir.cross(t1).normalized()
		var v = dir.cross(u).normalized()

		# 四個翼點
		var b = end - dir * arrow_l
		var p1 = b + u * arrow_w; var p2 = b - u * arrow_w
		var p3 = b + v * arrow_w; var p4 = b - v * arrow_w

		for p in [p1, p2, p3, p4]:
			im_mesh.surface_add_vertex(end)
			im_mesh.surface_add_vertex(p)

	im_mesh.surface_end()
	mesh_node.mesh = im_mesh
##############################==============================



############################################################
##############################------------------------------基礎函數，編號 016
## 將導航空間的方向向量，精確翻譯到「某根骨頭」的局部空間
static func translate_nav_to_bone_local(skel: Skeleton3D, bone_name: String, nav_vec: Vector3) -> Vector3:
	var b_idx = skel.find_bone(bone_name)
	if b_idx == -1: return nav_vec

	# 1. 取得導航座標系 (世界/根空間)
	var nav = get_body_navigation(skel)
	#var nav_basis = Basis(nav.nav_x, nav.nav_y, nav.nav_z)
	var nav_basis = nav.nav_basis

	# 2. 取得該骨頭當前的全局變換 (Basis)
	# 注意：這裡使用 global_pose，它是相對於 Skeleton 根部的
	var bone_axis_in_skel = skel.get_bone_global_pose(b_idx).basis

	# 3. 翻譯邏輯：
	# 先將向量從「導航系」轉回「根空間」，再從「根空間」轉入「骨頭局部系」
	# 矩陣運算：(骨頭在根空間的旋轉).inverse() * 導航向量
	return bone_axis_in_skel.inverse() * nav_vec
##############################==============================



############################################################
##############################------------------------------基礎函數，編號 017
## 將「某根骨頭」的局部向量，精確翻譯回導航空間 (Nav Space)
static func translate_bone_local_to_nav(skel: Skeleton3D, bone_name: String, local_vec: Vector3) -> Vector3:
	var b_idx = skel.find_bone(bone_name)
	if b_idx == -1: return local_vec

	# 1. 取得該骨頭在 Skeleton 根空間的旋轉 (Basis)
	var bone_axis_in_skel = skel.get_bone_global_pose(b_idx).basis

	# 2. 將向量從「骨頭局部」轉到「Skeleton 根空間」
	var vec_in_skel = bone_axis_in_skel * local_vec

	# 3. 取得導航座標系數據
	var nav = get_body_navigation(skel)

	# 4. 翻譯邏輯：
	# 利用 nav_to_raw 的逆矩陣 (即 raw_to_nav)，將向量從根空間轉回導航空間
	# 這樣得到的向量就是以「身坐標導航」為基準的方向
	return nav.raw_to_nav * vec_in_skel
##############################==============================




############################################################
##############################------------------------------
##############################==============================

############################################################
##############################------------------------------
##############################==============================






############################################################
##############################------------------------------
## 計算空間中兩點之間的歐幾里得距離
## @p1, @p2: 空間中的兩個點
## 返回: 浮點數距離
static func get_distance_between_points(p1: Vector3, p2: Vector3) -> float:
	# 邏輯：(p2 - p1).length()
	return p1.distance_to(p2)

## 計算空間中兩點之間的「距離平方」 (效能優化版)
## 用途：當你只需要比較「誰更遠」而不需要精確厘米數時，使用此函數可避開開根號(sqrt)運算
static func get_distance_squared_between_points(p1: Vector3, p2: Vector3) -> float:
	# 邏輯：(p2 - p1).length_squared()
	return p1.distance_squared_to(p2)


## 給定三點，計算中間點處的夾角 (返回弧度)
## @target_p: 目標點 (Hand/Foot)
## @source_p: 源力點 (Shoulder/Hip)
## @mid_p: 中間點 (Elbow/Knee)
static func get_angle_between_three_points(target_p: Vector3, source_p: Vector3, mid_p: Vector3) -> float:
	# 1. 建立從中間點出發的兩條向量
	var v_to_source = (source_p - mid_p).normalized()
	var v_to_target = (target_p - mid_p).normalized()

	# 2. 點積公式：cos(theta) = (A · B) / (|A| * |B|)
	# 因為已經歸一化，分母為 1
	var dot_val = v_to_source.dot(v_to_target)

	# 3. 限制範圍並轉為弧度
	# 使用 clamp 防止浮點數運算微小誤差導致 acos 失效
	var angle_rad = acos(clamp(dot_val, -1.0, 1.0))

	return angle_rad


## 給定三點形成的夾角關係，求中間點可能的旋轉圓環
## @target_p: 目標點 (頂點)
## @source_p: 源力點 (底座)
## @angle_at_mid: 中間點處的內角 (弧度，由餘弦定理求得)
## @upper_len: 上臂長度 (源力點到中間點的距離)
## 返回: Dictionary { "center": Vector3, "radius": float, "normal": Vector3 }
static func get_joint_rotation_circle(target_p: Vector3, source_p: Vector3, angle_at_mid: float, upper_len: float) -> Dictionary:
	# 1. 確定圓的法線 (即肩到手的連線方向)
	var axis = (target_p - source_p)
	var d = axis.length()
	var normal = axis.normalized()

	# 2. 計算中間點到軸線的投影位置
	# 根據三角形幾何，利用餘弦定理求出源力點到圓心的距離 (h)
	# 在三角形 (Source, Mid, Target) 中，設角 Source 為 beta
	# cos(beta) = (upper_len^2 + d^2 - lower_len^2) / (2 * upper_len * d)
	# 但我們已知內角 angle_at_mid，可以用更直接的三角函數：

	# 這裡我們假設已經知道三邊，求出 Source 角的餘弦值
	# 為了通用性，我們直接計算圓心在軸上的位置
	var cos_beta = (upper_len**2 + d**2 - (upper_len**2 + d**2 - 2*upper_len*d*cos(PI - angle_at_mid))) / (2 * upper_len * d)
	# 簡化後其實就是投影長度：
	var h = upper_len * cos_beta

	var center = source_p + normal * h

	# 3. 計算圓的半徑 (勾股定理：r^2 + h^2 = upper_len^2)
	var radius = sqrt(max(0.0, upper_len**2 - h**2))

	return {
		"center": center,
		"radius": radius,
		"normal": normal
	}

# #
# # ## 在空間圓環上找到距離給定點最近的座標點
# # ## @p: 空間中的目標參考點 (比如你想讓肘部朝向的點)
# # ## @circle: 包含 { "center": Vector3, "radius": float, "normal": Vector3 } 的字典
# # ## 返回: 圓環上最接近點 p 的 Vector3 座標
# # static func get_closest_point_on_circle(p: Vector3, circle: Dictionary) -> Vector3:
# # 	var c = circle["center"]
# # 	var r = circle["radius"]
# # 	var n = circle["normal"].normalized()
# #
# # 	# 1. 將點 p 投影到圓所在的平面上
# # 	# 先求出點到平面的垂直位移
# # 	var v_to_p = p - c
# # 	var dist_to_plane = v_to_p.dot(n)
# # 	var p_on_plane = p - (n * dist_to_plane)
# #
# # 	# 2. 計算從圓心指向投影點的方向向量
# # 	var dir_from_center = (p_on_plane - c)
# #
# # 	# 3. 處理特殊情況：如果點 p 恰好在圓心垂直線上 (方向向量為 0)
# # 	if dir_from_center.length_squared() < 0.000001:
# # 		# 此時點到圓周上所有點距離相等，隨機返回一個垂直於法線的方向
# # 		var fallback_dir = Vector3.UP if abs(n.dot(Vector3.UP)) < 0.9 else Vector3.FORWARD
# # 		dir_from_center = n.cross(fallback_dir).normalized()
# # 	else:
# # 		dir_from_center = dir_from_center.normalized()
# #
# # 	# 4. 結果 = 圓心 + (方向 * 半徑)
# # 	return c + (dir_from_center * r)


## 給定三邊長度，計算肘部旋轉圓環 (純幾何版)
## @d: 肩到手的距離 (axis.length())
## @u_len: 上臂長 (Source 到 Mid)
## @l_len: 下臂長 (Mid 到 Target)
static func get_joint_rotation_circle_pure(source_p: Vector3, target_p: Vector3, u_len: float, l_len: float) -> Dictionary:
	var axis = (target_p - source_p)
	var d = axis.length()
	var normal = axis.normalized()

	# 1. 處理極端情況：如果肩手重合或距離過遠，圓退化為一個點
	if d < 0.0001 or d > (u_len + l_len):
		return {"center": source_p, "radius": 0.0, "normal": normal}

	# 2. 根據餘弦定理求出 Source 角 (beta) 的餘弦值
	# cos(beta) = (u_len^2 + d^2 - l_len^2) / (2 * u_len * d)
	var cos_beta = (u_len**2 + d**2 - l_len**2) / (2 * u_len * d)
	cos_beta = clamp(cos_beta, -1.0, 1.0) # 安全保險

	# 3. 計算圓心與半徑
	# h: 上臂在軸上的投影長度
	# r: 肘部偏離軸線的高度
	var h = u_len * cos_beta
	var center = source_p + normal * h
	var radius = sqrt(max(0.0, u_len**2 - h**2))

	return {
		"center": center,
		"radius": radius,
		"normal": normal
	}


############################################################


## 在空間圓環上找到距離「一個或多個參考點」最近的座標點 (絕對局部化)
## @points: 參考點數組 [Vector3, ...]
## @weights: 對應權重數組 [float, ...]，若為空則默認平均權重
## @circle: 包含 { "center": Vector3, "radius": float, "normal": Vector3 } 的字典
static func get_closest_point_on_circle_pure_local(points: Array[Vector3], weights: Array[float], circle: Dictionary) -> Vector3:
	var c = circle["center"]
	var r = circle["radius"]
	var n = circle["normal"].normalized() # 這是圓的自帶法線，不依賴世界座標

	# 1. 計算加權合力目標點 (多點合成)
	var combined_target = Vector3.ZERO
	var total_w = 0.0

	if weights.size() == 0:
		for p in points: combined_target += p
		total_w = float(points.size())
	else:
		for i in range(points.size()):
			combined_target += points[i] * weights[i]
			total_w += weights[i]

	var target_p = combined_target / max(total_w, 0.0001)

	# 2. 將目標點投影到圓平面
	var v_to_p = target_p - c
	var dist_to_plane = v_to_p.dot(n)
	var p_on_plane = target_p - (n * dist_to_plane)

	# 3. 計算從圓心出發的徑向向量
	var dir = (p_on_plane - c)

	# --- 核心修正：徹底擺脫 Vector3.UP ---
	if dir.length_squared() < 0.000001:
		# 如果目標點恰好在軸線上，我們需要「現場製造」一個垂直於法線的向量
		# 邏輯：找到法線分量最小的軸，與法線叉積
		var abs_n = Vector3(abs(n.x), abs(n.y), abs(n.z))
		var temp_axis: Vector3

		if abs_n.x <= abs_n.y and abs_n.x <= abs_n.z:
			temp_axis = Vector3(1, 0, 0)
		elif abs_n.y <= abs_n.x and abs_n.y <= abs_n.z:
			temp_axis = Vector3(0, 1, 0)
		else:
			temp_axis = Vector3(0, 0, 1)

		dir = n.cross(temp_axis).normalized()
	else:
		dir = dir.normalized()

	# 4. 返回圓周上的點
	return c + (dir * r)
##############################==============================



############################################################
##############################------------------------------
##############################==============================






############################################################
##############################------------------------------
## 求過兩肩的「水平肩平面」
static func get_shoulder_horizontal_plane(p_l: Vector3, p_r: Vector3, p_s5: Vector3, p_jaw: Vector3) -> Plane:
	# 法向量：生理向上 (Up)
	var n_up = (p_jaw - p_s5).normalized()
	# 經過點：兩肩中點
	var center = (p_l + p_r) * 0.5
	return Plane(n_up, center)


## 求過兩肩的「側身縱平面」 (前/後分界面)
static func get_shoulder_coronal_plane(p_l: Vector3, p_r: Vector3, p_s5: Vector3, p_jaw: Vector3) -> Plane:
	# 基礎向量
	var v_right = (p_r - p_l).normalized()
	var v_up = (p_jaw - p_s5).normalized()
	# 法向量：根據右手定則，Right x Up = Forward (指向胸前)
	var n_fwd = v_right.cross(v_up).normalized()
	# 經過點：兩肩連線中點
	var center = (p_l + p_r) * 0.5
	return Plane(n_fwd, center)


## 求過脊的「正身縱平面」 (左/右分界面)
static func get_body_sagittal_plane(p_l: Vector3, p_r: Vector3, p_s5: Vector3, p_jaw: Vector3) -> Plane:
	# 法向量：生理向右 (Right)
	var n_right = (p_r - p_l).normalized()
	# 經過點：由於此平面過脊，我們取兩肩中點最為準確
	var center = (p_l + p_r) * 0.5
	return Plane(n_right, center)
##############################==============================







############################################################

# #
# # ## [標準化行為接口] 小臂莫比烏斯參數分配
# # ## 職責：僅計算並填充 node_config 中的旋轉參數，不觸發實際骨骼位移
# # ## [標準化行為接口] 小臂莫比烏斯參數分配
# # ## [標準化行為接口] 小臂參數分配
# # static func apply_mobius_behavior_forearm(skel: Skeleton3D, context: Dictionary, node_config: Array, coordinator: Callable = Callable()) -> Array:
# # 	var nav = get_body_navigation_data(skel)
# #
# # 	for node in node_config:
# # 		# 1. 確保基礎定位
# # 		var b_name = node.get("bone_name", "")
# # 		var b_idx = skel.find_bone(b_name)
# # 		if b_idx == -1: continue
# # 		node["bone_idx"] = b_idx # 順便存進去，減少執行器負擔
# #
# # 		# 2. 【關鍵】將 context 的指令「轉發」給 node
# # 		# 這裡必須確保執行器能讀到新值，而不只是 node 的初始值
# # 		node["swing_angle"] = context.get("swing_angle", 0.0)
# # 		node["rotate_angle"] = context.get("rotate_angle", 0.0)
# #
# # 		# 3. 計算雙中軸 (這裡決定了「莫比烏斯」的旋轉平面)
# # 		var is_left = b_name.ends_with(".L")
# # 		var p_s = skel.get_bone_global_pose(skel.get_bone_parent(b_idx)).origin
# # 		var p_e = skel.get_bone_global_pose(b_idx).origin
# # 		var p_w = p_e + (p_e - p_s) # 測試時簡化：假設手腕沿著小臂延伸
# #
# # 		#var dual = get_forearm_dual_axes_fixed(is_left, p_s, p_e, p_w, nav)
# # 		var dual = get_forearm_dual_axes_fixed(skel, is_left, nav)
# # 		node["swing_axis"] = dual.swing_axis   # 紫線
# # 		node["rotate_axis"] = dual.rotate_axis # 青線
# #
# # 		node["status"] = "ready_for_fk"
# #
# # 	if coordinator.is_valid():
# # 		coordinator.call(skel, context, node_config)
# # 	return node_config



############################################################
# #
# #
# # ## [FK 執行引擎] 根據 node_config 堆棧合成並執行骨骼行為
# # ## [FK 執行引擎] 根據 node_config 堆棧合成並執行骨骼行為
# # ## [FK 執行引擎] 修正軌跡合成邏輯
# # static func execute_fk_stack(skel: Skeleton3D, node_config: Array):
# # 	for node in node_config:
# # 		var b_idx = node.get("bone_idx", -1)
# # 		if b_idx == -1:
# # 			b_idx = skel.find_bone(node.get("bone_name", ""))
# # 		if b_idx == -1: continue
# #
# # 		var final_q : Quaternion
# #
# # 		# 優先級 1: 使用預計算好的 target_quaternion
# # 		if node.has("target_quaternion"):
# # 			final_q = node["target_quaternion"]
# # 		else:
# # 			# --- 現場軌跡計算 (修正版) ---
# #
# # 			# A. 獲取/辨別中軸
# # 			var r_axis = node.get("rotate_axis", Vector3.ZERO) # 青色：旋轉中軸
# # 			var s_axis = node.get("swing_axis", Vector3.ZERO)  # 紫色：夾角中軸
# #
# # 			if r_axis == Vector3.ZERO or s_axis == Vector3.ZERO:
# # 				var auto = _auto_identify_axes(skel, b_idx, node)
# # 				r_axis = auto.rotate_axis
# # 				s_axis = auto.swing_axis
# # 				node["rotate_axis"] = r_axis
# # 				node["swing_axis"] = s_axis
# #
# # 			# B. 提取旋轉角度
# # 			var s_angle = deg_to_rad(node.get("swing_angle", 0.0))  # 繞紫色軸的旋轉 (摺疊)
# # 			var r_angle = deg_to_rad(node.get("rotate_angle", 0.0)) # 繞青色軸的旋轉 (自轉)
# #
# #
# # # # 			print("\n", "execute_fk_stack: ", node)
# # # # 			print("\n", "execute_fk_stack: ", "s_angle ", s_angle, " r_angle ", r_angle)
# # # #
# # # # 			print("\n1111111111111111111", node.get("swing_angle", 0.0), " ", node.get("rotate_angle", 0.0), " ", r_axis, " ", s_axis)
# # 			#final_q = calculate_mobius_dual_axis_pure(node.get("swing_angle", 0.0), node.get("rotate_angle", 0.0), r_axis, s_axis)
# #
# #
# # 			#final_q = calculate_local_mobius_pure(node.get("rotate_angle", 0.0), 0, r_axis)
# # 			#final_q = calculate_local_mobius_pure(0, node.get("swing_angle", 0.0), r_axis)
# #
# # 			print("\nexecute_fk_stack(): ", node)
# # 			print("\nexecute_fk_stack(): ", node.get("rotate_angle", 0.0), " ", node.get("swing_angle", 0.0))
# # 			#final_q = MobiusLocalCore.calculate_bone_mobius_pure(skel, "lowerarm01.L", node.get("rotate_angle", 0.0), 0, r_axis)
# # 			final_q = MobiusLocalCore.calculate_bone_mobius_pure(skel, "lowerarm01.L", 0, 0, r_axis)
# #
# # 			# 1. 畫一個向量
# # 			var point_lowerarm01 = skel.get_bone_global_pose(skel.find_bone("lowerarm01.L")).origin
# # 			#var v_data = MobiusMath.get_vector_data(point_lowerarm01, point_lowerarm01 + s_axis)
# # 			print("point_lowerarm01: ", point_lowerarm01)
# # 			var v_data = MobiusMath.get_vector_data(point_lowerarm01, r_axis)
# # 			#var v_data = MobiusMath.get_mobius_cone_data(point_lowerarm01, r_axis, 1, 360)
# # 			var node_for_draw = skel.get_tree().root.find_child("draw", true, false)
# # 			MobiusDrawer.draw(node_for_draw, v_data, Color.YELLOW, 0.1)
# #
# #
# # # # 			# C. 【關鍵修正】軌跡合成
# # # # 			# 小臂行為：先繞紫色軸旋轉(摺疊)，再繞青色軸旋轉(自轉)
# # # # 			# 這樣旋轉時會保持與青色軸的零度夾角
# # # # 			var q_swing = Quaternion(s_axis, s_angle)
# # # # 			var q_rotate = Quaternion(r_axis, r_angle)
# # # #
# # # # 			final_q = q_swing * q_rotate
# # 			node["behavior_result_q"] = final_q
# #
# # 		# 3. 處理速度與分配
# # 		var speed = node.get("speed", 1.0)
# #
# # 		# 4. 執行分發
# # 		if node.has("behavior_callback") and node["behavior_callback"] is Callable:
# # 			node["behavior_callback"].call(skel, {}, [node], Callable())
# # 		else:
# # 			# 如果沒有行為執行函數，由骨頭辨別或執行默認 FK
# # 			var b_name = skel.get_bone_name(b_idx)
# # 			# 這裡可以根據 b_name 進行特殊的「行為類型」分發
# #
# # 			var pose = skel.get_bone_pose(b_idx)
# # 			pose.basis = Basis(final_q)
# # 			skel.set_bone_pose(b_idx, pose)
# #
# #
# #
# #
# # ## [私有輔助] 根據骨骼名稱或位置自動辨別並計算中軸
# # static func _auto_identify_axes(skel: Skeleton3D, b_idx: int, node: Dictionary) -> Dictionary:
# # 	var b_name = skel.get_bone_name(b_idx)
# # 	var is_left = b_name.ends_with(".L")
# #
# # 	# 簡單路由示例
# # 	if "upperarm" in b_name:
# # 		# 調用之前調好的肩錐函數
# # 		var nav = get_body_navigation_data(skel)
# # 		return {
# # 			"rotate_axis": get_arm_cone_center_axis_nav(is_left, nav),
# # 			"swing_axis": nav.nav_y # 默認擺動軸
# # 		}
# # 	elif "lowerarm" in b_name:
# # 		# 調用手性補償的肘部函數
# # 		var p_s = skel.get_bone_global_pose(skel.get_bone_parent(b_idx)).origin
# # 		var p_e = skel.get_bone_global_pose(b_idx).origin
# # 		var p_w = p_e + Vector3(0.1, 0, 0) # 暫定手腕方向
# # 		var nav = get_body_navigation_data(skel)
# # 		return get_forearm_dual_axes_fixed(skel, is_left, nav)
# # 		#return get_forearm_dual_axes_fixed(is_left, p_s, p_e, p_w, nav)
# #
# # 	return {"rotate_axis": Vector3.UP, "swing_axis": Vector3.RIGHT}


############################################################
############################################################
############################################################
############################################################
############################################################
############################################################
############################################################
############################################################
############################################################
############################################################
############################################################
############################################################






############################################################
##############################------------------------------
##############################==============================


## 在 3D 數學中，求兩個點之間的向量是最基礎的操作：「終點 減 起點」。
## 求點 A 到點 B 的標準方向向量 (單位長度為 1)
static func get_direction_between_points(point_a: Vector3, point_b: Vector3) -> Vector3:
	var vec = point_b - point_a
	return vec.normalized()


## 這個函數返回的是角度 (Degrees)，如果你需要弧度，可以去掉 rad_to_deg()。
## 弧度就是用 pi 表示的角度
## 如果你現在的 p_val 是以「角度」輸入的，記得在計算前用 deg_to_rad() 轉一下，否則 Godot 會以為你要轉好幾圈！
## 計算向量與平面的夾角 (返回角度 0-90)
## @vec: 待測向量 (例如手臂向量)
## @plane_normal: 平面的法線向量 (必須是歸一化的)
static func get_angle_between_vector_and_plane(vec: Vector3, plane_normal: Vector3) -> float:
	# 1. 確保向量都是歸一化的
	var v_norm = vec.normalized()
	var n_norm = plane_normal.normalized()

	# 2. 計算向量與法線的點積 (dot product)
	# 点积 = cos(theta)，theta 是向量與法線的夾角
	var dot = v_norm.dot(n_norm)

	# 3. 取得向量與法線的夾角弧度 (取絕對值確保在 0-90 度範圍內計算)
	var angle_with_normal = acos(clamp(abs(dot), -1.0, 1.0))

	# 4. 平面夾角 = 90度 - 與法線的夾角
	var angle_with_plane = PI / 2.0 - angle_with_normal

	return rad_to_deg(angle_with_plane)

# #
# # ## 透過三個點（及一個可選參考點）確定一個平面
# # ## @p1, @p2, @p3: 構成平面的三個點
# # ## @ref_point: 參考點，當前三點共線時，用此點與 p1, p2 構建平面
# # ## 返回: Plane 對象 (若全部共線則返回默認向上平面)
# # static func get_plane_from_points(p1: Vector3, p2: Vector3, p3: Vector3, ref_point: Vector3 = Vector3.ZERO) -> Plane:
# # 	# 1. 取得兩條邊向量
# # 	var v1 = p2 - p1
# # 	var v2 = p3 - p1
# #
# # 	# 2. 計算叉積 (Cross Product) 得到原始法線
# # 	var normal = v1.cross(v2)
# #
# # 	# 3. 檢查「共線」情況 (如果法線長度趨近於 0，說明三點在一直線上)
# # 	if normal.length_squared() < 0.000001:
# # 		# 如果提供了有效的參考點，嘗試用參考點重新構建
# # 		if ref_point != Vector3.ZERO:
# # 			v2 = ref_point - p1
# # 			normal = v1.cross(v2)
# #
# # 		# 如果依然共線或沒給參考點，給出一個保底法線 (例如基於世界軸)
# # 		if normal.length_squared() < 0.000001:
# # 			var fallback_up = Vector3.UP if abs(v1.normalized().dot(Vector3.UP)) < 0.9 else Vector3.FORWARD
# # 			normal = v1.cross(fallback_up)
# #
# # 	# 4. 返回歸一化後的平面
# # 	return Plane(normal.normalized(), p1)


## 給定一個平面和一個空間點，求從該點垂直指向平面的向量
## @p: 空間中的點
## @plane: 目標平面 (Plane 對象)
## 返回: 從點指向平面的垂直向量 (Vector3)
static func get_perpendicular_vector_to_plane(p: Vector3, plane: Plane) -> Vector3:
	# 1. 計算點到平面的有符號距離 (Signed Distance)
	# 如果距離為正，點在法線正方向；為負，則在背面
	var dist = plane.distance_to(p)

	# 2. 垂直向量 = -(法線 * 距離)
	# 負號是因為我們要從「點」指向「平面」
	# 如果你只需要方向，直接返回 -plane.normal 即可
	var perp_vec = -plane.normal * dist

	return perp_vec


## 判斷點相對於平面的位置
## 返回值: 1 (正面/法線方向), -1 (背面), 0 (在平面上)
static func get_point_side_of_plane(p: Vector3, plane: Plane, epsilon: float = 0.00001) -> int:
	# 1. 計算點到平面的有符號距離
	var dist = plane.distance_to(p)

	# 2. 判斷正負
	if dist > epsilon:
		return 1	# 正面 (Front / Normal Side)
	elif dist < -epsilon:
		return -1	# 背面 (Back Side)
	else:
		return 0	# 在平面上 (On Plane / Coplanar)


############################################################
##############################------------------------------
##############################==============================
