# mobius_math.gd
class_name MobiusMath

# 內部工具：構造絕對正交基
static func _get_basis(n: Vector3) -> Array[Vector3]:
	var m = n.normalized()
	var abs_v = Vector3(abs(m.x), abs(m.y), abs(m.z))
	var v_temp = Vector3(1,0,0) if abs_v.x < abs_v.y and abs_v.x < abs_v.z else (Vector3(0,1,0) if abs_v.y < abs_v.z else Vector3(0,0,1))
	var tx = m.cross(v_temp).normalized()
	var ty = m.cross(tx).normalized()
	return [tx, ty]

static func get_vector_data(start: Vector3, vec: Vector3) -> PackedVector3Array:
	var pts = PackedVector3Array()
	var end = start + vec
	var n = vec.normalized()
	var basis = _get_basis(n)
	var h_size = vec.length() * 0.15
	pts.append(start); pts.append(end)
	for v in [basis[0], -basis[0], basis[1], -basis[1]]:
		pts.append(end - n * h_size + v * (h_size * 0.5)); pts.append(end)
	return pts

static func get_sphere_data(center: Vector3, radius: float, segs: int = 12) -> PackedVector3Array:
	var pts = PackedVector3Array()
	for i in range(segs + 1):
		var phi = PI * i / segs
		for j in range(segs + 1):
			var theta = TAU * j / segs
			var p = Vector3(sin(phi)*cos(theta), cos(phi), sin(phi)*sin(theta)) * radius
			if j > 0:
				var p_p = Vector3(sin(phi)*cos(TAU*(j-1)/segs), cos(phi), sin(phi)*sin(TAU*(j-1)/segs)) * radius
				pts.append(center + p_p); pts.append(center + p)
			if i > 0:
				var p_p = Vector3(sin(PI*(i-1)/segs)*cos(theta), cos(PI*(i-1)/segs), sin(PI*(i-1)/segs)*sin(theta)) * radius
				pts.append(center + p_p); pts.append(center + p)
	return pts

static func get_arc_data(center: Vector3, axis: Vector3, radius: float, angle: float, is_pie: bool = false) -> PackedVector3Array:
	var pts = PackedVector3Array()
	var basis = _get_basis(axis)
	var last_p = center + basis[0] * radius
	if is_pie: pts.append(center); pts.append(last_p)
	for i in range(1, 33):
		var curr_p = center + Quaternion(axis.normalized(), angle * i / 32.0) * (basis[0] * radius)
		pts.append(last_p); pts.append(curr_p); last_p = curr_p
	if is_pie: pts.append(last_p); pts.append(center)
	return pts

static func get_plane_data(center: Vector3, normal: Vector3, size: Vector2) -> PackedVector3Array:
	var pts = PackedVector3Array()
	var basis = _get_basis(normal)
	var hx = basis[0] * (size.x / 2.0); var hy = basis[1] * (size.y / 2.0)
	pts.append_array([center-hx-hy, center+hx-hy, center+hx-hy, center+hx+hy, center+hx+hy, center-hx+hy, center-hx+hy, center-hx-hy])
	return pts
#
# static func get_mobius_cone_data(center: Vector3, axis: Vector3, length: float, max_swing: float) -> PackedVector3Array:
# 	var pts = PackedVector3Array()
# 	var n = axis.normalized(); var basis = _get_basis(n)
# 	for i in range(48):
# 		var r = (float(i)/48.0)*TAU
# 		var q = Quaternion(n, r) * Quaternion(basis[0], max_swing * cos(r/2.0))
# 		pts.append(center); pts.append(center + q * (n * length))
# 	return pts
#
#

# MobiusMath.gd

## 純幾何計算：生成莫比烏斯錐的頂點數據
## [param length]: 錐體的長度
## [param max_swing_deg]: 最大擺動角度 (角度制，函數內會轉弧度)
static func get_mobius_cone_data(center: Vector3, axis: Vector3, length: float, max_swing_deg: float) -> PackedVector3Array:
	var pts = PackedVector3Array()
	var n = axis.normalized()
	if n.length_squared() < 0.0001: return pts

	# 1. 取得內生正交基 (不使用任何 Vector3.UP 或 Vector3(1,0,0))
	var abs_x = abs(n.x)
	var abs_y = abs(n.y)
	var abs_z = abs(n.z)
	var lateral: Vector3
	if abs_x < abs_y and abs_x < abs_z:
		lateral = Vector3(0.0, -n.z, n.y).normalized()
	elif abs_y < abs_z:
		lateral = Vector3(-n.z, 0.0, n.x).normalized()
	else:
		lateral = Vector3(-n.y, n.x, 0.0).normalized()

	var max_swing_rad = deg_to_rad(max_swing_deg)
	var segments = 48 # 線段數量，決定錐面的精細度

	for i in range(segments):
		# rotate_angle 從 0 到 TAU (2PI)
		var r_ang = (float(i) / segments) * TAU

		# 莫比烏斯特性：擺動角隨旋轉半週期變化
		# 這樣轉一圈時，錐面會扭轉
		var current_swing = max_swing_rad * cos(r_ang / 2.0)

		# 2. 計算該角度下的四元數
		var q_swing = Quaternion(lateral, current_swing)
		var q_rotate = Quaternion(n, r_ang)
		var final_q = q_rotate * q_swing

		# 3. 計算邊緣點
		var edge_point = center + (final_q * n) * length

		# 4. 繪製線條：從中心點連向邊緣點 (這才叫錐)
		pts.append(center)
		pts.append(edge_point)

		# (可選) 也可以連起邊緣點形成底圓
		# var next_r = (float(i+1) / segments) * TAU
		# ... 計算下一個點並 append ...

	return pts







# mobius_math.gd 擴展

## 將 Godot 的 Plane 對象轉換為線框頂點數據
## @param p: Godot 原生 Plane
## @param size: 顯示的大小 (長寬)
## @param subdivisions: 網格細分數量 (預設 1，僅外框；若 > 1 則有內部網格)
static func get_plane_data_from_native(p: Plane, size: float = 2.0, subdivisions: int = 1) -> PackedVector3Array:
	var pts = PackedVector3Array()
	var n = p.normal

	# 1. 找到平面上的一個中心點 (距離原點最近的點)
	var center = n * p.d

	# 2. 構造內生正交基 (絕對座標系無關，不使用 Vector3.UP)
	var abs_x = abs(n.x); var abs_y = abs(n.y); var abs_z = abs(n.z)
	var axis_u: Vector3
	if abs_x < abs_y and abs_x < abs_z:
		axis_u = Vector3(0.0, -n.z, n.y).normalized()
	elif abs_y < abs_z:
		axis_u = Vector3(-n.z, 0.0, n.x).normalized()
	else:
		axis_u = Vector3(-n.y, n.x, 0.0).normalized()
	var axis_v = n.cross(axis_u).normalized()

	# 3. 生成網格線
	var half_size = size * 0.5
	var step = size / float(subdivisions)

	for i in range(subdivisions + 1):
		var offset = -half_size + i * step
		# 橫向線
		pts.append(center + axis_u * -half_size + axis_v * offset)
		pts.append(center + axis_u * half_size + axis_v * offset)
		# 縱向線
		pts.append(center + axis_u * offset + axis_v * -half_size)
		pts.append(center + axis_u * offset + axis_v * half_size)

	return pts





# mobius_math.gd

## 以特定點為中心繪製平面網格
## @param center: 平面的中心點座標 (Vector3)
## @param normal: 平面的法線方向 (Vector3)
## @param size: 平面的邊長
## @param subdivisions: 網格細分程度
static func get_plane_data_at_point(center: Vector3, normal: Vector3, size: float = 2.0, subdivisions: int = 4) -> PackedVector3Array:
	var pts = PackedVector3Array()
	var n = normal.normalized()

	if n.length_squared() < 0.0001: return pts

	# 1. 構造內生正交基 (與之前一致，確保座標系無關且不使用硬編碼軸)
	var abs_x = abs(n.x); var abs_y = abs(n.y); var abs_z = abs(n.z)
	var axis_u: Vector3
	if abs_x < abs_y and abs_x < abs_z:
		axis_u = Vector3(0.0, -n.z, n.y).normalized()
	elif abs_y < abs_z:
		axis_u = Vector3(-n.z, 0.0, n.x).normalized()
	else:
		axis_u = Vector3(-n.y, n.x, 0.0).normalized()
	var axis_v = n.cross(axis_u).normalized()

	# 2. 生成網格頂點
	var half_size = size * 0.5
	var step = size / float(subdivisions)

	for i in range(subdivisions + 1):
		var offset = -half_size + i * step
		# 橫向線條
		pts.append(center + axis_u * -half_size + axis_v * offset)
		pts.append(center + axis_u * half_size + axis_v * offset)
		# 縱向線條
		pts.append(center + axis_u * offset + axis_v * -half_size)
		pts.append(center + axis_u * offset + axis_v * half_size)

	return pts







# mobius_math.gd

## 以特定點為中心繪製「有格點」的平面網格
## @param p: Plane 對象 (僅取其 normal)
## @param center: 指定的中心點 (Vector3)
## @param size: 平面的總邊長
## @param grid_count: 每一邊的格子數量 (例如 4 代表 4x4 網格)
static func get_plane_grid_at_point(p: Plane, center: Vector3, size: float = 2.0, grid_count: int = 4) -> PackedVector3Array:
	var pts = PackedVector3Array()
	var n = p.normal.normalized()

	if n.length_squared() < 0.0001: return pts

	# 1. 構造內生正交基 (絕對不使用 Vector3.UP)
	var abs_x = abs(n.x); var abs_y = abs(n.y); var abs_z = abs(n.z)
	var axis_u: Vector3
	if abs_x < abs_y and abs_x < abs_z:
		axis_u = Vector3(0.0, -n.z, n.y).normalized()
	elif abs_y < abs_z:
		axis_u = Vector3(-n.z, 0.0, n.x).normalized()
	else:
		axis_u = Vector3(-n.y, n.x, 0.0).normalized()
	var axis_v = n.cross(axis_u).normalized()

	# 2. 計算步進
	var half_size = size * 0.5
	var step = size / float(grid_count)

	# 3. 生成網格線 (每一條線由兩個點組成)
	for i in range(grid_count + 1):
		var offset = -half_size + i * step

		# --- 縱向線條 (沿著 axis_v 方向延伸，在 axis_u 上偏移) ---
		var v_start = center + (axis_u * offset) + (axis_v * -half_size)
		var v_end = center + (axis_u * offset) + (axis_v * half_size)
		pts.append(v_start)
		pts.append(v_end)

		# --- 橫向線條 (沿著 axis_u 方向延伸，在 axis_v 上偏移) ---
		var h_start = center + (axis_v * offset) + (axis_u * -half_size)
		var h_end = center + (axis_v * offset) + (axis_u * half_size)
		pts.append(h_start)
		pts.append(h_end)

	return pts






# mobius_math.gd

## 生成莫比烏斯錐的面數據 (用於繪製曲面)
## 返回一個字典，包含頂點陣列和三角形索引
static func get_mobius_cone_mesh_data(center: Vector3, axis: Vector3, length: float, max_swing_deg: float, segments: int = 64) -> Dictionary:
	var vertices = PackedVector3Array()
	var n = axis.normalized()
	#var basis = get_intrinsic_basis(n) # 使用之前的無基準軸正交基函數
	var basis = _get_basis(n)

	var max_swing_rad = deg_to_rad(max_swing_deg)

	# 0. 添加中心點 (索引 0)
	vertices.append(center)

	# 1. 生成邊緣點
	for i in range(segments):
		var r_ang = (float(i) / segments) * TAU
		var current_swing = max_swing_rad * cos(r_ang * 0.5) # 莫比烏斯週期性

		var q = Quaternion(n, r_ang) * Quaternion(basis[0], current_swing)
		vertices.append(center + (q * n) * length)

	# 2. 生成索引 (正面：順時針 / 反面：逆時針)
	var indices_front = PackedInt32Array()
	var indices_back = PackedInt32Array()

	for i in range(1, segments + 1):
		var next = i + 1
		if next > segments: next = 1 # 閉合環

		# 正面索引 (0 -> i -> next)
		indices_front.append(0)
		indices_front.append(i)
		indices_front.append(next)

		# 背面索引 (0 -> next -> i) 翻轉法線
		indices_back.append(0)
		indices_back.append(next)
		indices_back.append(i)

	return {"vertices": vertices, "front": indices_front, "back": indices_back}




# # # mobius_math.gd
# # class_name MobiusMath
# #
# # ## 【關鍵】內生正交基構造 (完全不使用 Vector3.UP/RIGHT/FORWARD)
# # static func get_intrinsic_basis(n: Vector3) -> Array[Vector3]:
# # 	var unit_n = n.normalized()
# # 	# 尋找 n 中絕對值最小的分量，繞其旋轉 90 度構造垂線
# # 	var abs_x = abs(unit_n.x)
# # 	var abs_y = abs(unit_n.y)
# # 	var abs_z = abs(unit_n.z)
# #
# # 	var v_temp: Vector3
# # 	if abs_x < abs_y and abs_x < abs_z:
# # 		v_temp = Vector3(1, 0, 0)
# # 	elif abs_y < abs_z:
# # 		v_temp = Vector3(0, 1, 0)
# # 	else:
# # 		v_temp = Vector3(0, 0, 1)
# #
# # 	var tangent = unit_n.cross(v_temp).normalized()
# # 	var bitangent = unit_n.cross(tangent).normalized()
# # 	return [tangent, bitangent]
# #
# # ## --- 幾何計算函數 (僅計算頂點) ---
# #
# # static func get_vector_data(start: Vector3, vec: Vector3) -> PackedVector3Array:
# # 	var pts = PackedVector3Array()
# # 	var end = start + vec
# # 	var n = vec.normalized()
# # 	var basis = get_intrinsic_basis(n)
# # 	var h_size = vec.length() * 0.15
# # 	pts.append(start); pts.append(end)
# # 	for v in [basis[0], -basis[0], basis[1], -basis[1]]:
# # 		pts.append(end - n * h_size + v * (h_size * 0.5)); pts.append(end)
# # 	return pts
# #
# # static func get_sphere_data(center: Vector3, radius: float, segs: int = 12) -> PackedVector3Array:
# # 	var pts = PackedVector3Array()
# # 	# 這裡使用內生基準軸來畫經緯線，確保在任何旋轉下一致
# # 	var b = get_intrinsic_basis(Vector3(0, 1, 0)) # 內部局部基準
# # 	for i in range(segs + 1):
# # 		var phi = PI * i / segs
# # 		for j in range(segs + 1):
# # 			var theta = TAU * j / segs
# # 			var p = Vector3(sin(phi)*cos(theta), cos(phi), sin(phi)*sin(theta)) * radius
# # 			if j > 0:
# # 				var p_prev = Vector3(sin(phi)*cos(TAU*(j-1)/segs), cos(phi), sin(phi)*sin(TAU*(j-1)/segs)) * radius
# # 				pts.append(center + p_prev); pts.append(center + p)
# # 	return pts
# #
# # static func get_arc_data(center: Vector3, axis: Vector3, radius: float, angle: float, is_pie: bool = false) -> PackedVector3Array:
# # 	var pts = PackedVector3Array()
# # 	var basis = get_intrinsic_basis(axis)
# # 	var segs = 32
# # 	var last_p = center + basis[0] * radius
# # 	if is_pie: pts.append(center); pts.append(last_p)
# # 	for i in range(1, segs + 1):
# # 		var curr_p = center + Quaternion(axis.normalized(), angle * i / segs) * (basis[0] * radius)
# # 		pts.append(last_p); pts.append(curr_p); last_p = curr_p
# # 	if is_pie: pts.append(last_p); pts.append(center)
# # 	return pts
# #
# # static func get_plane_data(center: Vector3, normal: Vector3, size: Vector2) -> PackedVector3Array:
# # 	var pts = PackedVector3Array()
# # 	var basis = get_intrinsic_basis(normal)
# # 	var hx = basis[0] * (size.x / 2.0)
# # 	var hy = basis[1] * (size.y / 2.0)
# # 	pts.append(center - hx - hy); pts.append(center + hx - hy)
# # 	pts.append(center + hx - hy); pts.append(center + hx + hy)
# # 	pts.append(center + hx + hy); pts.append(center - hx + hy)
# # 	pts.append(center - hx + hy); pts.append(center - hx - hy)
# # 	return pts
# #
# # static func get_mobius_cone_data(center: Vector3, axis: Vector3, length: float, max_swing: float) -> PackedVector3Array:
# # 	var pts = PackedVector3Array()
# # 	var n = axis.normalized()
# # 	var basis = get_intrinsic_basis(n)
# # 	var segs = 40
# # 	for i in range(segs):
# # 		var rot = (float(i) / segs) * TAU
# # 		var swing = max_swing * cos(rot / 2.0)
# # 		var q = Quaternion(n, rot) * Quaternion(basis[0], swing)
# # 		pts.append(center); pts.append(center + q * (n * length))
# # 	return pts
