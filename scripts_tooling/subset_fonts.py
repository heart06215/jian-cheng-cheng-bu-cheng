#!/usr/bin/env python3
"""按游戏实际文本重新生成字体子集。

只收集会被界面/剧情显示的内容：scripts、content、scenes、project.godot。
新增文案后重新运行本脚本，再让 Godot 重新导入字体。
"""
from pathlib import Path
import sys

from fontTools import subset

ROOT = Path(__file__).resolve().parent.parent
SOURCES = [ROOT / "scripts", ROOT / "content", ROOT / "scenes"]
SUFFIXES = {".gd", ".json", ".tscn", ".tres", ".godot"}
FONTS = [
    ROOT / "assets/fonts/NotoSansCJKsc-Regular.otf",
    ROOT / "assets/fonts/NotoSerifCJKsc-Bold.otf",
    ROOT / "assets/fonts/LXGWWenKai-Medium.ttf",
]
EXTRA = (
    "".join(chr(i) for i in range(0x20, 0x7F))
    + "\u00a0\u3000"
    + "·—…“”‘’《》〈〉「」『』【】〔〕"
    + "×÷→←↑↓‹›▸▾●○◆◇■□✓✕⚠％＋－／＃：；！？、。，￥"
)


def collect_chars() -> str:
    chars = set(EXTRA)
    for source in SOURCES:
        for path in source.rglob("*"):
            if path.is_file() and path.suffix.lower() in SUFFIXES:
                try:
                    chars.update(path.read_text(encoding="utf-8"))
                except UnicodeDecodeError:
                    pass
    try:
        chars.update((ROOT / "project.godot").read_text(encoding="utf-8"))
    except UnicodeDecodeError:
        pass
    return "".join(sorted(chars))


def subset_font(path: Path, text: str) -> None:
    options = subset.Options()
    options.name_IDs = ["*"]
    options.name_legacy = True
    options.name_languages = ["*"]
    options.notdef_outline = True
    options.recommended_glyphs = True
    options.symbol_cmap = True
    options.legacy_cmap = True
    options.glyph_names = True
    options.drop_tables += ["DSIG"]
    font = subset.load_font(str(path), options)
    subsetter = subset.Subsetter(options)
    subsetter.populate(text=text)
    subsetter.subset(font)
    tmp = path.with_suffix(path.suffix + ".subset")
    font.save(str(tmp))
    font.close()
    old_size = path.stat().st_size
    tmp.replace(path)
    new_size = path.stat().st_size
    print(f"{path.name}: {old_size / 1024 / 1024:.1f} MB -> {new_size / 1024 / 1024:.1f} MB")


def main() -> int:
    text = collect_chars()
    (ROOT / "assets/fonts/subset_chars.txt").write_text(text, encoding="utf-8")
    print(f"字符数：{len(text)}")
    for font in FONTS:
        if not font.exists():
            print(f"缺少字体：{font}", file=sys.stderr)
            return 1
        subset_font(font, text)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
