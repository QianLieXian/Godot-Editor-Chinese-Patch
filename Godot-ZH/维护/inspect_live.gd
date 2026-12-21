extends SceneTree
var sample: Node2D
func _initialize():
    call_deferred("check")
func collect(n: Node, found: Dictionary):
    if n is EditorProperty:
        found[n.get_label()] = true
    if n is Label:
        found[n.text] = true
    for child in n.get_children(true):
        collect(child,found)
func check():
    sample=Node2D.new()
    sample.name="Node2D"
    EditorInterface.inspect_object(sample)
    await process_frame
    await process_frame
    await process_frame
    var inspector = EditorInterface.get_inspector()
    var found := {}
    collect(inspector,found)
    var present := []
    for label in ["位置","旋转","缩放","偏斜","Z 索引","Z 为相对量","启用 Y 排序"]:
        if found.has(label):
            present.append(label)
    print("INSPECTOR SCREEN LABELS ",present)
    print("ALL LABELS ",found.keys())
    EditorInterface.inspect_object(null)
    sample.free()
    quit(0 if present.size()>=5 else 2)
