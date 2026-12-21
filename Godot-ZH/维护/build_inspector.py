"""Merge exact official terms, reviewed display-label terms and contextual corrections."""
import json
import pathlib
import re
import sys

base = pathlib.Path(__file__).resolve().parent
original_path, full_path, *parts = sys.argv[1:]
read = lambda p: json.loads(pathlib.Path(p).read_text(encoding="utf-8"))
origin, source = read(original_path), read(full_path)
labels = source["labels"]
reviewed = {}
for p in parts:
    batch = read(p)
    assert not reviewed.keys() & batch.keys()
    reviewed.update(batch)
new = {k for k, (a, b, _) in origin["labels"].items() if k == a == b}
assert reviewed.keys() == new, (new - reviewed.keys(), reviewed.keys() - new)
extras_doc = read(base / "inspector-settings-terms.json")
expected_extras = {k for k, (a, b, _) in labels.items() if k not in origin["labels"] and k == a == b}
assert extras_doc.keys() == expected_extras, (expected_extras - extras_doc.keys(), extras_doc.keys() - expected_extras)
reviewed.update(extras_doc)
terms = {k: reviewed.get(k, next((v for v in a[:2] if v != k and re.search("[㐀-鿿]", v)), k)) for k, a in labels.items()}
corrections = {
    "Basis": "基矩阵", "Euler": "欧拉角", "Quaternion": "四元数",
    "Inherit": "继承", "Always": "始终", "Disabled": "禁用", "On": "开启", "Off": "关闭",
    "Pausable": "可暂停", "When Paused": "仅暂停时", "Back": "背面", "Cross": "十字",
    "Both": "两侧", "Round": "圆形", "Auto": "自动", "Clip": "削波", "Alpha": "Alpha（透明度）",
}
assert corrections.keys() <= terms.keys()
terms.update(corrections)
context = {
    "Node3D/rotation_edit_mode": {"Euler":"欧拉角","Quaternion":"四元数","Basis":"基矩阵"},
    "Node/process_thread_messages": {"Process":"普通处理","Physics Process":"物理处理"},
    "Node/auto_translate_mode": {"Inherit":"继承","Always":"始终","Disabled":"禁用"},
    "Node/physics_interpolation_mode": {"Inherit":"继承","On":"开启","Off":"关闭"},
    "ProjectSettings/display/window/size/mode": {"Minimized":"最小化","Maximized":"最大化"},
    'EditorSettings/interface/inspector/default_property_name_style': {'Localized (e.g. "Z Index")':'本地化（如「Z 索引」）'},
    "CanvasItem/clip_children": {"Disabled":"禁用","Clip Only":"仅裁剪","Clip + Draw":"裁剪并绘制","Clip":"裁剪"},
    "BaseMaterial3D/cull_mode": {"Back":"背面","Front":"正面","Disabled":"禁用"},
}
for key, (_, hint) in source["records"].items():
    k = key.lower()
    values = {v.strip().split(":", 1)[0] for v in hint.split(",")}
    if "Back" in values and "transition" in k:
        context.setdefault(key, {})["Back"] = "回弹"
    if "Cross" in values and "visualshadernodevector" in k:
        context.setdefault(key, {})["Cross"] = "叉积"
    if "Round" in values and "visualshadernode" in k:
        context.setdefault(key, {})["Round"] = "四舍五入"
for key in list(context):
    if key not in source["records"]:
        raise ValueError(key)
    values = {v.strip().split(":", 1)[0] for v in source["records"][key][1].split(",")}
    context[key] = {k: v for k, v in context[key].items() if k in values}
assert all(terms.values())
settings = {k:v for k,v in source["records"].items() if k.split("/",1)[0] in ("ProjectSettings","EditorSettings")}
out = {"terms": terms, "context": context, "settings": settings}
(base.parent / "data" / "inspector.json").write_text(json.dumps(out, ensure_ascii=False, indent=2, sort_keys=True) + "\n", encoding="utf-8")
print(f'{len(source["records"])} property declarations audited; {len(terms)} distinct display labels; '
      f'{sum(k != v for k,v in terms.items())} differing from English; '
      f'{len(settings)} built-in settings declarations; {len(context)} context overrides.')
