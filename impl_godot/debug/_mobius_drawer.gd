# mobius_drawer.gd
class_name MobiusDrawer


############################################################
##############################------------------------------
static var _line_shader: RID = RID()

static func draw(caller: Node, vertices: PackedVector3Array, color: Color, width: float = 1.0, duration: float = 0.0):
	if vertices.size() < 2 or not caller.is_inside_tree(): return

	var rs = RenderingServer
	var world = caller.get_tree().root.get_world_3d().get_scenario()

	if not _line_shader.is_valid():
		_line_shader = rs.shader_create()
		rs.shader_set_code(_line_shader, """
			shader_type spatial;
			render_mode unshaded, blend_mix, depth_test_disabled;
			uniform vec4 albedo : source_color;
			void fragment() {
				ALBEDO = albedo.rgb;
				ALPHA = albedo.a;
			}
		""")

	var mesh = rs.mesh_create()
	var mat = rs.material_create()
	var ins = rs.instance_create()

	rs.material_set_shader(mat, _line_shader)
	rs.material_set_param(mat, "albedo", color)

	var arrays = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	rs.mesh_add_surface_from_arrays(mesh, rs.PRIMITIVE_LINES, arrays)

	rs.instance_set_base(ins, mesh)
	rs.instance_set_scenario(ins, world)
	rs.instance_geometry_set_material_override(ins, mat)

	if duration > 0:
		caller.get_tree().create_timer(duration).timeout.connect(
			func():
				rs.free_rid(ins)
				rs.free_rid(mesh)
				rs.free_rid(mat)
		)
##############################==============================



############################################################
##############################------------------------------
##############################==============================



############################################################
##############################------------------------------
## 緩存一個極簡的雙面 Shader，支持透明度與自定義顏色
static var _double_sided_shader: RID = RID()

static func draw_double_sided_cone(
	caller: Node,
	data: Dictionary,
	color_front: Color,
	color_back: Color,
	duration: float = 0.0
):
	if data.vertices.size() < 3 or not caller.is_inside_tree(): return

	var rs = RenderingServer
	var world = caller.get_tree().root.get_world_3d().get_scenario()

	# 1. 確保 Shader 存在 (只創建一次)
	if not _double_sided_shader.is_valid():
		_double_sided_shader = rs.shader_create()
		# 寫一段 Spatial Shader：無光照，混合模式(支持透明)，不剔除面( cull_disabled )
		# 並將頂點顏色 (COLOR) 傳遞給片段著色器 (ALBEDO/ALPHA)
		rs.shader_set_code(_double_sided_shader, """
			shader_type spatial;
			render_mode unshaded, blend_mix, cull_disabled;
			void fragment() {
				ALBEDO = COLOR.rgb;
				ALPHA = COLOR.a;
			}
		""")

	# 2. 創建 Mesh 與基礎材質
	var mesh = rs.mesh_create()
	var mat = rs.material_create()
	rs.material_set_shader(mat, _double_sided_shader)

	# 3. 建立正面 Surface
	var arr_f = []
	arr_f.resize(Mesh.ARRAY_MAX)
	arr_f[Mesh.ARRAY_VERTEX] = data.vertices
	arr_f[Mesh.ARRAY_INDEX] = data.front

	# 為正面準備頂點顏色
	var colors_f = PackedColorArray(); colors_f.resize(data.vertices.size()); colors_f.fill(color_front)
	arr_f[Mesh.ARRAY_COLOR] = colors_f

	# 裝載正面三角形
	rs.mesh_add_surface_from_arrays(mesh, rs.PRIMITIVE_TRIANGLES, arr_f)

	# 4. 建立背面 Surface
	var arr_b = []
	arr_b.resize(Mesh.ARRAY_MAX)
	arr_b[Mesh.ARRAY_VERTEX] = data.vertices
	arr_b[Mesh.ARRAY_INDEX] = data.back

	# 為背面準備頂點顏色
	var colors_b = PackedColorArray(); colors_b.resize(data.vertices.size()); colors_b.fill(color_back)
	arr_b[Mesh.ARRAY_COLOR] = colors_b

	# 裝載背面三角形 (由於索引已反轉，法線會朝內)
	rs.mesh_add_surface_from_arrays(mesh, rs.PRIMITIVE_TRIANGLES, arr_b)

	# 5. 實例化
	var ins = rs.instance_create()
	rs.instance_set_base(ins, mesh)
	rs.instance_set_scenario(ins, world)

	# 重要：強制覆蓋材質到實例上
	rs.instance_geometry_set_material_override(ins, mat)

	# 6. 自動清理
	if duration > 0:
		caller.get_tree().create_timer(duration).timeout.connect(
			func():
				rs.free_rid(ins)
				rs.free_rid(mesh)
				rs.free_rid(mat)
		)
##############################==============================



############################################################
##############################------------------------------
## 在「骨骼」根空間繪製線段 (支持世界轉換)
## @vertices: 相對於 Skeleton 節點的局部座標數組
static func draw_to_skeleton(
	skeleton: Skeleton3D,
	vertices: PackedVector3Array,
	color: Color = Color.WHITE,
	duration: float = 0.0
):
	if vertices.size() < 2 or not skeleton.is_inside_tree(): return

	# 關鍵：將「骨架空間」的點轉換為「世界空間」
	var world_vertices = PackedVector3Array()
	var global_xform = skeleton.global_transform

	for v in vertices:
		world_vertices.append(global_xform * v)

	# 直接調用你現有的 RenderingServer draw 函數
	draw(skeleton, world_vertices, color, 1.0, duration)
##############################==============================



############################################################
##############################------------------------------
## 在「骨骼」根空間繪製莫比烏斯錐或平面
## @data: 包含 vertices, front, back 索引的字典
static func draw_geometry_to_skeleton(
	skeleton: Skeleton3D,
	data: Dictionary,
	color_front: Color,
	color_back: Color,
	duration: float = 0.0
):
	if not data.has("vertices") or data.vertices.size() < 3: return

	# 轉換頂點到世界空間
	var world_data = data.duplicate()
	var world_verts = PackedVector3Array()
	var xform = skeleton.global_transform

	for v in data.vertices:
		world_verts.append(xform * v)

	world_data.vertices = world_verts

	# 調用你現有的 RenderingServer 雙面繪製函數
	draw_double_sided_cone(skeleton, world_data, color_front, color_back, duration)
##############################==============================



############################################################
##############################------------------------------
##############################==============================



############################################################
##############################------------------------------
## 通用骨骼繪製函數
## @skeleton: 目標骨架
## @bone_name: 綁定的骨頭
## @vertices: 由 MobiusMath 計算出的局部頂點數組
## @color: 顏色
## @length: 縮放係數，用於調整軌跡或向量的視覺長度
## @duration: 顯示時間 (秒)
## @width: 線段寬度 (僅在支援的渲染器有效，通常建議用厚度材質) ## 沒有這個參數
static func draw_to_bone(
	skeleton: Skeleton3D,
	bone_name: String,
	vertices: PackedVector3Array,
	color: Color = Color.WHITE,
	length: float = 1.0,
	duration: float = 1.0
):
	if vertices.size() < 2: return

	var attachment = BoneAttachment3D.new()
	attachment.bone_name = bone_name
	skeleton.add_child(attachment)

	var mesh_instance = MeshInstance3D.new()
	var immediate_mesh = ImmediateMesh.new()
	var material = ORMMaterial3D.new()

	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color

	# 開始繪製
	immediate_mesh.surface_begin(Mesh.PRIMITIVE_LINE_STRIP, material)
	for v in vertices:
		# 在此處套用長度參數，將局部座標進行縮放
		immediate_mesh.surface_add_vertex(v * length)
	immediate_mesh.surface_end()

	mesh_instance.mesh = immediate_mesh
	attachment.add_child(mesh_instance)

	# 生命週期管理 (自動釋放)
	var tree = skeleton.get_tree()
	if duration > 0:
		var timer = tree.create_timer(duration)
		timer.timeout.connect(func(): attachment.queue_free())
	else:
		tree.process_frame.connect(func(): attachment.queue_free(), CONNECT_ONE_SHOT)
##############################==============================



############################################################
##############################------------------------------
static func draw_basis_on_bone(skeleton: Skeleton3D, bone_name: String, basis: Basis, length: float = 0.5, duration: float = 1.0):
	# 紅色為右 (X)，綠色為上 (Y)，藍色為前 (Z)
	MobiusDrawer.draw_to_bone(skeleton, bone_name, [Vector3.ZERO, basis.x * length], Color.RED, length, duration)
	MobiusDrawer.draw_to_bone(skeleton, bone_name, [Vector3.ZERO, basis.y * length], Color.GREEN, length, duration)
	MobiusDrawer.draw_to_bone(skeleton, bone_name, [Vector3.ZERO, basis.z * length], Color.BLUE, length, duration)
##############################==============================



############################################################
##############################------------------------------

static func draw_line_on_bone(skel: Skeleton3D, bone_name: String, start: Vector3, end: Vector3, color: Color, label: String):
	# 1. 檢查是否已經有這個標籤的掛載點
	var attachment = skel.get_node_or_null(label)
	if not attachment:
		attachment = BoneAttachment3D.new()
		attachment.name = label
		attachment.bone_name = bone_name
		skel.add_child(attachment) # 掛載到骨架下，它會自動跟隨 bone_name

	# 2. 在掛載點下建立或獲取 Mesh
	var mesh_node = attachment.get_node_or_null("Mesh")
	if not mesh_node:
		mesh_node = MeshInstance3D.new()
		mesh_node.name = "Mesh"
		attachment.add_child(mesh_node)

		var mat = StandardMaterial3D.new()
		mat.shading_mode = StandardMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = color
		mat.no_depth_test = true # 確保透視顯示
		mesh_node.material_override = mat

	# 3. 繪製線段
	# 此時的 start 和 end 是相對於「骨頭中心」的局部座標
	var im_mesh = ImmediateMesh.new()
	im_mesh.surface_begin(Mesh.PRIMITIVE_LINES)
	im_mesh.surface_add_vertex(start)
	im_mesh.surface_add_vertex(end)
	im_mesh.surface_end()
	mesh_node.mesh = im_mesh
##############################==============================



############################################################
##############################------------------------------
static func draw_line_with_arrow_on_bone(skel: Skeleton3D, bone_name: String, start: Vector3, end: Vector3, color: Color, label: String):
	# 1. 檢查並建立掛載點 (BoneAttachment3D)
	var attachment = skel.get_node_or_null(label)
	if not attachment:
		attachment = BoneAttachment3D.new()
		attachment.name = label
		# 注意：在 Godot 4 中，建議先 add_child 再設定屬性，或確保屬性路徑正確
		skel.add_child(attachment)
		attachment.bone_name = bone_name

	# 2. 獲取 Mesh 節點與材質
	var mesh_node = attachment.get_node_or_null("Mesh")
	if not mesh_node:
		mesh_node = MeshInstance3D.new()
		mesh_node.name = "Mesh"
		attachment.add_child(mesh_node)

		var mat = StandardMaterial3D.new()
		mat.shading_mode = StandardMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = color
		mat.no_depth_test = true
		mesh_node.material_override = mat

	# 3. 準備繪製幾何數據
	var im_mesh = ImmediateMesh.new()
	im_mesh.surface_begin(Mesh.PRIMITIVE_LINES)

	# --- A. 主線段 ---
	im_mesh.surface_add_vertex(start)
	im_mesh.surface_add_vertex(end)

	# --- B. 箭頭邏輯 ---
	var dir = (end - start)
	var dist = dir.length()

	if dist > 0.0001:
		dir = dir.normalized()
		# 箭頭比例：長度的 20%，且不超過 0.1 米
		var arrow_size = min(dist * 0.2, 0.1)

		# 利用我們之前的「內生正交基」邏輯，找到垂直於主線的方向
		var v_abs = dir.abs()
		var side_dir: Vector3
		if v_abs.x < v_abs.y and v_abs.x < v_abs.z:
			side_dir = dir.cross(Vector3.RIGHT).normalized()
		else:
			side_dir = dir.cross(Vector3.UP).normalized()

		var up_dir = dir.cross(side_dir).normalized()

		# 計算箭頭的兩個側翼點 (向後縮 arrow_size，向旁邊張開 0.618 倍的 arrow_size)
		var wing_back = end - dir * arrow_size
		var wing_spread = arrow_size * 0.5

		var p1 = wing_back + side_dir * wing_spread
		var p2 = wing_back - side_dir * wing_spread
		var p3 = wing_back + up_dir * wing_spread
		var p4 = wing_back - up_dir * wing_spread

		# 繪製四條翼線，形成一個簡單的錐形箭頭感
		im_mesh.surface_add_vertex(end); im_mesh.surface_add_vertex(p1)
		im_mesh.surface_add_vertex(end); im_mesh.surface_add_vertex(p2)
		im_mesh.surface_add_vertex(end); im_mesh.surface_add_vertex(p3)
		im_mesh.surface_add_vertex(end); im_mesh.surface_add_vertex(p4)

	im_mesh.surface_end()
	mesh_node.mesh = im_mesh
##############################==============================



############################################################
##############################------------------------------
##############################==============================
