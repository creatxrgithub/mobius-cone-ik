# # 方案 1：Godot 4 官方推薦「Movie Maker Mode」
# # 這是最專業的方法。雖然它預設輸出 .avi (未壓縮或 MJPEG)，但它能保證 「動作絕對絲滑」。
# #
# # 在 Godot 頂部選單：Project (項目) -> Project Settings (項目設置)。
# #
# # 搜尋 "Movie Writer"。
# #
# # 將 Movie File 路徑設為 res://output.avi。
# #
# # 點擊編輯器右上角的 「電影膠卷」圖標。
# #
# # 運行遊戲：它會錄製你看到的所有畫面，關閉遊戲後自動完成封裝。
# #
# # 提示：AVI 雖然大，但你可以用手機或電腦隨手轉成 MP4，畫質是最高的。
# #
# # 方案 2：使用第三方外掛（如 Godot Video Recorder）
# # 社區有人封裝了跨平台的編碼器外掛。
# #
# # 在 AssetLib 搜尋 "Video Recorder"。
# #
# # 這類外掛通常會調用系統底層的 Vulkan/OpenGL 緩衝區。
# #
# # 但請注意：這通常需要你的電腦安裝了 FFmpeg 並在系統環境變量中。
# #
# # 方案 3：腳本觸發「截圖序列」+ 後期一鍵合成
# # 如果你堅持要用腳本控制（例如：按下觸摸按鈕開始，放開結束），且不想處理 AVI 的巨大體積，我建議：
# # 錄製時存為圖片序列，錄完後用一行指令轉 MP4。
# #


extends Camera3D  # 或者 extends Node3D

var is_recording = false
var frame = 0

func _process(_delta):
	if is_recording:
		# 獲取當前幀並保存
		var img = get_viewport().get_texture().get_image()
		img.save_png("user://frames/f_%05d.png" % frame)
		frame += 1

func _on_record_button_toggled(pressed):
	is_recording = pressed
	if not is_recording:
		print("錄製完成，圖片存放在 user://frames/")
		# 此處可以調用 OS.execute 執行 ffmpeg 指令（如果電腦有裝的話）


