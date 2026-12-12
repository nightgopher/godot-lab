# 01 · 萤火守夜

一只提灯的兔子，一块林间空地，45 秒后天亮。靠走位让夜灵留在灯光范围内，又别让它们碰到你。

[阅读配套教程](https://hwj123hwj.asia/blog/godot-01-firefly-night/) · [下载教程对应的工程 ZIP](https://github.com/nightgopher/godot-lab/archive/2aeae278bcb1a133da33d476cf131ee418da13c1.zip)

![萤火守夜实机画面，蓄能结束时灯光驱散夜灵](docs/gameplay.png)

## 开始游戏

用 **Godot 4.8** 导入本目录的 [project.godot](project.godot)，按 F5。也可以在本目录执行 `godot --path .`。请使用装有中文字体的桌面系统。

| 按键 | 操作 |
| --- | --- |
| 空格 / Enter | 在标题页开始 |
| WASD / 方向键 | 移动 |
| 1 / 2 / 3 | 升级时扩大半径、缩短间隔或增加生命 |
| Esc | 暂停或继续 |
| R | 结算后回到标题页 |

菜单也支持鼠标点击。小兔脚边的短弧是蓄能进度，外圈亮点是灯光范围。初始每 1.6 秒亮一次，圈内每只夜灵计 1 分、加 1 点经验。第一次升级需要 5 点经验。接触夜灵会损失 1 点生命，随后有 1.2 秒保护时间。生命归零就失败，撑到天亮就获胜。

## 第一次读代码

1. 打开 [主场景](scenes/main.tscn)，在 [player.gd](scripts/player.gd) 找到 `225.0`，改成 `120.0` 比较移动速度。
2. 跟着 [main.gd](scripts/main.gd) 的 `_ready()` 找两个 Timer，再看 `flash()` 如何把驱散变成经验。
3. 在 [hud.gd](scripts/hud.gd) 找到 `select()`，追踪 `upgraded` 信号如何触发强化。
4. 试着让碰到夜灵时只扣生命，保留夜灵。观察保护时间结束后会发生什么。

兔子、夜灵、森林和灯光都由本项目的 GDScript 绘制，无需下载素材或安装插件。截图只用于说明，不参与游戏运行。
