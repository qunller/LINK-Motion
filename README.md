# LINK Motion 0.9 · Windows x64

**开发入口**　[主工程总结与进度](PROJECT.md) · [住宅与手机](app/mods/home/README.md) · [Music Game](app/mods/music/README.md) · [废弃工厂](app/mods/factory/README.md) · [棋房](app/mods/board/README.md)

主项目维护共享系统，四个 Mod 分目录开发。完整回归运行 `.\check.ps1`，只读某一模块时从对应目录的 README 和 WORKLOG 开始。

在有限的活动空间里，用普通摄像头、双手和离线中文语音控制虚拟身体。[工作日志](WORKLOG.md) · [素材与许可](CREDITS.md)

解压整个 Windows 包，双击 LINK.exe，保留旁边的 engine 文件夹。开发目录的 LINK.bat 指向同一个程序。小版本原位更新，历史通过 Git 标签保留。0.7.0 记录剑馆、双轨与工厂原型。0.8.0 撤下盔甲，加入两居室、影院和棋类。0.9.0 撤下影院，加入模块管理和三维棋房。

| 按键 | 房间 | 操作 |
| --- | --- | --- |
| 1 | 两居室 | WASD 移动，F 切换俯视和跟随。选门开关或选床躺下，切换第一人称。右手放脸旁 0.8 秒或按 P 打开手机，左手上滑或 ↓ 翻页，鼠标可直接点击手机屏幕。 |
| 2 | Music Game | 左右键选简单、中等、困难，空格开局。面前两条低轨向下砍，肩膀两侧横挥。按命中位置与时机判分，不强制挥击方向。每局 30 秒，128 BPM。 |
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
