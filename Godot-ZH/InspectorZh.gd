# Localize only editor display labels. Never replace property hints, values, or callbacks.
extends RefCounted

const ClassHeaderZh = preload("ClassHeaderZh.gd")

const PROPERTY_DOMAIN := &"godot.properties"
const EDITOR_DOMAIN := &"godot.editor"
var _pending := {}
var _scheduled := false
var _terms: Dictionary
var _context: Dictionary
var _settings: Dictionary
var _native_properties := {}

func install(tree: SceneTree, data_path: String) -> bool:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(data_path))
	if not data is Dictionary or not data.get("terms") is Dictionary or not data.get("context") is Dictionary or not data.get("settings") is Dictionary:
		push_error("Godot-ZH: Invalid inspector localization data.")
		return false
	_terms = data.terms
	_context = data.context
	_settings = data.settings
	tree.node_added.connect(_queue)
	_discover(tree.root)
	return true

func _discover(branch: Node) -> void:
	_queue(branch)
	for child in branch.get_children(true):
		_discover(child)

func _queue(node: Node) -> void:
	match node.get_class():
		"EditorPropertyEnum", "EditorPropertyFlags", "EditorInspectorSection", "EditorInspectorCategory", "Tree":
			_pending[node.get_instance_id()] = true
		_:
			return
	if not _scheduled:
		_scheduled = true
		_flush.call_deferred()

func _flush() -> void:
	_scheduled = false
	var batch := _pending
	_pending = {}
	for id: int in batch:
		var node := instance_from_id(id) as Control
		if not is_instance_valid(node) or not node.is_inside_tree():
			continue
		match node.get_class():
			"Tree":
				_hook_tree(node as Tree)
			"EditorInspectorCategory":
				ClassHeaderZh.install(node)
			"EditorInspectorSection":
				_localize_section(node)
			"EditorPropertyEnum", "EditorPropertyFlags":
				_localize_property(node as EditorProperty)

func _localize_section(section: Control) -> void:
	var label := section.tooltip_text
	# Rich inspector help strings carry pipe-separated class/property references, not labels.
	if label.is_empty() or "|" in label or "\n" in label:
		return
	var localized := TranslationServer.get_or_add_domain(PROPERTY_DOMAIN).translate(label)
	if localized != label and not String(localized).is_empty():
		section.tooltip_text = localized

func _localize_property(row: EditorProperty) -> void:
	if row == null:
		return
	var obj := row.get_edited_object()
	if not is_instance_valid(obj):
		return
	if obj is CanvasItem and row.get_edited_property() == &"oversampling_with_scale" and row.get_label() == "按缩放比例进行过采样":
		row.set_label("随缩放过采样")
	var native_class := obj.get_class()
	var is_multi := native_class == &"MultiNodeEdit"
	if is_multi:
		if EditorInterface.get_inspector().get_edited_object() != obj:
			return
		var selected := EditorInterface.get_selection().get_selected_nodes()
		if selected.size() < 2:
			return
		native_class = selected[0].get_class()
		for selected_node in selected:
			while not native_class.is_empty() and selected_node.get_class() != native_class and not ClassDB.is_parent_class(selected_node.get_class(), native_class):
				native_class = ClassDB.get_parent_class(native_class)
		if native_class.is_empty():
			return
	if not _native_properties.has(native_class):
		var known := {}
		for d in ClassDB.class_get_property_list(native_class):
			if d.type == TYPE_INT and d.hint in [PROPERTY_HINT_ENUM, PROPERTY_HINT_FLAGS]:
				known[String(d.name)] = d
		_native_properties[native_class] = known
	var property := String(row.get_edited_property())
	var info: Dictionary = _native_properties[native_class].get(property, {})
	if is_multi:
		if info.is_empty():
			return
		var exact := false
		for actual in obj.get_property_list():
			if actual.name == property:
				exact = actual.type == info.type and actual.hint == info.hint and actual.hint_string == info.hint_string
				break
		if not exact:
			return
	if info.is_empty() and native_class in ["ProjectSettings", "EditorSettings", "SectionedInspectorFilter"]:
		var setting := _setting_key(row, native_class, property)
		if not setting.is_empty():
			for definition in obj.get_property_list():
				if String(definition.name) != property or definition.type != TYPE_INT:
					continue
				var recorded: Array = _settings.get(setting, [])
				if recorded.size() == 2 and int(recorded[0]) == definition.hint and recorded[1] == definition.hint_string:
					info = definition
					property = setting.substr(setting.find("/") + 1)
					native_class = setting.get_slice("/", 0)
				break
	if info.is_empty() or info.type != TYPE_INT:
		return
	var by_property: Dictionary = _context.get(native_class + "/" + property, {})
	# For inherited properties, use the nearest registered contextual override.
	if by_property.is_empty():
		var ancestor := ClassDB.get_parent_class(native_class)
		while not ancestor.is_empty():
			if _context.has(String(ancestor) + "/" + property):
				by_property = _context[String(ancestor) + "/" + property]
				break
			ancestor = ClassDB.get_parent_class(ancestor)
	if row.get_class() == "EditorPropertyEnum" and info.hint == PROPERTY_HINT_ENUM:
		_localize_enum(row, String(info.hint_string), by_property)
	elif row.get_class() == "EditorPropertyFlags" and info.hint == PROPERTY_HINT_FLAGS:
		_localize_flags(row, String(info.hint_string), by_property)

func _translate(source: String, overrides: Dictionary) -> String:
	if overrides.has(source):
		return overrides[source]
	return _terms.get(source, source)

func _localize_enum(row: EditorProperty, hint: String, overrides: Dictionary) -> void:
	var values := {}
	var val := 0
	for item in hint.split(","):
		if ":" in item:
			val = item.get_slice(":", 1).to_int()
		var labels: PackedStringArray = values.get(val, PackedStringArray())
		labels.append(item.get_slice(":", 0))
		values[val] = labels
		val += 1
	for child in row.get_children(true):
		if not child is OptionButton or child.item_count != values.size():
			continue
		var new_labels: Array[String] = []
		for i in child.item_count:
			var metadata: Variant = child.get_item_metadata(i)
			if not metadata is int or not values.has(metadata):
				return
			var original: PackedStringArray = values[metadata]
			var translated := PackedStringArray()
			for name in original:
				translated.append(_translate(name, overrides))
			var new_label := "、".join(translated)
			var old_label: String = child.get_item_text(i)
			if old_label != ", ".join(original) and old_label != new_label:
				return
			new_labels.append(new_label)
		for i in new_labels.size():
			if child.get_item_text(i) != new_labels[i]:
				child.set_item_text(i, new_labels[i])
		return

func _localize_flags(row: EditorProperty, hint: String, overrides: Dictionary) -> void:
	var originals := PackedStringArray()
	for item in hint.split(","):
		var option := item.strip_edges()
		if option.is_empty() or (":" in option and option.get_slice(":", 1).to_int() == 0):
			continue
		originals.append(option.get_slice(":", 0))
	for branch in row.get_children(true):
		if not branch is VBoxContainer:
			continue
		var checkboxes: Array[CheckBox] = []
		for node in branch.get_children(true):
			if node is CheckBox:
				checkboxes.append(node)
		if checkboxes.size() != originals.size():
			continue
		for i in checkboxes.size():
			if checkboxes[i].text not in [originals[i], _translate(originals[i], overrides)]:
				return
		for i in checkboxes.size():
			var new_label := _translate(originals[i], overrides)
			if checkboxes[i].text != new_label:
				checkboxes[i].text = new_label
		return

func _setting_key(row: EditorProperty, owner: String, property: String) -> String:
	if owner != "SectionedInspectorFilter":
		return owner + "/" + property
	var branch: Node = row.get_parent()
	var section := ""
	while is_instance_valid(branch):
		if branch.get_class() == "SectionedInspector":
			for child in branch.get_children(true):
				if child is VBoxContainer:
					for sidebar in child.get_children(true):
						if sidebar is Tree and is_instance_valid(sidebar.get_selected()):
							var selected: Variant = sidebar.get_selected().get_metadata(0)
							if selected is String or selected is StringName:
								section = String(selected)
								break
		if branch.get_class() in ["ProjectSettingsEditor", "EditorSettingsDialog"] and not section.is_empty():
			var prefix := "ProjectSettings" if branch.get_class() == "ProjectSettingsEditor" else "EditorSettings"
			return prefix + "/" + section + "/" + property
		branch = branch.get_parent()
	return ""

func _hook_tree(tree: Tree) -> void:
	var scope := tree.get_parent()
	while is_instance_valid(scope):
		if scope.get_class() in ["SectionedInspector", "EditorSettingsDialog", "EditorFeatureProfileManager"]:
			if not tree.has_meta(&"_zh_tooltips_hooked"):
				tree.set_meta(&"_zh_tooltips_hooked", true)
				tree.gui_input.connect(_tree_input.bind(weakref(tree)))
			return
		scope = scope.get_parent()

func _tree_input(event: InputEvent, ref: WeakRef) -> void:
	if not event is InputEventMouseMotion:
		return
	var tree := ref.get_ref() as Tree
	if tree == null or tree.get_column_at_position(event.position) != 0:
		return
	var item := tree.get_item_at_position(event.position)
	if item == null:
		return
	var tip := item.get_tooltip_text(0)
	var visible_label := item.get_text(0)
	if tip.is_empty() or tip == visible_label or "|" in tip or "/" in tip or "\n" in tip or tip.contains(":"):
		return
	# Only replace tooltip text generated by the property-name processor, not
	# a distinct explanatory tooltip or a machine-readable shortcut ID.
	var localized := TranslationServer.get_or_add_domain(PROPERTY_DOMAIN).translate(tip)
	if localized == visible_label:
		item.set_tooltip_text(0, visible_label)
