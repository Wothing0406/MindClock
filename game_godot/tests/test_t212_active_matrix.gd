extends SceneTree

const StateModel = preload("res://scripts/cafe_state.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var cs := StateModel.new()
	root.add_child(cs)
	await process_frame

	cs.burn_subject = "TOAN"
	cs.apply_active_matrix({
		"matrixId": "mtx_123",
		"titleVi": "Đề cương Toán giữa kỳ II",
		"subjectCode": "TOAN",
		"topics": [
			{"cellId": "cell_99", "topicId": "nguyen_ham_tich_phan", "topicTitleVi": "Nguyên hàm - Tích phân"},
		],
	})
	if cs.get_active_matrix_id_for_subject("TOAN") != "mtx_123":
		printerr("FAIL: expected active matrix id for TOAN")
		quit(1)
		return
	var cp_ok: Dictionary = cs.build_matrix_checkpoint_submit_payload("TOAN", "nguyen_ham_tich_phan", true)
	if str(cp_ok.get("cellId", "")) != "cell_99" or int(cp_ok.get("correctCount", 0)) != 1 or int(cp_ok.get("totalCount", 0)) != 1:
		printerr("FAIL: bad matrix checkpoint payload: ", cp_ok)
		quit(1)
		return
	if not cs.build_matrix_checkpoint_submit_payload("VAT_LY", "nguyen_ham_tich_phan", true).is_empty():
		printerr("FAIL: checkpoint payload must not fire on mismatched subject")
		quit(1)
		return
	if not cs.get_active_matrix_id_for_subject("VAT_LY").is_empty():
		printerr("FAIL: matrix must not leak to another subject")
		quit(1)
		return
	if cs.get_active_matrix_topic_for_subject("TOAN") != "nguyen_ham_tich_phan":
		printerr("FAIL: expected matrix topic nguyen_ham_tich_phan")
		quit(1)
		return
	var q_arr: Array[Dictionary] = cs.get_questions_for_subject("TOAN", 3)
	if q_arr.is_empty() or str(q_arr[0].get("topic_id", "")) != "nguyen_ham_tich_phan":
		printerr("FAIL: offline TOAN generator did not prioritize matrix topic: ", q_arr)
		quit(1)
		return
	if cs.get_active_matrix_badge_for_subject("TOAN").is_empty():
		printerr("FAIL: expected non-empty matrix badge for TOAN")
		quit(1)
		return
	cs.clear_active_matrix()
	if not cs.get_active_matrix_id_for_subject("TOAN").is_empty():
		printerr("FAIL: expected cleared matrix id")
		quit(1)
		return
	print("T212_ACTIVE_MATRIX_PASS")
	quit(0)
