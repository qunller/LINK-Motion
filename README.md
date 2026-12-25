# LINK Motion 0.9 · Windows x64

**[下载 Windows x64 游戏完整包（v0.9.0）](https://github.com/qunller/LINK-Motion/releases/download/v0.9.0/LINK-Motion-0.9-Windows-x64.zip)** · [发布页面](https://github.com/qunller/LINK-Motion/releases/tag/v0.9.0)

将 ZIP **全部解压**到同一个文件夹，再双击 `LINK.exe`。保留旁边的 `engine` 文件夹。GitHub 的 Code → Download ZIP 下载的是源代码。当前发布包早于下文的新版菜单、音游和 Mod 安装改动，使用 v0.9.0 时请保留包内配套模块。

## 安装 Mod（Windows）

**桌面启动请创建快捷方式。** 打开解压后的 `LINK` 文件夹，右键 `LINK.exe` → 显示更多选项 → 发送到 → 桌面快捷方式。单独复制 EXE 会导致它在错误的位置查找动捕、模型和模块。如果四个模块同时显示未安装，请先确认启动的 EXE 旁边有完整的 `engine`，其中应有 `pythonw.exe` 和 `runtime\hero.vrm`，再检查安装包。

完整包默认已安装四个 Mod。按 **4** 进入「模块管理」，显示「进入」就能直接玩。之前点过「卸载」的模块会留在本地，点右侧「安装」即可恢复，无需重新下载。

**缺少安装包时**

1. 在「模块管理」点 **打开安装目录**。也可以从 `LINK.exe` 所在文件夹进入 `engine\modules\library\`。
2. 从下表下载对应的 `.link`，直接保存到这个目录，保留原文件名，无需解压。如果浏览器显示代码，右键下载链接选「链接另存为」，确认文件名没有多出 `.txt` 或 `(1)`。
3. 回到游戏，点该模块右侧的 **安装**，再点左侧 **进入**。无需重启。

| 模块 | 下载本次构建的安装包 |
| --- | --- |
| 两居室 | [home.link](https://github.com/qunller/LINK-Motion/raw/ecbe002739a0ae141023ad0273d8e7b9bf66e427/downloads/home.link) |
| Music Game | [rooms.link](https://github.com/qunller/LINK-Motion/raw/ecbe002739a0ae141023ad0273d8e7b9bf66e427/downloads/rooms.link) |
| 废弃工厂 | [factory.link](https://github.com/qunller/LINK-Motion/raw/ecbe002739a0ae141023ad0273d8e7b9bf66e427/downloads/factory.link) |
| 棋房 | [board.link](https://github.com/qunller/LINK-Motion/raw/ecbe002739a0ae141023ad0273d8e7b9bf66e427/downloads/board.link) |

例如音游应保存为 `LINK\engine\modules\library\rooms.link`。安装后文件自动移到上一级 `modules`。请勿直接修改文件内容。

这些下载对应 2026-12-25 的主程序构建，仅用于恢复四个已注册的房间。旧版 v0.9.0 的用户请使用原完整包中的同版文件。若提示版本不符，请核对主程序与包的来源。单独替换房间文件无法升级主程序、曲库或共享组件。

## 游戏操作

音游内置六首曲目。另有四首[可选练习曲](app/mods/music/README.md)，将 `songs.json` 和四个 Ogg 放在与 `LINK` 文件夹同级的 `runtime/music-private/` 内，重启游戏后共十首。无需重装 rooms.link。音轨来源及授权状态见 [CREDITS.md](CREDITS.md)。

**开发入口**　[主工程总结与进度](PROJECT.md) · [住宅与手机](app/mods/home/README.md) · [Music Game](app/mods/music/README.md) · [废弃工厂](app/mods/factory/README.md) · [棋房](app/mods/board/README.md)

主项目维护共享系统，四个 Mod 分目录开发。完整回归运行 `.\check.ps1`，只读某一模块时从对应目录的 README 和 WORKLOG 开始。

Esc 打开游戏菜单。「选择模块」集中列出四个房间，「模块管理」负责装卸。音游中选「继续游戏」打开本局操作，可开始、继续、重开或退出到选曲。其他房间直接恢复，回厅、刷新和新局仍可用底部按钮或空格。子页按 Esc 返回。

在有限的活动空间里，用普通摄像头、双手和离线中文语音控制虚拟身体。[工作日志](WORKLOG.md) · [素材与许可](CREDITS.md)

解压整个 Windows 包，双击 LINK.exe，保留旁边的 engine 文件夹。开发目录的 LINK.bat 指向同一个程序。小版本原位更新，历史通过 Git 标签保留。0.7.0 记录剑馆、双轨与工厂原型。0.8.0 撤下盔甲，加入两居室、影院和棋类。0.9.0 撤下影院，加入模块管理和三维棋房。

| 按键 | 房间 | 操作 |
| --- | --- | --- |
| 1 | 两居室 | WASD 移动，F 切换俯视和跟随。选门开关或选床躺下，切换第一人称。右手放脸旁 0.8 秒或按 P 打开手机，左手上滑或 ↓ 翻页，鼠标可直接点击手机屏幕。 |
| 2 | Music Game | 单手上下挥或 ↑ ↓ 选曲，左右滑或 ← → 选 Easy、Middle、Hard，空格开局或重开，F 切换第一和第三人称。六首离线音乐，每局约 90–105 秒。可小范围侧移，T 回中，默认第三人称。低轨下砍或斜下砍，两侧横挥。抬手经过低轨、前戳和停留不计分。 |
| 3 | 废弃工厂 | 按住 W 或说“前进”“停下”。F 切换第一和第三人称。说“左转”“右转”或用方向键转 90°。挥棍击碎椅子、凳子、训练木偶、瓶罐和电视。空格刷新。 |
| 4 | 模块管理 | 选左侧进入，右侧卸载或装回。卸载时释放场景并把对应 .link 文件移至 engine/modules/library。保留共享引擎、音乐、手机组件及本地安装包。彻底删除离线包后需重新获取同版本文件才能恢复。 |
| 5 | 棋房 | 国际象棋、中国象棋、九路围棋。F 切换视角。右手移动光标，张开拇指和食指后捏合拿子，移动再松开放下。也能悬停约 0.85 秒拿放、鼠标拖动。围棋可从右侧拿子。对手为基础规则机器人，国际象棋自动升后，围棋停着后自行数子。 |

合手下滑或双手举过肩约 0.85 秒打开菜单，单手指向并停留确认。Esc 暂停。V 开关离线语音，默认关闭，需 Windows 中文语音识别。可说“打开菜单”“继续游戏”“回家”“模块管理”“切换视角”“打开手机”“收起手机”“棋房”“音游”“废弃工厂”“躺下”“起床”。T 校准，B 切换固定站姿，C 切换摄像头，R 重试，M 镜像。挥动时保持手边空旷，无需手持实物。

摄像头和姿态数据通过本机回环传递。抖音需要联网与 Edge WebView2，网页可能要求登录，缓存由 WebView2 保存在本机用户目录。WebView2 在后台渲染并将图像送到游戏中的手机表面，不需要切换窗口。翻页仅发给手机内的抖音网页。若没有反应，请先点击推荐页视频。平台页面和快捷键可能变化。

## 从源码构建

在 Windows x64 安装 Python 3.14、Godot 4.8 与配套 Windows 导出模板、.NET Framework 4.x、Edge WebView2。非默认 Steam 路径可设置 GODOT_EXE 指向 Godot 编辑器。PowerShell 在项目根目录执行

```powershell
py -3.14 -m venv .venv
.venv\Scripts\python.exe -m pip install mediapipe==1.5.0 numpy==2.5.5
.venv\Scripts\python.exe prepare.py
.\build.ps1
```

构建时 pack_runtime.py 将四个房间脚本打成独立模块，并为该版本生成校验表。编辑器直接加载源码，装卸仅在当次运行生效。用 Godot 打开 app/project.godot。导入资源后可执行 Godot 的 `--headless --path app -- --test` 验证模拟动作、棋局、床、曲谱与工厂。样图模式额外需要开发者提供 runtime/pose.jpg。运行目录和用户数据不纳入 Git。
