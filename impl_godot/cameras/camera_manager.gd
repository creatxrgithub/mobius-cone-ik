# 如何設置快捷鍵
# 你可以直接在代碼裡判斷 KEY_1, KEY_2，但更規範的做法是在 Godot 的 「項目設置 (Project Settings)」 -> 「輸入映射 (Input Map)」 中添加：
# 
# 添加動作 cam_main，綁定鍵盤 1。
# 添加動作 cam_obs，綁定鍵盤 2。
# 添加動作 cam_weapon，綁定鍵盤 3。
# 
# 然後腳本改為：
# 
# GDScript
# func _process(_delta):
# 	if Input.is_action_just_pressed("cam_main"):
# 		_switch_to(main_cam)
# 	elif Input.is_action_just_pressed("cam_obs"):
# 		_switch_to(obs_cam)
# 	elif Input.is_action_just_pressed("cam_weapon"):
# 		_switch_to(weapon_cam)




extends Node3D

# 引用子節點鏡頭
@onready var main_cam = $MainCamera
@onready var obs_cam = $ObserverCamera
# 如果隨刃鏡頭在骨架深處，請使用正確的路徑或 @export 指定
@export var weapon_cam: Camera3D 

func _ready():
	# 初始默認主鏡頭
	_switch_to(main_cam)

func _input(event):
	# 使用數字鍵 1, 2, 3 切換 (請確保在 Input Map 中已設置或直接判斷)
	if event.is_action_pressed("ui_focus_next"): # 示例：用 Tab 切換
		pass 
	
	if Input.is_key_pressed(KEY_1):
		_switch_to(main_cam)
		print("切換至：主鏡頭")
		
	if Input.is_key_pressed(KEY_2):
		_switch_to(obs_cam)
		print("切換至：觀察鏡頭")
		
	if Input.is_key_pressed(KEY_3) and weapon_cam:
		_switch_to(weapon_cam)
		print("切換至：隨刃鏡頭")

func _switch_to(target_cam: Camera3D):
	if target_cam:
		target_cam.make_current()





# 1. 它是如何「判斷」方向的？
# 相機不會自動判斷「刺」還是「劈」，它是靠父節點的座標軸來同步的。
# 
# 刺擊（Thrust）：鏡頭通常對準劍尖方向（通常是骨骼的 -Z 或 +Y 軸）。
# 
# 劈砍（Slash）：鏡頭如果還是死死對著劍尖，畫面會隨著揮劍瘋狂旋轉，玩家會暈車。
# 
# 2. 掛在武器上需要調整嗎？（非常需要）
# 因為你的武器既能刺又能劈，我建議你不要把 Camera3D 直接綁死在劍的網格上，而是使用 「標籤點 (Marker3D)」 策略：
# 
# 方案：在武器上設多個「攝影位」
# 在你的武器場景（Sword.tscn）裡，建立兩個 Marker3D：
# 
# ThrustView (刺擊位)：放在劍柄附近，面向劍尖。
# 
# SlashView (劈砍位)：放在側面高處，俯瞰劍身劃過的弧線。
# 
# 腳本邏輯更新：
# 
# GDScript
# # 隨刃鏡頭腳本 WeaponCamera.gd
# func _process(delta):
#     if is_thrusting:
#         # 讓相機的 global_transform 追隨「刺擊位」
#         global_transform = global_transform.lerp(target_weapon.get_node("ThrustView").global_transform, 10 * delta)
#     elif is_slashing:
#         # 讓相機追隨「劈砍位」
#         global_transform = global_transform.lerp(target_weapon.get_node("SlashView").global_transform, 5 * delta)
# 3. 實戰建議：掛載位置的講究
# 不要掛在最末梢：如果掛在劍尖，動作稍微快一點畫面就會拉絲糊掉。
# 
# 掛在劍護手 (Guard) 附近：這裡相對穩定，又能看清整把劍擊出的軌跡，視覺衝擊力最強。
# 
# 利用 RemoteTransform3D：如果你不想把鏡頭文件弄亂武器場景，可以在武器上放一個 RemoteTransform3D 節點，遠程控製鏡頭場景的位置。
# 
# 4. 總結你的操作流程：
# 新建場景：丟一個 Camera3D 進去，掛上你之前寫的動態 FOV 腳本，保存為 WeaponCam.tscn。
# 
# 拖入武器：把這個場景拖到你武器的骨架節點下。
# 
# 手動對準：在編輯器裡旋轉這個相機，讓它的**藍色箭頭（-Z軸）**指向你的劍尖。
# 
# 動態調整：在你的玩家發動「劈砍」動作時，通過代碼稍微加一點 h_offset（水平偏移），這樣能看到劍刃切入敵人的側面視角。
# 
# 你想先實現最基礎的「刺擊跟隨」（死盯劍尖），還是想嘗試那種帶點側面漂移感的「劈砍特效視角」？
