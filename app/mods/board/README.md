# 5 · 三维棋房

这里是 LINK Motion 的 board 模块开发目录。可将本目录单独打开为工作会话。先看[本模块日志](WORKLOG.md)最新一条，按需查[主工程交接](../../../PROJECT.md)。

## 代码入口

[board.gd](board.gd) 管理国际象棋、中国象棋和九路围棋。furnish、rebuild、make_piece 生成模型。point、grab、drop 处理空间拿放。play、legal、bot、undo 管理规则和机器人。保留立体桌面和对坐角色。

## 共享接口

捏合阈值和悬停在共享 [lounge.gd](../../lounge.gd) 的 hands，鼠标放下在 [main.gd](../../main.gd)。机器人优先吃子，围棋随机选合法点，双方停着后自行数子。

## 验证

在本目录用 PowerShell 执行 `..\..\..\check.ps1 board`。先解析本模块脚本，再运行共享集成测试。手动试玩用 Godot 打开 [主工程](../../project.godot)，按 5 进入本房间。

用 F 切换两种视角，各做一次拿起、合法落子、无效放下和悔棋。三种棋都检查机器人只应手一次。鼠标拖动可隔离摄像头问题。

## 交付

本模块入口对应 `board.link`。修改这里的源码，主工程负责重新打包和生成校验表。向 WORKLOG.md 顶部补充结果，涉及共享文件时在交接中列明改动及其他受影响的房间。
