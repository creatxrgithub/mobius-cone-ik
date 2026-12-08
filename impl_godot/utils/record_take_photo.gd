## user:// vs res://：正式發布後程序不能寫入 res:// 目錄，建議使用 user://（這通常在你的應用數據文件夾內）。

extends Node

@export var file_prefix: String = "photo"

func _input(event):
	if event.is_action_pressed("ui_accept"): # 預設是 Enter 鍵，你可以改為自定義按鍵
		take_screenshot()

func take_screenshot():
	# 1. 獲取當前視窗的圖像
	var image = get_viewport().get_texture().get_image()
	
	# 2. 生成文件名 (帶時間戳防止覆蓋)
	var time = Time.get_datetime_dict_from_system()
	var file_name = "res://%s_%d%02d%02d_%02d%02d%02d.png" % [
		file_prefix, time.year, time.month, time.day, time.hour, time.minute, time.second
	]
	
	# 3. 保存
	var err = image.save_png(file_name)
	if err == OK:
		print("照片已保存至: ", file_name)
	else:
		printerr("保存失敗，錯誤代碼: ", err)
