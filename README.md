# Godot 游戏实验室

用 Godot 和 GDScript 学做 2D 游戏。每个项目都从一个能玩的小目标开始，逐步练习生存挑战、格子塔防、宠物对战和地图探索。

[阅读配套教程](https://hwj123hwj.asia/blog/godot-01-firefly-night/) · [下载教程对应的工程 ZIP](https://github.com/nightgopher/godot-lab/archive/2aeae278bcb1a133da33d476cf131ee418da13c1.zip)

第一款游戏 [《萤火守夜》](games/01-survivor/) 已收录。用 Godot 4.8 打开它，带小兔在林间守住 45 秒。

[![萤火守夜游戏画面](games/01-survivor/docs/gameplay.png)](games/01-survivor/)

## 学习路线

| 项目 | 第一版要能玩到什么 | 重点练习 |
| --- | --- | --- |
| [01 · 萤火守夜](games/01-survivor/) | 走位躲避夜灵，积攒经验，升级时三选一，守到天亮 | 场景实例化、碰撞、信号、界面 |
| 02 · 格子塔防 | 消耗能量布置单位，守住五波进攻 | 网格坐标、鼠标交互、目标选择、波次控制 |
| 03 · 宠物对战 | 选择技能，利用属性克制赢下一场回合制对战 | 回合顺序、技能数据、状态效果 |
| 04 · 小镇探险 | 从小镇进入森林，遇见并收服伙伴，存档后还能找回它 | 场景切换、队伍管理、存档 |

## 目录约定

每款游戏都放在 `games/` 下，拥有独立的 `project.godot`。目录名用两位序号加英文短名，单词间用连字符分隔。

下面是目录示例，按项目进度逐步创建。

```text
godot-lab/
├── README.md
└── games/
    ├── 01-survivor/
    │   ├── project.godot
    │   ├── README.md
    │   ├── scenes/
    │   ├── scripts/
    │   └── docs/
    └── 02-tower-defense/
        ├── project.godot
        └── README.md
```

- **仓库首页**记录学习路线。游戏收录后，在这里添加项目链接。
- **游戏首页**写明 Godot 版本、运行方式、操作按键和胜负条件。基于教程的练习注明原作链接和自己改动的部分。
- **代码和素材**放在各自的游戏目录内，保证每个项目能单独打开。第三方资源随项目保留来源和许可说明。
- **本地文件**如 `.godot/` 缓存、导出包和签名凭据不提交。

## 如何运行已收录的游戏

在 Godot 项目管理器里选择「导入」，打开对应游戏目录中的 `project.godot`。首次导入资源完成后，按 `F5` 运行主场景。
