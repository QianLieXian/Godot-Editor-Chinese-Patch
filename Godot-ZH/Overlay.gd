# Godot 4.8 editor localization overlay: use public TranslationDomain APIs.
# This script only runs as a SceneTree for explicitly launched editor/manager sessions.
extends SceneTree

const InspectorZh = preload("InspectorZh.gd")
var inspector_localizer: RefCounted

const LOCALE := "zh_Hans"
const GROUPS := {
	"editor": "godot.editor",
	"extractable": "godot.editor",
	"properties": "godot.properties",
	"doc": "godot.documentation",
}

func _initialize() -> void:
	# EditorNode/ProjectManager have initialized the original language packs at this point.
	var ci := "--zh-overlay-self-test" in OS.get_cmdline_user_args()
	if not Engine.is_editor_hint():
		_fail("This overlay must be launched in editor or project manager mode.", ci)
		return
	var loader: Script = get_script()
	while loader.get_base_script() != null:
		loader = loader.get_base_script()
	var file_path: String = loader.resource_path.get_base_dir().path_join("data/overlay.json")
	var file := FileAccess.open(file_path, FileAccess.READ)
	if file == null:
		_fail("Could not open the overlay data.", ci)
		return
	var parsed = JSON.parse_string(file.get_as_text())
	if not parsed is Dictionary:
		_fail("The overlay data is not a dictionary.", ci)
		return
	var updated := 0
	var checked := 0
	for group in GROUPS:
		var domain := TranslationServer.get_or_add_domain(GROUPS[group])
		if domain == null or not parsed.get(group) is Dictionary:
			_fail("Missing translation domain: " + group, ci)
			return
		var records: Dictionary = parsed[group]
		var translations := domain.find_translations(LOCALE, true)
		if translations.is_empty():
			# Start.ps1 uses -l zh_Hans and a private settings preset.
			# Keep built-in entries untouched rather than quietly applying a partial language.
			_fail("No official zh_Hans translations loaded for " + group, ci)
			return
		for raw: String in records:
			var fields := raw.split("\t", true, 1) if group != "doc" else PackedStringArray([raw])
			var context := StringName(fields[0]) if fields.size() == 2 else &""
			var source := StringName(fields[-1])
			var dest := StringName(records[raw])
			var patched_existing := false
			for translation: Translation in translations:
				if not translation.get_message(source, context).is_empty():
					translation.add_message(source, dest, context)
					patched_existing = true
			if not patched_existing:
				translations[0].add_message(source, dest, context)
			if domain.translate(source, context) != dest:
				_fail("Readback mismatch: " + group + " / " + str(source).left(80), ci)
				return
			updated += 1
			checked += 1
	_refresh_after_startup.call_deferred()
	inspector_localizer = InspectorZh.new()
	if not inspector_localizer.install(self, file_path.get_base_dir().path_join("inspector.json")):
		_fail("Inspector supplement could not be loaded.", ci)
		return
	if ci:
		var configuration := EditorInterface.get_editor_settings()
		var inspector_style = configuration.get_setting("interface/inspector/default_property_name_style")
		if int(inspector_style) != 2:
			_fail("Inspector property names are not localized.", true)
			return
		var prop := TranslationServer.get_or_add_domain(&"godot.properties")
		var snapshots: Dictionary = {
			"Transform": "变换", "Position": "位置", "Rotation": "旋转", "Scale": "缩放",
			"Skew": "偏斜", "Visibility": "可见性", "Ordering": "排序", "Texture": "纹理",
			"Material": "材质", "Z Index": "Z 索引", "Z as Relative": "Z 为相对量",
			"Y Sort Enabled": "启用 Y 排序", "Node": "节点", "Process": "处理", "Script": "脚本",
		}
		for source in snapshots:
			if str(prop.translate(source)) != snapshots[source]:
				_fail("Official inspector term mismatch: " + str(source) + " => " + str(prop.translate(source)), true)
				return
			checked += 1
		var mode := "project-manager" if get_root().get_child_count() > 0 and get_root().get_child(0).get_class() == "ProjectManager" else "editor"
		print("ZH_OVERLAY_OK ", mode, " updated=",updated," verified=",checked," locale=",TranslationServer.get_locale()," inspector=",inspector_style)
		quit(0)

func _fail(message: String, exit_on_failure: bool) -> void:
	push_error("Godot-ZH: " + message)
	if exit_on_failure or DisplayServer.get_name() == "headless":
		quit(2)
	else:
		_halt_after_alert.call_deferred(message)

func _halt_after_alert(message: String) -> void:
	OS.alert("汉化未加载。请退出 Godot，并完整解压补丁后重试。\n\n" + message, "Godot 汉化补丁")
	quit(2)

func _refresh_after_startup() -> void:
	# Graphical builds can still have native popup controls outside the tree in
	# MainLoop._initialize(). Deliver translation notifications only after the
	# first frame, and never to a control that has not joined the scene tree.
	await process_frame
	var ids: Array[int] = [root.get_instance_id()]
	while not ids.is_empty():
		var n := instance_from_id(ids.pop_back()) as Node
		if n == null or not n.is_inside_tree():
			continue
		for child in n.get_children(true):
			ids.append(child.get_instance_id())
		n.notification(Node.NOTIFICATION_TRANSLATION_CHANGED)
