# 1 · 两居室与手机

这里是 LINK Motion 的 home 模块开发目录。可将本目录单独打开为工作会话。先看[本模块日志](WORKLOG.md)最新一条，按需查[主工程交接](../../../PROJECT.md)。

## 代码入口

- [home.gd](home.gd) 生成房间、门、家具和床。看 toggle、walk、bed、free_move、advance。站立时 WASD 行走，F 切换跟随。躺下后第一视角显示手机，screen_click 把鼠标映射回屏幕。
- [phone.gd](phone.gd) 处理右手举至脸旁、左手上滑和本机帧重组。[Phone.cs](Phone.cs) 是后台 WebView2 宿主，发布时编译到 engine/runtime。

## 共享接口

共享的 [lounge.gd](../../lounge.gd) 处理住宅按钮，主工程 build.ps1 编译 C#。不要保存网页帧、账号或用户摄像头画面。

## 验证

在本目录用 PowerShell 执行 `..\..\..\check.ps1 home`。先解析本模块脚本，再运行共享集成测试。手动试玩用 Godot 打开 [主工程](../../project.godot)，按 1 进入本房间。

主卧和次卧分别躺下起床，检查开门、走过门槛、镜头恢复。按 P 或举右手，左手上滑，确认画面确实更新。离线预览需编译 Phone.exe 和公开样图，参数为 --sample --bed --preview。

## 交付

本模块入口对应 `home.link`。修改这里的源码，主工程负责重新打包和生成校验表。向 WORKLOG.md 顶部补充结果，涉及共享文件时在交接中列明改动及其他受影响的房间。
