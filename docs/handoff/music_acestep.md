# 音乐任务书：用 ACE-Step 1.5 本地生成

> 版本：2026-11-27 ｜ 编写：Opus ｜ 生成：用户本机运行 ACE-Step 1.5（也可以交给能操作本机的 AI 代理）｜ 接入：DeepSeek（问题清单 P1-24）
> **接入状态（2026-11-27）：** `deliver_MUSIC_20261127/` 已收到 10 首 WAV；已按第 5 节剪切/交叉淡化/响度统一并转为 OGG 接入。**尚未经过用户人耳试听**，可能换曲或重剪。参数、seed 与许可证见 `assets/audio/SOURCES.md`。
> **本文取代 `docs/handoff/suno_music.md`**（Grokbot 没接入 Suno，方案作废）。曲目设计不变，只改了生成方式。
> “完成”= 交付音频文件 + 参数记录。遇到本文没写清的地方，自己做合理决定，记进 `README_music.md` 的“自行决定事项”。

---

## 0. 先读这一页

### 0.1 游戏是什么

《永昌堡》：明代嘉靖到清初，浙江温州永昌堡抗倭守城的历史题材守城游戏，方块体素画风。三关：

| 关卡 | 时间 | 内容 | 情绪 |
|---|---|---|---|
| 第一关 | 嘉靖三十七年（1558） | 王沛、王德叔侄率乡勇守临时木栅营寨，最后战死（剧情杀） | 雨夜、悲壮、以少敌多 |
| 第二关 | 崇祯五年（1632） | 海盗刘香率船队围攻永昌堡，守城成功 | 海风、炮火、昂扬 |
| 第三关 | 顺治五年（1648） | 何兆龙引海盗船千余来犯，邻堡失守，永昌堡独守八十余日 | 黄昏、疲惫、坚韧 |

### 0.2 要做什么

10 首**纯器乐**：主菜单、城池备战、三关战斗、Boss 战、第一关过场、结算、胜利提示、失败提示。每首的参数和提示词见第 3 节。

### 0.3 ACE-Step 1.5 的基本情况（据官方 GitHub，2026-04）

- 开源，代码 MIT 许可；本地运行，显存不到 4 GB 也能跑。
- 单次可生成 **10 秒到 10 分钟**，所以 2–3 分钟的循环曲**一次就能出完整长度**，不用拼接。
- 一次最多批量生成 8 个版本。
- 输入有三块：**Caption（风格描述，最重要）**、**Lyrics（段落结构标签）**、**元数据参数**（时长、BPM、调式、拍号）。
- 官方建议：**BPM 和调式不要写进 Caption**，填在专门的参数栏里。
- 有“局部重绘”（Repaint）功能，可以只重新生成某一段，用来修坏掉的小节。

---

## 1. 安装与模型选择

### 1.1 安装（Windows）

1. 官方仓库：`https://github.com/ace-step/ACE-Step-1.5`。Windows 可以用仓库安装说明里的**便携包**（依赖已装好），或者按说明用 `uv sync` 安装。
2. 运行 `start_gradio_ui.bat`，浏览器打开 `http://localhost:7860`。第一次启动会自动下载模型。
3. 需要 Python 3.11–3.12；有 NVIDIA 显卡最好。

### 1.2 选哪个模型（按显存）

| 显存 | DiT 模型 | LM 模型 |
|---|---|---|
| ≤ 6 GB（如 RTX 4050 笔记本） | `acestep-v15-turbo`（2B） | 不开 LM（只用 DiT） |
| 6–8 GB | 2B turbo | `acestep-5Hz-lm-0.6B` |
| 8–16 GB | 2B turbo 或 sft | 0.6B（8–12 GB）/ 1.7B（12–16 GB） |
| 16–24 GB | 2B sft 或 XL turbo | 1.7B |
| ≥ 24 GB | XL sft | 4B |

- 官方界面会按显卡自动选配置，一般不用改。
- **不开 LM 时**，模型不会帮你扩写提示词，所以第 3 节的 Caption 要**原样完整填进去**，不要删短。
- 开了 LM 时，先**关掉“自动改写提示词”**（Query Rewriting）再生成，否则它可能把乐器改成别的；关不了就在 README 里记一笔。

### 1.3 授权与记录

- 代码是 MIT 许可。模型权重和生成内容的使用条款，以 Hugging Face 模型页 `ACE-Step/Ace-Step1.5` 上写的为准，生成前看一眼并截图存档。
- 官方要求使用者确认生成内容的原创性、**说明用了 AI**。比赛材料里照实写“背景音乐由 ACE-Step 1.5 生成”。
- 不要用“参考音频”功能喂任何现成音乐、游戏原声、影视配乐。

---

## 2. 全局规则

### 2.1 风格锁：明代中国，不是日本

- **用这些乐器**：古筝（guzheng）、琵琶（pipa）、笛子（dizi）、箫（xiao）、二胡（erhu）、唢呐（suona）、笙（sheng）、中国大鼓（Chinese war drums）、锣（gong）、钹（cymbals）、木鱼（woodblock）、梆子（clapper）；可加管弦乐团弦乐与低音铜管垫底。
- **禁止**：日本太鼓、尺八、日本筝、三味线、日式音阶。Caption 里**不要出现** taiko、Japanese、samurai、ninja、anime 这些词，否则模型会往日式方向跑。
- **禁止**：合成器主奏、电吉他、Trap 鼓组、Dubstep、流行唱腔。
- 旋律用**五声音阶**（Caption 里写 pentatonic）。
- 全部**纯器乐**。Boss 战和主题曲允许“无词合唱长音”垫底，不能有可辨认的歌词。

### 2.2 每首的生成步骤

1. 在界面里填：
   - **Caption** ← 第 3 节该曲的 Caption（英文原样复制）；
   - **Lyrics** ← 第 3 节该曲的 Lyrics（只有段落标签，全部是 `[Instrumental ...]` 之类的器乐段，**没有歌词**）；
   - **Duration / BPM / Key / Time signature** ← 第 3 节参数表；
   - 界面上如果有“纯器乐 / Instrumental”选项，**勾上**。
2. **批量数设 4**，生成一批，逐个听，按 2.4 自检挑一个。
3. 都不满意：先改 Caption（比如加重某件乐器、去掉冲突的词）再生成；**最多 5 批**。
4. 整体好、只有某一段坏（比如 1:40 处鼓乱了）：用 **Repaint** 只重画那一段，不要整首重来。
5. 选中的版本导出 **WAV**（48 kHz 立体声），记下它的**随机种子（seed）**和全部参数。

### 2.3 循环曲的要求

- 生成时让结尾回到开头的调和速度（Caption 里已写 `ends on the tonic, returning to the opening section`）。
- Lyrics 里结尾段用 `[Outro - returns to intro]`，**不要用** `[Fade Out]`，也不要结尾一声大鼓收住。
- 循环剪辑由 DeepSeek 做；生成的人只需要在 README 写出听到的“适合循环的起止时间点”（例如 `0:08 – 2:16`）。

### 2.4 自检表（每首挑选时逐条过，结果写进 `prompts_music.md`）

- [ ] 纯器乐，没有可辨认的人声歌词
- [ ] 至少一件中国民族乐器主奏，没有日式乐器和日式音阶的感觉
- [ ] 情绪和第 3 节要求一致
- [ ] 速度稳定，没有中途突然变速
- [ ] 混音干净，没有破音、没有乐器突然消失
- [ ] 作背景音乐不抢戏：高音唢呐不能一直盖住全部（Boss 曲除外）
- [ ] 时长达到参数表要求

---

## 3. 曲目

| # | 文件名 | 用在 | 时长（秒） | BPM | 调式 | 循环 | 优先级 |
|---|---|---|---:|---:|---|---|---|
| 1 | `bgm_menu` | 主菜单 | 150 | 85 | D Major | 是 | P0 |
| 2 | `bgm_prep` | 城池备战（三关通用） | 180 | 95 | G Major | 是 | P0 |
| 3 | `bgm_battle_ch01` | 第一关战斗 | 180 | 122 | A minor | 是 | P0 |
| 4 | `bgm_battle_ch02` | 第二关战斗 | 180 | 132 | D Major | 是 | P0 |
| 5 | `bgm_battle_ch03` | 第三关战斗 | 180 | 112 | E minor | 是 | P1 |
| 6 | `bgm_boss` | 关底 Boss 登场后 | 150 | 145 | D minor | 是 | P0 |
| 7 | `bgm_cutscene_ch01` | 第一关剧情杀过场 | 110 | 66 | A minor | 否 | P0 |
| 8 | `bgm_results` | 结算页 | 120 | 80 | G Major | 是 | P1 |
| 9 | `sting_victory` | 守城成功提示 | 30 | 120 | D Major | 否 | P1 |
| 10 | `sting_defeat` | 城防失守提示 | 30 | 70 | A minor | 否 | P1 |

- 拍号全部 **4/4**。
- 调式是建议值（官方说 C、G、D、Am、Em 这类常见调最稳定）；某首在这个调上总出问题，可以换成邻近常见调，记进 README。
- 两个提示音要 30 秒原曲，DeepSeek 从里面剪 6–10 秒。

### 3.1 `bgm_menu` 主菜单主题

- **情绪**：庄严、怀古，带一点悲壮，像站在老城墙上看海。这是全游戏的**主题旋律，要好记**。
- **Caption**：
```text
epic Chinese historical orchestral theme, Ming dynasty, majestic and nostalgic, dizi flute lead melody, guzheng arpeggios,
warm lush string pads, deep Chinese war drums enter in the second half, wordless choir pads, pentatonic melody,
memorable main theme, cinematic but restrained, high-fidelity orchestral recording, instrumental, no vocals,
ends on the tonic, returning to the opening section
```
- **Lyrics**：
```text
[Intro - guzheng arpeggios]

[Instrumental - dizi main theme]

[Instrumental - main theme with war drums and choir pads]

[Bridge - strings]

[Instrumental - dizi main theme]

[Outro - returns to intro]
```

### 3.2 `bgm_prep` 城池备战

- **情绪**：平和、勤劳、有生活气息；城里在收粮、伐木、操练，远方隐约不安。**会听很久，不能腻**。
- **Caption**：
```text
calm Chinese folk instrumental, Ming dynasty walled town daily life, pipa and guzheng dialogue, light dizi ornaments,
woodblock and clapper rhythm, gentle and warm, slight underlying tension, pentatonic, no heavy drums,
background music for a strategy game, warm intimate recording, instrumental, no vocals,
ends on the tonic, returning to the opening section
```
- **Lyrics**：
```text
[Intro - guzheng]

[Instrumental - pipa and guzheng dialogue]

[Instrumental - dizi ornaments]

[Breakdown - woodblock and pipa]

[Instrumental - pipa and guzheng dialogue]

[Outro - returns to intro]
```

### 3.3 `bgm_battle_ch01` 第一关：雨夜营寨

- **情绪**：紧张、压抑、以少敌多；雨夜里乡勇拼命守寨。比后两关更暗、更沉。
- **Caption**：
```text
dark tense Chinese battle music, rainy night, outnumbered villagers defending a wooden camp, erhu urgent melody,
relentless low Chinese war drums, pipa tremolo, staccato low strings, minor pentatonic feel, gritty and desperate,
no choir, raw cinematic recording, instrumental, no vocals, ends on the tonic, returning to the opening section
```
- **Lyrics**：
```text
[Intro - low drums and pipa tremolo]

[Instrumental - erhu urgent melody] [high energy]

[Instrumental - staccato strings and war drums]

[Breakdown - pipa tremolo] [low energy]

[Instrumental - erhu urgent melody] [high energy]

[Outro - returns to intro]
```

### 3.4 `bgm_battle_ch02` 第二关：海寇围城

- **情绪**：昂扬、激烈、有气势；守军在坚城上迎击海盗船队，有胜算。
- **Caption**：
```text
heroic Chinese battle music, defenders on a stone fortress wall against a pirate fleet, suona lead melody in mid register,
powerful Chinese war drums, gongs and cymbals, low brass support, driving strings, major pentatonic,
energetic and confident, punchy cinematic recording, instrumental, no vocals,
ends on the tonic, returning to the opening section
```
- **Lyrics**：
```text
[Intro - war drums and gongs]

[Instrumental - suona heroic melody] [high energy]

[Instrumental - driving strings and brass]

[Drum Break - Chinese war drums]

[Instrumental - suona heroic melody] [high energy]

[Outro - returns to intro]
```

### 3.5 `bgm_battle_ch03` 第三关：孤城久守

- **情绪**：疲惫但坚韧；围城八十多天，粮少人乏，但不认输。比第二关慢、更厚重。
- **Caption**：
```text
weary but resolute Chinese siege music, a lone fortress under months-long siege, xiao and sheng long melodic lines,
heavy string section, steady deep Chinese war drums, brief erhu and suona surge in the middle, pentatonic,
solemn determination, warm heavy cinematic recording, instrumental, no vocals,
ends on the tonic, returning to the opening section
```
- **Lyrics**：
```text
[Intro - xiao solo]

[Instrumental - xiao and sheng melody]

[Instrumental - heavy strings and steady drums]

[Build - erhu and suona surge] [building energy]

[Instrumental - xiao and sheng melody]

[Outro - returns to intro]
```

### 3.6 `bgm_boss` 关底主将

- **情绪**：全游戏最激烈的一首；敌方主将亲自上阵，压迫感强。
- **Caption**：
```text
intense Chinese boss battle music, enemy warlord enters the battlefield, piercing suona lead, rapid Chinese war drums and gongs,
wordless male choir chants, aggressive brass stabs, fast string ostinato, pentatonic, high pressure and epic,
powerful cinematic recording, instrumental, no lyrics, ends on the tonic, returning to the opening section
```
- **Lyrics**：
```text
[Intro - gongs and war drums]

[Instrumental - suona lead] [aggressive]

[Instrumental - brass stabs and wordless choir]

[Climax - full orchestra and drums] [explosive]

[Instrumental - suona lead] [aggressive]

[Outro - returns to intro]
```

### 3.7 `bgm_cutscene_ch01` 第一关过场：叔侄战死

- **用法**：第一关打到 150 秒时暂停，播 4 张插画加对话（王沛、王德断后掩护族人撤离，最后战死），约 1 分半。**不循环**，从头放到尾。
- **情绪**：悲恸、庄重、克制，不煽情；最后一段要有一点希望（次年族人筑起永昌堡）。
- **Caption**：
```text
sorrowful Chinese elegy, two Ming dynasty heroes sacrifice themselves so their clan can escape, solo xiao opening,
erhu joins, slow string swell to an emotional peak with one low gong, then quiet guzheng ending with a glimmer of hope,
pentatonic, restrained and dignified, not melodramatic, intimate cinematic recording, instrumental, no vocals
```
- **Lyrics**：
```text
[Intro - solo xiao] [low energy]

[Instrumental - xiao and erhu lament] [melancholic]

[Build - strings swell] [building energy]

[Instrumental - emotional peak with low gong]

[Outro - quiet guzheng, hopeful ending]
```
- 这首要**自然收尾**，不要求循环。

### 3.8 `bgm_results` 结算页

- **情绪**：战后回望，平静、略带感慨；胜负都用这首。
- **Caption**：
```text
reflective Chinese instrumental after a battle, guzheng lead, soft dizi quoting a heroic theme, gentle strings, no drums,
calm and contemplative, pentatonic, warm intimate recording, instrumental, no vocals,
ends on the tonic, returning to the opening section
```
- **Lyrics**：
```text
[Intro - guzheng]

[Instrumental - guzheng and soft dizi theme]

[Instrumental - gentle strings]

[Outro - returns to intro]
```

### 3.9 `sting_victory` 胜利提示

- **用法**：守城成功时播 6–10 秒。生成 30 秒，在 README 里写出最好的 6–10 秒片段（如 `0:02 – 0:10`）。
- **Caption**：
```text
short triumphant Chinese fanfare, suona and brass flourish, big Chinese drum hits, gong crash, cymbals, bright major pentatonic,
celebratory victory sting for a game, starts strong immediately, instrumental, no vocals
```
- **Lyrics**：
```text
[Instrumental - fanfare] [euphoric]

[Outro]
```

### 3.10 `sting_defeat` 失败提示

- **用法**：城防失守时播 6–10 秒，做法同上。
- **Caption**：
```text
short somber Chinese defeat sting, low erhu descending phrase, one deep gong, slow string fall, minor pentatonic,
mournful game over sting, starts immediately, instrumental, no vocals
```
- **Lyrics**：
```text
[Instrumental - erhu descending phrase] [melancholic]

[Outro]
```

---

## 4. 交付

### 4.1 目录

```text
deliver_MUSIC_<YYYYMMDD>/
  raw/
    bgm_menu.wav                # 选中版本，WAV 48 kHz
    bgm_prep.wav
    bgm_battle_ch01.wav
    bgm_battle_ch02.wav
    bgm_battle_ch03.wav
    bgm_boss.wav
    bgm_cutscene_ch01.wav
    bgm_results.wav
    sting_victory.wav
    sting_defeat.wav
  candidates/                   # 没选中的版本，文件名加 _v1 _v2 …（可以只留每首最好的 2 个）
  prompts_music.md              # 每首：每批的 Caption、Lyrics、参数、seed、自检结果、为什么选这个
  README_music.md               # 见 4.2
  license/                      # Hugging Face 模型页的许可证截图
```

### 4.2 `README_music.md` 必须写

1. ACE-Step 版本、用的 DiT 模型和 LM 模型（或“未开 LM”）、显卡型号。
2. 每首：时长、BPM、调式、seed、**建议循环区间**；两个提示音的**建议剪辑区间**。
3. 用 Repaint 修过哪些段落。
4. 自行决定事项（改过哪些提示词、换过哪个调式、为什么）。
5. 已知问题。

### 4.3 不要做的事

- 不要剪辑、不要转格式、不要调音量，交原始 WAV，DeepSeek 统一处理。
- 不要用它做音效（刀剑、爆炸、点击声）。
- 不要用参考音频功能喂现成音乐。
- 不要生成有歌词的版本。

---

## 5. 接入说明（DeepSeek，问题清单 P1-24）

1. 用 ffmpeg 把循环曲剪到 README 给的循环区间，首尾做 20–50 ms 交叉淡化，确认无缝；两个提示音剪到 6–10 秒，结尾 0.5 秒淡出；过场曲保留完整。
2. 统一响度约 −16 LUFS（提示音可以 −14），转 **OGG Vorbis**（质量 6），放 `assets/audio/bgm/`，文件名同上。
3. `audio_manager.gd` 的 `MUSIC_PATHS` 改为：`menu / prep / battle_ch01 / battle_ch02 / battle_ch03 / boss / cutscene_ch01 / results`；战斗按关卡选曲；`victory / defeat` 改为播提示音。OGG 循环在导入设置里打开 loop（不再用 WAV 的循环写法）。
4. 主菜单和章节选择播 `menu`，城池播 `prep`，战斗按关卡播 `battle_chXX`，Boss 登场切 `boss`，第一关过场切 `cutscene_ch01`，结算播 `results`；切换做 0.5–1 秒淡入淡出。
5. 在 `assets/audio/SOURCES.md` 和 `docs/AI_USAGE_AND_ASSET_LICENSES.md` 登记：ACE-Step 1.5 生成、模型版本、生成日期、每首的 seed 与参数、许可证截图位置。
6. 旧程序生成 `bgm_*.wav` 已在 2026-11-27 精简时移除；需要回退时从 Git 历史或 `deliver_MUSIC_20261127/raw/` 取源 WAV。

---

## 6. 交给 AI 代理时的开场指令（自己生成的话可以跳过）

```text
你负责本项目的游戏音乐，用本机的 ACE-Step 1.5（Gradio 界面 http://localhost:7860）生成。
请完整阅读 docs/handoff/music_acestep.md，按第 3 节逐首生成 10 首纯器乐。

规则：
- 每首把第 3 节的 Caption、Lyrics 原样填入；Duration / BPM / Key / 拍号按第 3 节参数表填；有“纯器乐”选项就勾上；
  开了 LM 的话先关掉自动改写提示词。
- 中国明代风格：古筝、琵琶、笛子、箫、二胡、唢呐、笙、中国大鼓、锣钹；禁止日式乐器和日式音阶，Caption 里不要出现 Japanese / taiko / samurai。
- 每批生成 4 个，按第 2.4 节自检挑最好的，最多 5 批；局部坏了用 Repaint 修那一段。
- 循环曲结尾不要淡出、不要突然停；在 README 写出建议循环区间。
- 导出 WAV 48 kHz，记录 seed 和全部参数。

优先级：P0 先做 bgm_menu、bgm_prep、bgm_battle_ch01、bgm_battle_ch02、bgm_boss、bgm_cutscene_ch01。
交付目录 deliver_MUSIC_<日期>/，结构见第 4.1 节，必须附 prompts_music.md、README_music.md 和许可证截图。
不剪辑、不转格式、不调音量，不做音效，不生成有歌词的版本。
```
