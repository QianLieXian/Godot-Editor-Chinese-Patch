# Display-only title for curated built-in type headings in the main Inspector.
extends Control

const CAPTIONS := {
	"Object":"对象", "Node":"节点", "CanvasItem":"画布项", "Node2D":"二维节点",
	"Node3D":"三维节点", "Control":"控件", "Resource":"资源",
	"Sprite2D":"二维精灵", "AnimatedSprite2D":"二维动画精灵", "Sprite3D":"三维精灵",
	"Camera2D":"二维相机", "Camera3D":"三维相机",
	"CollisionObject2D":"二维碰撞对象", "CollisionObject3D":"三维碰撞对象",
	"PhysicsBody2D":"二维物理体", "PhysicsBody3D":"三维物理体",
	"CharacterBody2D":"二维角色体", "CharacterBody3D":"三维角色体",
	"RigidBody2D":"二维刚体", "RigidBody3D":"三维刚体",
	"StaticBody2D":"二维静态体", "StaticBody3D":"三维静态体",
	"Area2D":"二维区域", "Area3D":"三维区域", "CollisionShape2D":"二维碰撞形状",
	"CollisionShape3D":"三维碰撞形状", "MeshInstance3D":"三维网格实例",
	"GeometryInstance3D":"三维几何实例", "VisualInstance3D":"三维可视实例",
	"BaseMaterial3D":"三维基础材质", "StandardMaterial3D":"三维标准材质",
	"Material":"材质", "Texture2D":"二维纹理", "TextureRect":"纹理矩形",
	"BaseButton":"按钮基类", "Button":"按钮", "Label":"标签", "Panel":"面板",
	"Container":"容器", "BoxContainer":"盒式容器", "VBoxContainer":"垂直盒式容器",
	"HBoxContainer":"水平盒式容器", "AudioStreamPlayer":"音频流播放器",
	"AnimationMixer":"动画混合器", "AnimationPlayer":"动画播放器",
	"AnimationTree":"动画树", "TileMapLayer":"图块地图层",
}

var _type_key: String
var _caption: String
var _native_tint: Color

static func install(category: Control) -> void:
	if category.has_meta(&"_godot_zh_heading"):
		return
	var parts := category.tooltip_text.split("|")
	if parts.size() != 3 or parts[0] != "class" or not parts[2].is_empty():
		return
	var class_id := parts[1]
	if not CAPTIONS.has(class_id) or not ClassDB.class_exists(class_id):
		return
	var ancestor: Node = category.get_parent()
	while ancestor != null and not ancestor is EditorInspector:
		ancestor = ancestor.get_parent()
	# The native sub-inspector has level-dependent backgrounds, not the flat
	# main inspector style. Do not paint over its native headers.
	if ancestor == null or ancestor != EditorInterface.get_inspector():
		return
	var caption_layer := new()
	caption_layer.name = &"ZHClassCaption"
	caption_layer._type_key = class_id
	caption_layer._caption = CAPTIONS[class_id]
	caption_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caption_layer.focus_mode = Control.FOCUS_NONE
	caption_layer.set_accessibility_name(CAPTIONS[class_id] + " (" + class_id + ")")
	category.add_child(caption_layer, false, Node.INTERNAL_MODE_BACK)
	caption_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	caption_layer._native_tint = category.self_modulate
	var native_tint := category.self_modulate
	native_tint.a = 0.0
	category.self_modulate = native_tint
	category.set_meta(&"_godot_zh_heading", true)

func _exit_tree() -> void:
	var category := get_parent() as Control
	if is_instance_valid(category) and not category.is_queued_for_deletion():
		category.self_modulate = _native_tint
		category.remove_meta(&"_godot_zh_heading")

func _ready() -> void:
	clip_contents = true
	resized.connect(queue_redraw)
	theme_changed.connect(queue_redraw)

func _draw() -> void:
	var bg := get_theme_stylebox(&"bg", &"EditorInspectorCategory")
	var font := get_theme_font(&"bold", &"EditorFonts")
	var font_size := get_theme_font_size(&"bold_size", &"EditorFonts")
	if bg == null or font == null or font_size <= 0 or size.x <= 0.0 or size.y <= 0.0:
		return
	# Paint only the title row; the native control still owns all mouse events,
	# documentation, and category copy/paste actions.
	draw_style_box(bg, Rect2(Vector2.ZERO, size))
	var font_color := get_theme_color(&"font_color", &"Tree")
	var icon := get_theme_icon(_type_key, &"EditorIcons")
	var icon_width := float(get_theme_constant(&"class_icon_size", &"Editor")) if icon != null else 0.0
	var gap := float(get_theme_constant(&"h_separation", &"Tree")) if icon_width > 0.0 else 0.0
	var available := maxf(0.0, size.x - bg.get_minimum_size().x - icon_width - gap)
	var text := _caption + "  ·  " + _type_key
	if font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > available:
		text = _caption
	var line := TextLine.new()
	line.add_string(text, font, font_size)
	var text_width := minf(available, line.get_size().x)
	line.set_width(text_width)
	var x := floorf((size.x - text_width - gap - icon_width) / 2.0)
	var y_offset := bg.get_content_margin(SIDE_TOP) - bg.get_content_margin(SIDE_BOTTOM)
	if icon_width > 0.0:
		var icon_x := size.x - x - icon_width if is_layout_rtl() else x
		draw_texture_rect(icon, Rect2(roundf(icon_x), roundf((size.y-icon_width)/2.0 + y_offset),icon_width,icon_width), false)
	var text_x := size.x - x - icon_width - gap - text_width if is_layout_rtl() else x + icon_width + gap
	line.draw(get_canvas_item(), Vector2(roundf(text_x), roundf((size.y-line.get_size().y)/2.0 + y_offset)), font_color)
