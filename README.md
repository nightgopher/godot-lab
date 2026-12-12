# Godot 游戏实验室

用 Godot 4.8 和 GDScript 学做 2D 和 3D 游戏。每款游戏都有独立工程、操作说明和学习路线。

## 下载试玩

两款中文单人游戏，使用键盘和鼠标，无需安装 Godot。想邀请朋友一起试玩，可以直接转发[双游戏试玩下载页](https://github.com/nightgopher/godot-lab/releases/tag/playtest-01)。

| 游戏 | Windows 64 位（x64） | macOS（Apple 芯片和 Intel） | 第一局 |
| --- | --- | --- | --- |
| 云朵面包房 · 塔防 | [下载 Windows 版](https://github.com/nightgopher/godot-lab/releases/download/playtest-01/CloudBakery-Windows-x64.zip) | [下载 Mac 版](https://github.com/nightgopher/godot-lab/releases/download/playtest-01/CloudBakery-macOS-universal.zip) | 按空格出发，在两个加号格放吐司猫，再按空格开波 |
| 深空远征：虫潮 · 3D 撤离 | [下载 Windows 版](https://github.com/nightgopher/godot-lab/releases/download/playtest-01/Deepfront-Windows-x64.zip) | [下载 Mac 版](https://github.com/nightgopher/godot-lab/releases/download/playtest-01/Deepfront-macOS-universal.zip) | 按 Enter 空降，跟随金色标记，靠近目标按住 E |

完整解压 ZIP 后，Windows 打开 `.exe`，保留同目录的 `.pck` 文件。Mac 打开 `.app`。试玩包使用系统中文字体。Windows 版未签名，Mac 版使用临时签名，未经 Apple 公证，首次打开可能出现系统提示。下载页的 `Source code` 是开发用的源代码。

## 游戏与源码

第一款 [《萤火守夜》](games/01-survivor/) 适合初学者。用 Godot 4.8 打开它，带小兔在林间守住 45 秒。

[阅读萤火守夜教程](https://hwj123hwj.asia/blog/godot-01-firefly-night/) · [下载教程对应的工程 ZIP](https://github.com/nightgopher/godot-lab/archive/2aeae278bcb1a133da33d476cf131ee418da13c1.zip)

[![萤火守夜游戏画面](games/01-survivor/docs/gameplay.png)](games/01-survivor/)

第二款 [《云朵面包房》](games/02-tower-defense/) 是格子塔防。带六张卡去三座岛布防，收集蜂蜜、拦住浣熊，守住五波乌云。

[![云朵面包房游戏画面](games/02-tower-defense/docs/islands.png)](games/02-tower-defense/)

第三款 [《深空远征：虫潮》](games/03-deepfront/) 是一款单人 3D 撤离游戏。选好四项轨道支援，空降到虫群占据的星球，完成任务后守住撤离坪，登上运输机。

[![深空远征的赤砂星](games/03-deepfront/docs/expedition.png)](games/03-deepfront/)

## 学习路线

| 项目 | 第一版要能玩到什么 | 重点练习 |
| --- | --- | --- |
| [01 · 萤火守夜](games/01-survivor/) | 走位躲避夜灵，积攒经验，升级时三选一，守到天亮 | 场景实例化、碰撞、信号、界面 |
| [02 · 云朵面包房](games/02-tower-defense/) | 消耗热力布置伙伴，同种叠放升星，守住五波进攻 | 网格坐标、鼠标交互、目标选择、波次控制 |
| [03 · 深空远征：虫潮](games/03-deepfront/) | 接通中继，回收数据，击败虫后，在虫潮中登船 | 越肩镜头、程序化地形、群体寻路、任务状态 |
| 04 · 宠物对战 | 选择技能，利用属性克制赢下一场回合制对战 | 回合顺序、技能数据、状态效果 |
| 05 · 小镇探险 | 从小镇进入森林，遇见并收服伙伴，存档后还能找回它 | 场景切换、队伍管理、存档 |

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
    ├── 02-tower-defense/
    │   ├── project.godot
    │   ├── README.md
    │   ├── scenes/
    │   ├── scripts/
    │   ├── assets/
    │   ├── docs/
    │   └── tests/
    └── 03-deepfront/
        ├── project.godot
        ├── README.md
        ├── scenes/
        ├── scripts/
        ├── shaders/
        ├── assets/
        ├── docs/
        └── tests/
```

- **仓库首页**记录学习路线。游戏收录后，在这里添加项目链接。
- **游戏首页**写明 Godot 版本、运行方式、操作按键和胜负条件。基于教程的练习注明原作链接和自己改动的部分。
- **代码和素材**放在各自的游戏目录内，保证每个项目能单独打开。第三方资源随项目保留来源和许可说明。
- **本地文件**如 `.godot/` 缓存、导出包和签名凭据不提交。

## 从源码运行与导出

在 Godot 项目管理器里选择「导入」，打开对应游戏目录中的 `project.godot`。首次导入资源完成后，按 `F5` 运行主场景。

第二、三款游戏带有 `Windows Desktop` 和 `macOS` 两个导出预设。用 Godot 的「管理导出模板」安装[对应版本的标准模板](https://godotengine.org/download/archive/4.8-stable/)，再从「项目 → 导出」选择平台。导出到工程外或游戏的 `build/` 目录。分享时将程序、资源和 [Godot 许可说明](https://godotengine.org/license/) 一起打包。

仓库的[手动打包任务](.github/workflows/playtest.yml)会在两个系统上运行游戏测试，导出并解压试玩包，启动主场景，最后把四个 ZIP 和校验文件附到指定的发布草稿。草稿的目标提交需要与本次运行的 `main` 提交一致，标签以 `playtest-` 开头。发布前仍可检查附件。
