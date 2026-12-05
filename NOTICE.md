# NOTICE

本项目代码采用 **AGPL-3.0-only**，团队原创非代码资产采用 **CC BY 4.0**；完整许可见根目录 `LICENSE` 与 `LICENSES/`，署名与第三方组件见 `README.md`。

本项目包含或依赖以下第三方内容：

1. **Godot Engine 4.7.2**
   - 许可：MIT License
   - 来源：https://godotengine.org
   - 用途：游戏引擎运行时。

2. **Noto Sans / Noto Serif CJK SC（思源黑体 / 思源宋体同源）**
   - 文件：`assets/fonts/NotoSansCJKsc-Regular.otf`、`assets/fonts/NotoSerifCJKsc-Bold.otf`
   - 许可：SIL Open Font License 1.1（全文见 `assets/fonts/OFL.txt`）
   - 来源：https://github.com/notofonts/noto-cjk
   - 用途：正文无衬线与标题衬线；已随项目分发，不再依赖 Windows 系统字体。

3. **霞鹜文楷 LXGW WenKai Medium**
   - 文件：`assets/fonts/LXGWWenKai-Medium.ttf`
   - 许可：SIL Open Font License 1.1（全文见 `assets/fonts/OFL-LXGW.txt`）
   - 来源：https://github.com/lxgw/LxgwWenKai
   - 用途：剧情台词、史料风味文字。

4. **音效素材（CC0）**
   - Kenney Impact Sounds：CC0 1.0，https://kenney.nl/assets/impact-sounds
   - Freesound 选段：CC0 1.0；作者/ID/链接见 `assets/audio/SOURCES.md`
   - 游戏内 OGG 为裁剪/淡出/转码版本；原始文件在 `assets/audio/_source/`。

5. **背景音乐（AI 生成）**
   - 生成工具：ACE-Step 1.5（官方仓库 `ace-step/ACE-Step-1.5`，代码 MIT）
   - 模型：`ACE-Step/Ace-Step1.5`（`acestep-v15-turbo`，模型页许可 MIT；模型卡说明生成音乐可用于商业用途）
   - 生成日期：2026-11-27；未使用参考音频，纯文本提示词生成；未开 LM。
   - 人工处理：循环区间剪切、40 ms 交叉淡化、提示音尾部淡出、约 −16 LUFS 响度统一、OGG Vorbis 转码。
   - 每首 seed、采用区间与许可证副本：`assets/audio/SOURCES.md`、`assets/audio/licenses/`。

6. **项目自制内容**
   - GDScript 代码、JSON 配置、体素模型（Blender 脚本生成）、章节文案初稿。
   - 作者：项目开发者与所列 AI 工具；详见 `docs/AI_USAGE_AND_ASSET_LICENSES.md`。

7. **未使用的第三方素材**
   - `requests/` 下的 PDF、照片、民俗资料仅作内部参考，未进入游戏包；使用前需另行确认授权。

本项目不包含任何来自《我的世界》《我的世界：地下城》《帝国时代》或其他商业游戏的素材、音频、字体或代码。
