extends "../Overlay.gd"

var errors: Array[String] = []

func _initialize() -> void:
	super._initialize()
	_run.call_deferred()

func _walk(node: Node) -> Array[Node]:
	var found: Array[Node] = [node]
	for child in node.get_children(true):
		found.append_array(_walk(child))
	return found

func _settle() -> void:
	await create_timer(0.20).timeout
	for i in 5:
		await process_frame

func _row(property: String, scope: Node = EditorInterface.get_inspector()) -> EditorProperty:
	for item in _walk(scope):
		if item is EditorProperty and item.get_edited_property() == property:
			return item
	return null

func _button(row: EditorProperty) -> OptionButton:
	if row != null:
		for child in row.get_children(true):
			if child is OptionButton:
				return child
	return null

func _expect(condition: bool, report: String) -> void:
	if not condition:
		errors.append(report)

func _enum(property: String, expected: Dictionary) -> OptionButton:
	var option := _button(_row(property))
	if option == null:
		errors.append("Missing OptionButton: " + property)
		return null
	var actual := {}
	for i in option.item_count:
		actual[option.get_item_metadata(i)] = option.get_item_text(i)
	_expect(actual == expected, "%s expected=%s actual=%s" % [property, expected, actual])
	print("UI enum ", property, " => ", actual)
	return option

func _run() -> void:
	await create_timer(1.0).timeout
	var spatial := Node3D.new()
	EditorInterface.inspect_object(spatial)
	await _settle()
	var rotation := _enum("rotation_edit_mode", {0:"欧拉角",1:"四元数",2:"基矩阵"})
	_enum("auto_translate_mode", {0:"继承",1:"始终",2:"禁用"})
	_enum("physics_interpolation_mode", {0:"继承",1:"开启",2:"关闭"})
	var tooltips := []
	for control in _walk(EditorInterface.get_inspector()):
		if control.get_class() == "EditorInspectorSection":
			tooltips.append(control.tooltip_text)
	_expect("可见性" in tooltips and not "Visibility" in tooltips, "Visibility tooltip " + str(tooltips))
	print("UI section tooltips: ", tooltips)
	if rotation != null:
		var idx := -1
		for i in rotation.item_count:
			if rotation.get_item_metadata(i) == 1:
				idx = i
		if idx >= 0:
			rotation.select(idx)
			rotation.item_selected.emit(idx)
			await _settle()
			_expect(spatial.rotation_edit_mode == 1, "Localized selection did not serialize to original integer")
	var ui := Control.new()
	EditorInterface.inspect_object(ui)
	await _settle()
	_enum("tooltip_auto_translate_mode", {0:"继承",1:"始终",2:"禁用"})
	var button := BaseButton.new()
	EditorInterface.inspect_object(button)
	await _settle()
	var flags := _row("button_mask")
	var actual := []
	if flags != null:
		for child in _walk(flags):
			if child is CheckBox:
				actual.append(child.text)
	_expect(actual == ["鼠标左键", "鼠标右键", "鼠标中键"], "Mouse flags: " + str(actual))
	print("UI flags: ", actual)
	var sc := GDScript.new()
	sc.source_code = 'extends Node3D\n@export_enum("Always", "Disabled") var custom_choice: String = "Always"\n'
	_expect(sc.reload() == OK, "Failed to build test custom property")
	var custom := Node3D.new()
	custom.set_script(sc)
	EditorInterface.inspect_object(custom)
	await _settle()
	var custom_opt := _button(_row("custom_choice"))
	if custom_opt != null:
		_expect(custom_opt.get_item_text(0) == "Always" and custom_opt.get_item_text(1) == "Disabled", "Custom string enum was unexpectedly translated")
	_expect(custom.get("custom_choice") == "Always", "Custom string enum value changed")
	EditorInterface.inspect_object(null)
	custom.free()
	spatial.free()
	ui.free()
	button.free()
	await _verify_settings("ProjectSettingsEditor", "Project Settings...", "display/window", "size/mode", ["窗口化", "最小化", "最大化", "全屏", "独占全屏"])
	await _verify_settings("EditorSettingsDialog", "Editor Settings...", "interface/inspector", "nested_color_mode", ["容器和资源", "资源", "外部资源"])
	if errors.is_empty():
		print("ZH_INSPECTOR_UI_OK")
		quit()
	else:
		for issue in errors:
			push_error(issue)
		quit(2)

func _find_setting_section(node: Node, key: String) -> Tree:
	for child in _walk(node):
		if not child is Tree:
			continue
		var pending: Array[TreeItem] = []
		if child.get_root() != null:
			pending.append(child.get_root())
		while not pending.is_empty():
			var item: TreeItem = pending.pop_back()
			if item.get_metadata(0) == key:
				item.select(0)
				child.cell_selected.emit()
				return child
			for sub in item.get_children():
				pending.append(sub)
	return null

func _verify_settings(dialog_class: String, message: String, section: String, property: String, expected: Array[String]) -> void:
	var translated := TranslationServer.get_or_add_domain(&"godot.editor").translate(message)
	var opened := false
	for n in _walk(root):
		if n is PopupMenu:
			for i in n.item_count:
				if n.get_item_text(i).trim_suffix("...").trim_suffix("…") in [message.trim_suffix("..."), String(translated).trim_suffix("...").trim_suffix("…")]:
					n.id_pressed.emit(n.get_item_id(i))
					opened = true
					break
		if opened:
			break
	await _settle()
	var dialog: Window
	for n in _walk(root):
		if n.get_class() == dialog_class:
			dialog = n
			break
	if dialog != null:
		for n in _walk(dialog):
			if n is CheckButton and (n.text == "Advanced Settings" or n.text == TranslationServer.get_or_add_domain(&"godot.editor").translate("Advanced Settings")):
				n.button_pressed = true
				break
		await _settle()
	if dialog == null or _find_setting_section(dialog, section) == null:
		errors.append("Could not locate settings section " + dialog_class + " " + section)
		return
	await _settle()
	var option: OptionButton
	for candidate in _walk(dialog):
		if candidate is EditorProperty and candidate.get_edited_property() == property:
			option = _button(candidate)
			if option != null:
				break
	if option == null:
		var rows := []
		for r in _walk(dialog):
			if r is EditorProperty:
				rows.append(r.get_edited_property())
		print("Inspector rows ", dialog_class, " ", rows)
	var actual: Array[String] = []
	if option != null:
		for i in option.item_count:
			actual.append(option.get_item_text(i))
	_expect(actual == expected, "%s %s: %s expected=%s" % [dialog_class, property, actual, expected])
	print("UI settings ", dialog_class, " ", property, " => ", actual)
	dialog.hide()
