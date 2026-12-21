extends SceneTree
func _initialize() -> void:
	var props := TranslationServer.get_or_add_domain(&"godot.properties")
	var editor := TranslationServer.get_or_add_domain(&"godot.editor")
	var labels := {}
	var records := {}
	for class_name_ in ClassDB.get_class_list():
		for prop in ClassDB.class_get_property_list(class_name_, true):
			add(prop, str(class_name_), props, editor, labels, records)
	if "--with-editor-settings" in OS.get_cmdline_user_args():
		var settings := EditorInterface.get_editor_settings()
		for setting in settings.get_property_list():
			add(setting, "EditorSettings", props, editor, labels, records)
	for prop in ProjectSettings.get_property_list():
		add(prop, "ProjectSettings", props, editor, labels, records)
	var output := "census-plus.json" if "--with-editor-settings" in OS.get_cmdline_user_args() else "census.json"
	var path := FileAccess.open(OS.get_environment("PWD").path_join(output), FileAccess.WRITE)
	path.store_string(JSON.stringify({"labels":labels,"records":records}, "\t", true))
	path.close()
	quit()
func add(prop: Dictionary, owner: String, props: TranslationDomain, editor: TranslationDomain, labels: Dictionary, records: Dictionary) -> void:
	if prop.type != TYPE_INT or prop.hint not in [PROPERTY_HINT_ENUM, PROPERTY_HINT_FLAGS]:
		return
	if str(prop.hint_string).is_empty():
		return
	records[owner + "/" + str(prop.name)] = [prop.hint, prop.hint_string]
	for csv in str(prop.hint_string).split(","):
		var label := csv.strip_edges().get_slice(":", 0)
		if label.is_empty():
			continue
		if not labels.has(label):
			labels[label] = [str(props.translate(label)), str(editor.translate(label)), []]
		labels[label][2].append(owner + "/" + str(prop.name))
