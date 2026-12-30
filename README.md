# How Long Can You Stay F2P? · 你能坚持多久不充值？

> “我充值之后，玩这个游戏最难的是憋笑。”

Godot 4.5.1 · Web / Windows x64 · v0.2.1 · 简体中文 / English

一款讽刺付费碾压的单机物理擂台游戏。你的第一件武器是木棍。你的最后一件武器是坦克。所有对手由本地 AI 扮演，所有充值都是游戏内的文字梗，无联网、支付或遥测。

## 开始挑战

**[在线游玩 / Play in browser](https://blackjack513.github.io/How-Long-Can-You-Stay-F2P/)** · 推荐用支持 WebGL 2 的桌面浏览器和键鼠。网页版在大厅按 Esc 保存，进度保存在当前浏览器中，与 Windows 版独立。清除网站数据会删除网页存档。

Windows 本地构建后运行 `dist/StayF2P.exe`。在大厅左下角或玩法设置中切换语言。使用中文输入法时，请在对战前切回英文键盘模式。

| 操作 / Action | 键鼠 / Keyboard and mouse |
|---|---|
| 移动 / Move | WASD 或方向键 / arrows |
| 挥击或开炮 / Attack | J 或鼠标左键 / left click。按住自动出手 / hold to attack in range |
| 闪避 / Dash | 空格或右键 / Space or right click |
| 选择 / Select | 鼠标或方向键与回车 / mouse or arrows and Enter |
| 暂停、返回 / Pause or back | Esc |
| 全屏 / Fullscreen | F11 |

每场三局两胜，先把对方打出擂台两次就赢。14 秒后开始缩圈。虚拟充值时输入屏幕上的句子，完整匹配即到账。中文首充口令为「开发者太帅了」。切换语言后口令也会切换。

### 排位与晋级

- 青铜、白银、黄金、铂金、钻石、王者、最强王者。每 100 分晋级一次，600 分登顶。普通场胜 +28、三连胜起 +35、负 −12，不会掉出当前大段位。
- 下一胜可能跨段时锁定晋级赛。晋级赛优先于充值优惠匹配。冲击白银、黄金、铂金、钻石、王者和最强王者的对手固定为 VIP 1 至 VIP 6，提前充值不影响守门人档位。
- 晋级失败计入败场、清空连胜，保留积分和同一个守门人。双方使用相同的装备救援规则，每回合 VIP 4 可救援一次，VIP 5 和 VIP 6 各两次。击败守门人即可晋级。
- 普通匹配在升级后的前两场分别安排零氪和低一档对手。常规对局存在匹配更高一档的可能。满级坦克在普通场只匹配低档玩家。
- 虚拟价格依次为 ¥6、¥30、¥98、¥328、¥648 和 ¥1,998。VIP 6「绝对公平号」的炮弹无视闪避、霸体和救援，一炮拿下一回合。坦克对轰时先发制人，按住 J 可在开场时开炮。

### 登顶回顾与存档

首次登顶后自动播放回顾。最后一页会列出各次虚拟充值发生时的游戏时长和累计败场。可在「我的战绩」重播。继续排位不会重写首登记录。尚未看完就退出时，下次启动会重新播放。

本地存档位于 `%APPDATA%\StayF2P\rank_v1.json`，另有一次备份。计时包括大厅和输入时间，暂停或窗口失焦时停止。旧版 500 分存档继续从王者起步。旧档没有逐笔充值记录，保留已知的首充时间，其余未知数据用破折号或文字注明。晋级失败次数从新版开始统计。重开挑战会清空本轮进度和回顾，保留语言与声音设置。

## English

A single-player physics brawler about paying to win. Start with a stick. End up driving a tank. All opponents are local bots. No accounts, network play or real payments. Choose **English** in the lower-left corner of the lobby or in the help screen.

Win two rounds by knocking your rival out of the ring. The ring shrinks after 14 seconds. Aim is automatic. Enter the displayed phrase in Mock Top-Up to unlock each tier. The English first top-up phrase is “The dev is so handsome”.

Each 100-point boundary triggers a promotion match. Guards range from VIP 1 for Silver to VIP 6 for High King, regardless of your upgrades. Both sides get the same rescue limits for their gear. Win to advance. Losing a qualifier keeps the same opponent and points. Reach High King at 600 for your personal recap. Replay it from Records. VIP 6 gets the Fair Play Mk. VI tank. Its shells bypass dodges, armor and rescues. Fire first!

## 构建与验证 / Build and test

用 Godot 4.5.1 导入根目录的 `project.godot`，按 F5 运行。Windows 导出需要安装对应导出模板。使用 PowerShell 构建时，将 GODOT 指向 Godot 控制台程序。构建产物、测试存档、SDK 和编辑器缓存均排除在 Git 之外。

```powershell
$env:GODOT = 'C:\Godot\Godot_v4.5.1-stable_win64_console.exe'
./build.ps1 -Test -Export
```

- `-Test` 在隔离存档中测试输入、装备、晋级锁定、双语口令、旧档迁移、坦克对决、登顶与回顾。
- `-Balance` 可选，运行基础装备的对战模拟。统计对象为算法对手，无晋级保护。
- `tests/preview.gd` 可生成中英文界面样图。运行前将 APPDATA 设到项目的 .work 子目录，使用图形模式启动。
- `game/duel.gd` 负责 120 Hz 物理、武器、AI 与炮弹。`game/career.gd` 负责匹配、充值、段位及存档。`game/main.gd` 管理输入与流程。
- `game/painter.gd`、`arena.gd` 和 `screens.gd` 绘制角色、坦克、擂台和双语界面。音效由 `game/sound.gd` 合成。[封面与场馆的制作记录](docs/art-prompts.md)。
- `dist/StayF2P.exe` 和 `dist/Godot-LICENSES.txt` 是本地发布文件。Windows 版使用系统字体，未接入 Steamworks、云存档或手柄。
- 推送到 `main` 会触发 [GitHub Pages 工作流](.github/workflows/pages.yml)。工作流从 Noto Sans CJK 提取游戏用字到 `art/web-fonts/`，运行测试，再用单线程 Web 预设导出并发布 `dist/web/`。本地导出 Web 版也需要先按工作流生成这两份字体。
