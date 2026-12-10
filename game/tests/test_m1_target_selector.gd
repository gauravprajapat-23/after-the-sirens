extends SceneTree
const Selector := preload("res://src/interaction/m1_target_selector.gd")
var passed: int = 0
var failed: int = 0

func _initialize() -> void:
	var radio := {"id":"ch01.neral.shop.radio","position":Vector3(0,1,-3),"range":1.9,"enabled":true}
	var tap := {"id":"ch01.neral.shop.tap","position":Vector3(2,0,-3),"range":1.9}
	_check(Selector.target_id(Selector.select_nearest(Vector3(0,0,-1.6),[radio])) == radio["id"], "radio in range")
	_check(Selector.select_nearest(Vector3(0,0,3),[radio]).is_empty(), "distance gate")
	_check(Selector.select_nearest(Vector3(0,0,-1.6),[{"id":"off","position":radio["position"],"range":1.9,"enabled":false}]).is_empty(), "disabled target")
	_check(Selector.target_id(Selector.select_nearest(Vector3(1.8,0,-3),[radio,tap])) == tap["id"], "closest target")
	var a: Dictionary = Selector.select_nearest(Vector3(1,0,-3),[tap,radio])
	var b: Dictionary = Selector.select_nearest(Vector3(1,0,-3),[radio,tap])
	_check(a["id"] == b["id"] and a["id"] == radio["id"], "deterministic tie")
	_check(Selector.select_nearest(Vector3.ZERO,[{"id":"bad","position":Vector3.ZERO,"range":INF}]).is_empty(), "infinite reach")
	_check(Selector.select_nearest(Vector3.ZERO,[{"id":"bad","position":Vector3.ZERO,"range":-1}]).is_empty(), "negative reach")
	_check(Selector.select_nearest(Vector3.ZERO,[{"id":"bad","position":"invalid","range":2}]).is_empty(), "malformed position")
	_check(Selector.select_nearest(Vector3(INF,0,0),[radio]).is_empty(), "invalid origin")
	print("M1_TARGET_SELECTOR_RESULT: %d passed, %d failed" % [passed,failed])
	quit(0 if failed == 0 else 1)

func _check(ok: bool, label: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		push_error("M1_FAIL: " + label)
