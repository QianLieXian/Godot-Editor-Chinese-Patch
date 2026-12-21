# Godot 4.8 编辑器简体中文补全补丁

[下载汉化补丁](https://github.com/QianLieXian/Godot-Editor-Chinese-Patch/releases/latest) · [下载 Godot 4.8 原版](https://godotengine.org/download/archive/4.8-stable/) · [反馈问题](https://github.com/QianLieXian/Godot-Editor-Chinese-Patch/issues/new)

适用于 **Godot 4.8-stable 的 Windows x64 标准版**（不是 .NET 版）。

## 怎么打开汉化编辑器

1. **把补丁解压到 Godot 原版 EXE 旁边。** 解压完，原版 EXE、`用汉化打开项目.bat` 和 `Godot-ZH` 文件夹应该在同一层。升级时先关掉 Godot，再解压覆盖旧补丁。
2. **双击 `用汉化打开项目.bat`。** 弹窗里进入自己的项目文件夹，选中 `project.godot`，点「打开」。
3. 进入编辑器后看右侧**检视器**。例如 Node2D 的检视器里，`CanvasItem` 那一栏会显示「画布项」，裁剪子项的下拉选项也会显示中文。

**只记一个 BAT 就够了：`用汉化打开项目.bat`。** `启动汉化.bat` 直接双击只开项目管理器；在项目管理器里点「编辑」不会加载补全补丁，可能还是中英混排。已经打开的窗口要关掉重开。

## 汉化效果

![Godot 4.8 的中文检视器，显示画布项与裁剪子项](docs/inspector-zh.png)

首次启动会另存一份约 160 MB 的官方 EXE，原版不改。卸载时移除两个 BAT 和 `Godot-ZH`；如需留住这套独立的编辑器设置，先备份里面的 `editor_data`。

## 补了哪些内容

- 补齐内置类参考和通用控件词表中的缺译，修订部分界面和属性译名。
- 补译检视器、项目设置、编辑器设置中的原生数值选项、标志复选框及部分内置悬停提示；主检视器多选节点时，共享同一属性定义的选项也会补译。
- 将检视器的属性名称样式设为「本地化」。常用内置类在主检视器的标题显示中文和原类名；脚本里的 API 标识符、代码示例和项目自定义文本不改。

[词表覆盖统计](Godot-ZH/data/coverage.json)只统计收录的官方词条，不代表所有编辑器页面都已汉化。不包含第三方插件或系统对话框，也不会影响项目本身的语言。

## 汉化原理

**启动层。** [Start.ps1](Godot-ZH/Start.ps1) 按文件大小和 SHA-256 识别匹配的官方 EXE，将未经修改的副本放进独立目录。用 `_sc_` 启用便携配置，设置 `zh_Hans` 和本地化属性名，再用 `--language zh_Hans --script` 启动编辑器。原版全局设置不变，启动器不会联网下载文件。

**词表层。** [Overlay.gd](Godot-ZH/Overlay.gd) 在官方简中词表加载后，读取 [overlay.json](Godot-ZH/data/overlay.json)，通过 Godot 的翻译域接口补充或修订词条。按原文和语境匹配，不重新打包 EXE。编辑器和通用控件走 `godot.editor`，属性走 `godot.properties`，类参考走 `godot.documentation`。

**控件层。** 有些原生下拉框、复选框和提示不查词表。[InspectorZh.gd](Godot-ZH/InspectorZh.gd) 在控件创建后，核对属性类型和原标签；对枚举同时核对选项数字值，对复选框核对标签顺序，再通过 [inspector.json](Godot-ZH/data/inspector.json) 替换显示文字。[ClassHeaderZh.gd](Godot-ZH/ClassHeaderZh.gd) 则在主检视器绘制常用内置类别的双语标题，不影响右键菜单与类参考跳转。字符串选项、数值、ID、项目属性和富文本帮助引用不改。

## 如何维护译文

1. 固定原版版本以及对应的 [官方翻译源码](https://github.com/godotengine/godot/tree/4.8-stable) 和 [POT 模板](https://github.com/godotengine/godot-editor-l10n/tree/39ff6eadd580457fe947dfbc35c860f62aeed04e)。按 `msgctxt + msgid` 对照模板与简中 PO；同一个英文词出现在不同语境时，分别处理。
2. 界面和控件补译写入 `Godot-ZH/维护/edits.json`，类参考补译写入 `doc_rows.txt`。保留格式占位符、引用标签、API 名称和代码。用 `gen_overlay.py` 生成补丁词表并检查缺项。生成脚本会输出独立的清单，合并到当前打包目录时不要覆盖另一个词表的校验字段。
3. 没走翻译域的控件，先用同版引擎导出属性清单，再维护选项译文和语境覆盖，用 `build_inspector.py` 重新生成检视器词表。两份词表修改后分别更新 `manifest.json` 里的校验值。

[维护说明](Godot-ZH/%E7%BB%B4%E6%8A%A4/%E8%AF%B4%E6%98%8E.md)包含生成命令和校验步骤。更换 Godot 版本时，应重新提取词表、核对属性定义并测试启动，不要只改版本号或 EXE 校验值。

这是社区补丁，非 Godot 官方发行。[Godot 上游许可证](GODOT-LICENSE.txt)。
