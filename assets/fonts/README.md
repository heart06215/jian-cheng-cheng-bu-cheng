# 字体子集说明

为压缩发行包，三套字体已按游戏实际文本做子集化，不再携带完整 CJK 字库。

- `NotoSansCJKsc-Regular.otf`：正文
- `NotoSerifCJKsc-Bold.otf`：标题
- `LXGWWenKai-Medium.ttf`：剧情/史料

## 重新生成

新增剧情、卡牌、建筑或界面文案后，在仓库根目录运行：

```bash
python scripts_tooling/subset_fonts.py
```

脚本会扫描 `scripts/`、`content/`、`scenes/` 和 `project.godot` 的字符，重新生成字体并写入 `subset_chars.txt`。随后让 Godot 重新导入字体即可。

> 许可不变：Noto Sans / Noto Serif CJK SC 与 LXGW WenKai 均为 SIL Open Font License 1.1，见 `OFL.txt`、`OFL-LXGW.txt`。
