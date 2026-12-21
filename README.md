# Godot 4.8 编辑器简体中文汉化补全补丁

**[下载最新正式版](https://github.com/QianLieXian/Godot-Editor-Chinese-Patch/releases/latest)** · [下载匹配的官方 Godot](https://godotengine.org/download/archive/4.8-stable/) · [提交漏译与问题](https://github.com/QianLieXian/Godot-Editor-Chinese-Patch/issues/new)

Godot 4.8 Editor Simplified Chinese Patch for Windows x64. Community localization overlay for the official standard editor; no modified executable.

适配官方 Godot 4.8-stable Windows x64 **标准版**（非 .NET）。这是外部启动补丁，不附带原版 Godot 或完整游戏工程。

## 安装与启动
1. 从 [Godot 官方归档](https://godotengine.org/download/archive/4.8-stable/) 获取 Windows x86_64 标准版并解压。
2. 把本 ZIP 解压到 Godot 原版 EXE 同一个可写文件夹。不要把 EXE 放进 `Godot-ZH`。
3. 双击 **启动汉化.bat** 打开汉化项目管理器。把 `project.godot` 或项目目录拖到同一 BAT 上，可直接启动带补译词表的编辑器；也可双击 **用汉化打开项目.bat** 选文件。

**打开项目请用 BAT 或拖拽。** Godot 的项目管理器用「编辑」按钮另起进程时，没有传递本补丁的脚本参数；直接从项目管理器进入，只会保留官方简中和本地化属性设置，不会加载额外补译。正常运行自己的项目也不会带上这套译文。

## 为什么截图里的属性默认是英文？
Godot 4.8 编辑器默认以英文标题样式显示属性名，即使界面已选中文。补丁在自己的配置里把检视器属性名预设为「本地化」，同时启用编辑器/项目设置的本地化。Node2D、GDScript、API 标识符和项目自定义文本不翻译。

## 覆盖与未覆盖
- 编辑器专用词表：6,583 / 6,583；属性词表：4,461 / 4,461。两表已有官方译文，此版本在保留官方术语体系的前提下调整了 11 处原本未汉化或显示不统一的词。
- 通用控件词表：从 73 / 160 补齐到 160 / 160。新增 87 条，其中 25 条原来能从编辑器词表回退取到中文。重点覆盖选色器、调色板、文件对话框和图编辑器辅助提示。
- 内置类参考：接着 v0.1 补完了剩余 **1,029 条**，合计补译 1,069 条，覆盖 **24,695 / 24,695**。核对结果见 `Godot-ZH/data/coverage.json`。以上四张官方词表均无空缺；这不等于未收录的硬编码提示、第三方插件、操作系统对话框以及用户项目文字也已汉化。代码标识符与代码示例不改。

## 原版和隐私
BAT 会按文件大小与 SHA-256 在同目录识别匹配的原版。生成的是字节完全相同的副本，保留签名；运行时才通过 Godot 的翻译域接口加载外部词表。不联网、不修改原 EXE，不改原版编辑器的全局设置，不往你的项目安装插件。Godot 本身的项目导入与编辑行为照常。

第一次运行需要约 160 MB 存储空间（原版副本及便携配置）。如果不再使用，关闭 Godot 后移走两个 BAT 和 `Godot-ZH` 文件夹即可；需要保留汉化副本的主题、最近项目等设置时，请先备份其中的 `editor_data`。

原版官方 Windows x64 EXE SHA-256：
```
8c7728414c31641c0ce9411dc0e00f2f06915890d7fbf94e63b6592379ee491c
```

## 词表来源
- [Godot 4.8 源码及官方翻译](https://github.com/godotengine/godot/tree/4.8-stable)；[官方词表提取模板](https://github.com/godotengine/godot-editor-l10n/tree/39ff6eadd580457fe947dfbc35c860f62aeed04e)。
- 补丁沿用官方词表，新增译文按原文和界面语境逐条校对，未调用外部机翻。保留占位符与文档引用标签。

## 本次验证
- 按官方模板逐项核对键、语境、格式占位符和文档标记。
- 使用官方同版本 Godot 的 Linux 构建分别执行项目管理器、编辑器的无头启动测试，逐条回读 1,167 项补译或修订，并检查 15 项官方检视器词条。上一版还实例化过 Node2D 检视器，验证位置、旋转、缩放、偏斜、Z 索引、Z 为相对量、启用 Y 排序七项均为中文。
- 本版启动器与上一版相同。上一版执行过 Windows 启动脚本的校验路径，验证中文路径、改名的原版、重复运行和拒绝不匹配的 EXE；本版重新核验词表摘要与 ZIP 内容。没有复跑 Windows 实机图形界面。

## 问题反馈
请附上 Godot 版本、打开方式、英文原文或出问题的界面截图；打不开时请附上 BAT 显示的报错。

## 上游与致谢
这是独立社区补丁，非 Godot 官方发行。官方词表及引用自上游的文档归 Godot 贡献者所有，见 [Godot 上游 MIT 许可证](GODOT-LICENSE.txt)；此仓库不附带官方 EXE。
