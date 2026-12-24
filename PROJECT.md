# LINK Motion 工程交接

基线是 Windows x64 版 [v0.9.0](https://github.com/qunller/LINK-Motion/releases/tag/v0.9.0)。目标是让面朝普通电脑摄像头的玩家在小空间里用动作操作多个三维场景。此次整理只调整源码布局和协作方式，现有安装包仍是 0.9。

## 新会话从哪里开始

| 工作范围 | 打开目录 | 先读 | 主要职责 |
|---|---|---|---|
| 主项目 | 仓库根目录 | 本页和 [总日志](WORKLOG.md) 最新条目 | 进度、输入、化身、共用系统、构建、回归和发布 |
| 1 两居室 | app/mods/home | [住宅交接](app/mods/home/README.md) | 行走、门、床、第一人称手机 |
| 2 Music Game | app/mods/music | [音游交接](app/mods/music/README.md) | 场馆、轨道、音乐与节奏 |
| 3 废弃工厂 | app/mods/factory | [工厂交接](app/mods/factory/README.md) | 转向、推进、目标、破碎 |
| 5 棋房 | app/mods/board | [棋房交接](app/mods/board/README.md) | 桌面、棋子、规则、机器人 |

4 是主项目的模块管理页。四个目录共用一个 Git 仓库、一个 [Godot 工程](app/project.godot) 和一套运行库。每个目录可单独打开进行开发。若编辑器限制父目录访问，打开仓库根目录，指定本次只处理某个 Mod。不同会话会看到同一工作区的改动，提交前核对变更范围。

给新会话的开场白可以直接用「读当前目录的 README 和最新日志，只处理本模块，先查看现状，再实现和验证我的需求。涉及主工程时列出接口影响。」不需要重新讲项目历史。

## 主工程地图

- [tracker.py](tracker.py) 在本机运行 MediaPipe 和 OpenCV。预览、可见度和三维关节通过回环 UDP 发给 [main.gd](app/main.gd)。[stage.gd](app/stage.gd) 负责校准、世界坐标、房间挂载和镜头，[avatar.gd](app/avatar.gd) 驱动 VRM。
- [Speech.cs](Speech.cs) 和 [commands.gd](app/commands.gd) 处理离线语音。[overlay.gd](app/overlay.gd) 管理暂停、设置、语音命令分派。[lounge.gd](app/lounge.gd) 处理悬停、棋房捏合、住宅手机和场景按钮。
- [combat.gd](app/combat.gd) 同时负责手臂武器、挥击采样和音游谱面。[impact.gd](app/impact.gd) 负责反馈。改共享判定时一起复测音游和工厂。
- [modules.gd](app/modules.gd) 的 NAMES 和 TITLES 定义编号与显示名。切换路径为 overlay.room → combat.set_mode → stage.switch_room，再由 lounge.enter 重置交互。[pack_runtime.py](pack_runtime.py) 生成模块和校验表。
- [README](README.md) 记录操作与环境准备。[build.ps1](build.ps1) 覆盖本机可玩版本。[publish.ps1](publish.ps1) 含固定版本和标签，发布新版前须同步调整。运行 `LINK.bat` 启动现有成品，查看源码改动要运行编辑器或重新导出。

## 进度与验收

| 阶段 | 已完成 | 仍需验证 |
|---|---|---|
| 0.7 | 动捕、盔甲、双轨、工厂原型 | 盔甲已退役，仅供查历史 |
| 0.8 | 住宅、三棋、语音转向、影院、外置手机 | 影院已退役 |
| 0.9 | 四个模块包、三维棋房、双层四轨、循环工厂、手机贴图 | 真人手势成功率、真实抖音播放、长时间性能和全新电脑安装 |

主项目在根目录执行 `.\check.ps1`。它借助 Godot 编辑器无头运行模拟测试，不会启动真人摄像头。运行前需有 README 中的开发环境及模型。各 Mod 的检查命令会额外解析本目录脚本，再跑同一套集成测试。只改一个模块时无需每次重新构建和上传。

## 文件与交付约定

- `app/mods/<目录>/` 是源码。把脚本的 .uid、资源的 .import 元数据与对应文件放一起。新房间需同步注册编号、打包映射、导出排除项、场景挂载、输入和测试。现有四个入口脚本以外的辅助资源由主程序打包。
- `LINK/engine/modules/` 是成品目录。卸载把 .link 移入 library，装回时校验。校验值来自生成的 app/module_hashes.gd。改源码后重新构建匹配的 EXE 与包，避免直接编辑 .link。
- `runtime/`、`.venv/`、`app/.godot/`、`LINK/` 是本地依赖、缓存和成品。保留一套运行库。个人构想 LINK-01.md 不上传。不要记录或提交个人画面、视频、登录凭据。
- 功能进度写各 Mod 的 WORKLOG，跨模块变更和里程碑写根日志。记录日期、改动、验证、未验证项、费用和下一步。默认不启动子智能体。
