extends Node3D

# 使用具體的變量名，避開 tr 衝突
@onready var cont_tl = $DebugCanvas/Control/TopLeft
@onready var cont_tr = $DebugCanvas/Control/TopRight
@onready var cont_bl = $DebugCanvas/Control/BottomLeft
@onready var cont_br = $DebugCanvas/Control/BottomRight

# 直接引用相機節點 (請確保路徑與你的場景面板完全一致)
@onready var cam_main = $CameraMain
@onready var cam_lf = $DebugCanvas/Control/TopLeft/SubViewport/Cam_LF
@onready var cam_rf = $DebugCanvas/Control/TopRight/SubViewport/Cam_RF
@onready var cam_lb = $DebugCanvas/Control/BottomLeft/SubViewport/Cam_LB
@onready var cam_rb = $DebugCanvas/Control/BottomRight/SubViewport/Cam_RB

func _ready():
	var containers = [cont_tl, cont_tr, cont_bl, cont_br]
	var win_size = Vector2(320, 180)
	
	for c in containers:
		if c:
			c.custom_minimum_size = win_size
		else:
			push_error("DebugScene: 找不到容器節點，請檢查節點路徑！")
	
	cam_lf.fov = 35 
	cam_rf.fov = 35
	cam_lb.fov = 35
	cam_rb.fov = 35
	
func _process(_delta):
	# 獲取父節點（模型）的全局位置
	var model_root = get_parent()
	if not model_root: return
	
	# 盯著胸口位置 (假設模型原點在腳底，向上偏移 1.2 米)
	var focus_point = model_root.global_position + Vector3(0, 1.2, 0)
	
	# 強制更新所有相機的朝向
	if cam_main: cam_main.look_at(focus_point)
	if cam_lf: cam_lf.look_at(focus_point)
	if cam_rf: cam_rf.look_at(focus_point)
	if cam_lb: cam_lb.look_at(focus_point)
	if cam_rb: cam_rb.look_at(focus_point)

func _look_at_safe(cam: Camera3D, target: Vector3):
	if cam:
		cam.look_at(target)
		
