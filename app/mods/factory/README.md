# 3 · 废弃工厂

这里是 LINK Motion 的 factory 模块开发目录。可将本目录单独打开为工作会话。先看[本模块日志](WORKLOG.md)最新一条，按需查[主工程交接](../../../PROJECT.md)。

## 代码入口

[factory.gd](factory.gd) 负责四个朝向的循环通道。create_prop 生成目标，strike 做线段命中和拆件，advance 推进场景、更新碎片和补货。W 或语音前进，左右转 90°，F 切第一人称。

## 共享接口

共享 [combat.gd](../../combat.gd) 的 follow 和 step 将手腕运动转为棍子扫掠，音游也调用。语音和按钮在 [overlay.gd](../../overlay.gd)、[lounge.gd](../../lounge.gd)。

## 验证

在本目录用 PowerShell 执行 `..\..\..\check.ps1 factory`。先解析本模块脚本，再运行共享集成测试。手动试玩用 Godot 打开 [主工程](../../project.godot)，按 3 进入本房间。

四次右转回到原朝向，转动时不误伤。静止与前进分别打木偶、椅子和电视，确认碎片跟随方向、目标循环、刷新能清场。

## 交付

本模块入口对应 `factory.link`。修改这里的源码，主工程负责重新打包和生成校验表。向 WORKLOG.md 顶部补充结果，涉及共享文件时在交接中列明改动及其他受影响的房间。
