# 音乐任务书：交给 Grokbot（调用 Suno 生成）

> 版本：2026-11-27 ｜ 编写：Opus ｜ 执行：Grokbot 调用 Suno ｜ 接入：项目主开发（DeepSeek，问题清单 P1-24）
> **执行状态：** 截至 2026-11-27 尚未收到 `deliver_MUSIC_*` 音频包；主开发无法接入/剪辑，当前仍使用程序生成的 3 段旧 BGM。收到 `raw/`、`prompts_music.md`、`README_music.md` 后按第 4 节接入。
> **“完成”= 交付音频文件 + 提示词记录。** 只交计划、文字描述、“建议这样做”都算未完成。
> 遇到本文没写清的地方：自己做合理决定，写进 `README_music.md` 的“自行决定事项”，然后继续做，不要停下来等。

---

## 0. 先读这一页

### 0.1 游戏是什么

《永昌堡》：明代嘉靖到清初，浙江温州永昌堡抗倭守城的历史题材守城游戏，画面是**方块体素风格**。三关：

| 关卡 | 时间 | 内容 | 情绪 |
|---|---|---|---|
| 第一关 | 嘉靖三十七年（1558） | 王沛、王德叔侄率乡勇在临时木栅营寨抗倭，最后战死（剧情杀） | 雨夜、悲壮、以少敌多 |
| 第二关 | 崇祯五年（1632） | 海盗刘香率船队围攻永昌堡，守城成功 | 海风、炮火、昂扬 |
| 第三关 | 顺治五年（1648） | 何兆龙引海盗船千余来犯，邻堡失守，永昌堡独守八十余日 | 黄昏、疲惫、坚韧 |

### 0.2 要做什么

10 首**纯器乐**（没有歌词、没有人声唱词），用在主菜单、城池备战、三关战斗、Boss 战、第一关过场、胜负提示。每首的用途、时长、情绪、乐器、提示词都在第 2 节。

### 0.3 现状

游戏里只有 3 段程序生成的循环音乐（`assets/audio/bgm/bgm_prep.wav`、`bgm_battle.wav`、`bgm_boss.wav`），很单薄。本批全部替换。

---

## 1. 全局规则

### 1.1 风格锁：明代中国，不是日本

- **用这些乐器**：古筝（guzheng）、琵琶（pipa）、笛子（dizi）、箫（xiao）、二胡（erhu）、唢呐（suona）、笙（sheng）、中国大鼓（Chinese war drums）、锣（gong）、钹（cymbals）、木鱼、梆子；可以配管弦乐团的弦乐和低音铜管垫底。
- **禁止**：日本太鼓（taiko）、尺八（shakuhachi）、日本筝（koto）、三味线（shamisen）、日式音阶（都节、阳音阶）。提示词里**不要出现** taiko、Japanese、samurai、ninja、anime 这些词——Suno 会往日式方向跑。
- **禁止**：电子合成器主奏、电吉他、Trap 鼓组、Dubstep、流行唱腔。
- 调式优先用**五声音阶**（宫、商、角、徵、羽调式）。
- 全部**纯器乐**。Boss 战和主题曲可以有**无词合唱的长音**（“啊——”的人声垫底），但不能有可辨认的歌词。

### 1.2 Suno 操作规范

1. 用 **Custom 模式**，打开 **Instrumental（纯器乐）**。
2. **Style of Music** 栏填第 2 节每首的“风格提示词”（英文），原样复制，不要加艺人名、乐队名、游戏名、电影名（Suno 会拒绝或抄风格）。
3. **Lyrics** 栏只填第 2 节给的**结构标签**（如 `[Intro] [Main Theme] [Bridge] [Outro]`），不填任何歌词。结构标签帮助 Suno 安排段落。
4. **Title** 填文件名（如 `bgm_menu`）。
5. 用当前最新的模型版本，每首至少生成 **2 次（4 个版本）**，按 1.4 自检挑最好的一个。都不过就改提示词再生成，**最多 5 轮**。
6. 需要延长时用 **Extend**，从上一段结尾接着生成，提示词不变。
7. 能下载 **WAV** 就下 WAV；只能下 MP3 就下 MP3（320 kbps）。
8. **版权**：Suno 免费账号生成的音乐通常不能商用；比赛作品请用**付费账号**生成，并保留每首的生成页面链接作为记录。具体以 Suno 当前的服务条款为准，在 README 里写明用的是哪种账号。

### 1.3 循环音乐的要求

游戏里的背景音乐是**循环播放**的。Suno 不能直接生成无缝循环，所以：

- 生成时让结尾**回到开头的调和速度**（提示词里已经写了 `ends on the tonic, same tempo as the intro`）。
- **不要**淡出结尾、不要突然停住、不要结尾加大鼓“咚”一声收尾。
- 循环剪辑由主开发做（找到小节线切开、首尾交叉淡化），Grokbot 只需要交原始文件，并在 README 里写出你听到的“适合循环的起止时间点”（例如 `0:08 – 2:16`）。

### 1.4 自检表（每首挑选时逐条过，结果写进 `prompts_music.md`）

- [ ] 纯器乐，没有可辨认的歌词
- [ ] 听得出中国民族乐器（至少一件主奏），没有日式乐器和日式音阶的感觉
- [ ] 情绪和第 2 节要求一致（战斗曲紧张、备战曲平和）
- [ ] 速度稳定，没有中途突然变速（会破坏循环）
- [ ] 混音干净，没有破音、没有乐器突然消失
- [ ] 作为背景音乐不抢戏：没有一直尖锐的高音唢呐盖住全部（Boss 曲除外）
- [ ] 时长达到第 2 节要求（不够就 Extend）

---

## 2. 曲目清单

| # | 文件名 | 用在 | 时长 | 循环 | 优先级 |
|---|---|---|---|---|---|
| 1 | `bgm_menu` | 主菜单 | 2:00–2:30 | 是 | P0 |
| 2 | `bgm_prep` | 城池备战（三关通用） | 2:30–3:00 | 是 | P0 |
| 3 | `bgm_battle_ch01` | 第一关战斗 | 2:30–3:00 | 是 | P0 |
| 4 | `bgm_battle_ch02` | 第二关战斗 | 2:30–3:00 | 是 | P0 |
| 5 | `bgm_battle_ch03` | 第三关战斗 | 2:30–3:00 | 是 | P1 |
| 6 | `bgm_boss` | 关底 Boss 登场后 | 2:00–2:30 | 是 | P0 |
| 7 | `bgm_cutscene_ch01` | 第一关剧情杀过场（王沛、王德战死） | 1:30–2:00 | 否 | P0 |
| 8 | `bgm_results` | 结算页 | 1:30–2:00 | 是 | P1 |
| 9 | `sting_victory` | 守城成功提示 | 交 ≥30 秒原曲，主开发剪 6–10 秒 | 否 | P1 |
| 10 | `sting_defeat` | 城防失守提示 | 同上 | 否 | P1 |

### 2.1 `bgm_menu` 主菜单主题

- **情绪**：庄严、怀古，带一点悲壮；像站在老城墙上看海。这是游戏的“主题旋律”，**旋律要好记**，后面的曲子可以借用它的动机。
- **速度**：80–90 BPM，宫调式或徵调式。
- **主奏**：笛子奏主旋律，古筝分解和弦铺底，弦乐长音，第二遍主旋律加入低音大鼓和无词合唱。
- **风格提示词**：
```text
epic Chinese historical orchestral theme, Ming dynasty, majestic and nostalgic, dizi flute lead melody, guzheng arpeggios,
warm string pads, deep Chinese war drums enter in the second half, wordless choir pads, pentatonic scale, 85 BPM,
memorable main theme, cinematic but restrained, ends on the tonic, same tempo as the intro, instrumental
```
- **结构标签**：`[Intro] [Main Theme] [Main Theme with drums] [Bridge] [Main Theme] [Outro]`

### 2.2 `bgm_prep` 城池备战

- **情绪**：平和、勤劳、有生活气息；城里在收粮、伐木、操练，但远方有隐约的不安。**会听很久，不能腻**。
- **速度**：90–100 BPM，轻快。
- **主奏**：琵琶和古筝对答，笛子偶尔点缀，梆子、木鱼打轻节奏，**不要大鼓**。
- **风格提示词**：
```text
calm Chinese folk instrumental, Ming dynasty walled town daily life, pipa and guzheng dialogue, light dizi ornaments,
woodblock and clapper rhythm, gentle and warm, slight underlying tension, pentatonic, 95 BPM, no heavy drums,
loopable background music for a strategy game, ends on the tonic, same tempo as the intro, instrumental
```
- **结构标签**：`[Intro] [Verse] [Verse variation] [Bridge] [Verse] [Outro]`

### 2.3 `bgm_battle_ch01` 第一关：雨夜营寨

- **情绪**：紧张、压抑、以少敌多；雨夜里乡勇拼命守寨。比后两关更暗、更沉。
- **速度**：120–125 BPM，羽调式（偏小调感）。
- **主奏**：二胡奏急促旋律，低音大鼓持续推进，琵琶轮指制造紧张，弦乐低音断奏。
- **风格提示词**：
```text
dark tense Chinese battle music, rainy night, outnumbered villagers defending a wooden camp, erhu urgent melody,
relentless low Chinese war drums, pipa tremolo, staccato low strings, minor pentatonic feel, 122 BPM, gritty and desperate,
no choir, loopable, ends on the tonic, same tempo as the intro, instrumental
```
- **结构标签**：`[Intro] [Battle A] [Battle B] [Breakdown] [Battle A] [Outro]`

### 2.4 `bgm_battle_ch02` 第二关：海寇围城

- **情绪**：昂扬、激烈、有气势；守军在坚城上迎击海盗船队，有胜算。
- **速度**：130–135 BPM，宫调式。
- **主奏**：唢呐奏主旋律（中音区，不要一直顶在最高音），大鼓和锣钹密集，铜管低音加厚，可以借用主菜单主题的动机。
- **风格提示词**：
```text
heroic Chinese battle music, defenders on a stone fortress wall against a pirate fleet, suona lead melody in mid register,
powerful Chinese war drums, gongs and cymbals, low brass support, driving strings, major pentatonic, 132 BPM,
energetic and confident, loopable, ends on the tonic, same tempo as the intro, instrumental
```
- **结构标签**：`[Intro] [Battle A] [Battle B] [Drum Break] [Battle A] [Outro]`

### 2.5 `bgm_battle_ch03` 第三关：孤城久守

- **情绪**：疲惫但坚韧；围城八十多天，粮少人乏，但不认输。比第二关慢、更厚重。
- **速度**：110–115 BPM，商调式或羽调式。
- **主奏**：箫或笙奏长线条旋律，弦乐厚重，大鼓沉稳（不密集），中段二胡和唢呐短暂爆发。
- **风格提示词**：
```text
weary but resolute Chinese siege music, a lone fortress under months-long siege, xiao and sheng long melodic lines,
heavy string section, steady deep Chinese war drums, brief erhu and suona surge in the middle, pentatonic, 112 BPM,
solemn determination, loopable, ends on the tonic, same tempo as the intro, instrumental
```
- **结构标签**：`[Intro] [Siege A] [Siege B] [Surge] [Siege A] [Outro]`

### 2.6 `bgm_boss` 关底主将

- **情绪**：最激烈的一首；敌方主将亲自上阵，压迫感强。
- **速度**：140–150 BPM。
- **主奏**：唢呐高音、密集大鼓与锣、无词男声合唱低吼长音、铜管强奏。
- **风格提示词**：
```text
intense Chinese boss battle music, enemy warlord enters the battlefield, piercing suona lead, rapid Chinese war drums and gongs,
wordless male choir chants, aggressive brass stabs, fast string ostinato, pentatonic, 145 BPM, high pressure and epic,
loopable, ends on the tonic, same tempo as the intro, instrumental
```
- **结构标签**：`[Intro] [Boss A] [Boss B] [Climax] [Boss A] [Outro]`

### 2.7 `bgm_cutscene_ch01` 第一关过场：叔侄战死

- **用法**：第一关打到 150 秒时暂停战斗，播 4 张插画加对话（王沛、王德决定断后掩护族人撤离，最后战死），约 1 分半。**不循环**，从头放到尾。
- **情绪**：悲恸、庄重、克制；不是煽情的大哭，是“为了让族人活下去”的牺牲。最后一段要有一点希望（次年族人筑起永昌堡）。
- **速度**：60–70 BPM，自由一些。
- **结构**：开头箫独奏 → 二胡加入、弦乐慢慢铺开 → 中段情绪最高（弦乐齐奏 + 一声低锣）→ 结尾安静下来，古筝几个音收在主调上，留一点光亮。
- **风格提示词**：
```text
sorrowful Chinese elegy, two Ming dynasty heroes sacrifice themselves so their clan can escape, solo xiao opening,
erhu joins, slow string swell to an emotional peak with one low gong, then quiet guzheng ending with a glimmer of hope,
pentatonic, 66 BPM, restrained and dignified, not melodramatic, cinematic, instrumental
```
- **结构标签**：`[Intro] [Lament] [Swell] [Peak] [Resolution] [End]`
- 这首**要有结尾**（自然收束），不要求循环。

### 2.8 `bgm_results` 结算页

- **情绪**：战后回望，平静、略带感慨；胜负都用这首。
- **速度**：75–85 BPM。
- **主奏**：古筝主奏，笛子轻吹主菜单主题的动机，弦乐垫底，无鼓。
- **风格提示词**：
```text
reflective Chinese instrumental after a battle, guzheng lead, soft dizi quoting a heroic theme, gentle strings, no drums,
calm and contemplative, pentatonic, 80 BPM, loopable, ends on the tonic, same tempo as the intro, instrumental
```
- **结构标签**：`[Intro] [Theme] [Theme variation] [Outro]`

### 2.9 `sting_victory` 胜利提示

- **用法**：守城成功时播放 6–10 秒。Suno 生成的曲子都比较长，所以交一首 ≥30 秒的原曲，并在 README 里写出你认为最好的 6–10 秒片段（如 `0:02 – 0:10`），主开发来剪。
- **风格提示词**：
```text
short triumphant Chinese fanfare, suona and brass flourish, big Chinese drum hits, gong crash, cymbals, bright major pentatonic,
celebratory victory sting for a game, starts strong immediately, instrumental
```
- **结构标签**：`[Fanfare] [Outro]`

### 2.10 `sting_defeat` 失败提示

- **用法**：城防失守时播放 6–10 秒，做法同上。
- **风格提示词**：
```text
short somber Chinese defeat sting, low erhu descending phrase, one deep gong, slow string fall, minor pentatonic,
mournful game over sting, starts immediately, instrumental
```
- **结构标签**：`[Sting] [Outro]`

---

## 3. 交付

### 3.1 目录

```text
deliver_MUSIC_<YYYYMMDD>/
  raw/
    bgm_menu.wav            # 选中版本，WAV 优先；没有就 .mp3
    bgm_prep.wav
    bgm_battle_ch01.wav
    bgm_battle_ch02.wav
    bgm_battle_ch03.wav
    bgm_boss.wav
    bgm_cutscene_ch01.wav
    bgm_results.wav
    sting_victory.wav
    sting_defeat.wav
  candidates/               # 每首没选中的版本，文件名加 _v1 _v2 …
  prompts_music.md          # 每首：每轮的风格提示词、结构标签、模型版本、生成链接、自检结果、为什么选这个版本
  README_music.md           # 见 3.2
```

### 3.2 `README_music.md` 必须写

1. 用的 Suno 账号类型（免费 / 付费）和模型版本。
2. 每首的：时长、BPM（你的估计）、**建议循环区间**（起止时间）、两个 sting 的**建议剪辑区间**。
3. 自行决定事项（改了哪些提示词、为什么）。
4. 已知问题（例如“第三关那首 1:40 处鼓有点乱”）。

### 3.3 不要做的事

- 不要剪辑、不要转格式、不要调音量——全部交原始文件，主开发统一处理。
- 不要用 Suno 做音效（刀剑、爆炸、点击声）。
- 不要上传或引用任何现成音乐、游戏原声、电影配乐作参考。
- 不要生成有歌词的版本。

---

## 4. 主开发接入说明（DeepSeek，问题清单 P1-24）

1. 用 ffmpeg 把循环曲剪到 README 给的循环区间，首尾做 20–50 ms 交叉淡化，确认无缝；两个 sting 剪到 6–10 秒，结尾 0.5 秒淡出；过场曲保留完整。
2. 统一响度约 −16 LUFS（sting 可以 −14），转成 **OGG Vorbis**（质量 6），放 `assets/audio/bgm/`，文件名同上。
3. `audio_manager.gd` 的 `MUSIC_PATHS` 改为：`menu / prep / battle_ch01 / battle_ch02 / battle_ch03 / boss / cutscene_ch01 / results`；按关卡选战斗曲；`victory / defeat` 改为播放 sting。OGG 循环在导入设置里打开 loop（不再用 WAV 的循环写法）。
4. 主菜单播 `menu`，章节选择也用 `menu`，城池播 `prep`，战斗按关卡播 `battle_chXX`，Boss 登场切 `boss`，第一关过场切 `cutscene_ch01`，结算播 `results`。切换时做 0.5–1 秒淡入淡出。
5. 在 `assets/audio/SOURCES.md` 和 `docs/AI_USAGE_AND_ASSET_LICENSES.md` 登记：Suno 生成、账号类型、生成日期、每首的生成链接。

---

## 5. 开场指令（直接粘贴给 Grokbot）

```text
你负责本项目的游戏音乐，用 Suno 生成。请完整阅读 docs/handoff/suno_music.md，按第 2 节逐首生成 10 首纯器乐。

规则：
- Suno 用 Custom 模式、打开 Instrumental；Style of Music 原样填第 2 节的英文风格提示词；Lyrics 只填给出的结构标签，不写歌词。
- 中国明代风格：古筝、琵琶、笛子、箫、二胡、唢呐、笙、中国大鼓、锣钹；禁止 taiko、尺八、koto、三味线和日式音阶，提示词里不要出现 Japanese / taiko / samurai 等词。
- 循环曲结尾不要淡出、不要突然停，回到开头的调和速度；循环剪辑由主开发做，你只在 README 写出建议循环区间。
- 每首至少生成 2 次（4 个版本），按第 1.4 节自检挑最好的一个，最多 5 轮。
- 能下 WAV 就下 WAV。比赛用请用付费账号，并记录每首的生成链接。

优先级：P0 先交 bgm_menu、bgm_prep、bgm_battle_ch01、bgm_battle_ch02、bgm_boss、bgm_cutscene_ch01；其余随后。
交付目录 deliver_MUSIC_<日期>/，结构见第 3.1 节；必须附 prompts_music.md 和 README_music.md。
不要剪辑、转格式或调音量，不要做音效，不要生成有歌词的版本。
完成 = 交付文件。遇到没写清的地方，自己做合理决定，写进 README 的“自行决定事项”，然后继续。
```
