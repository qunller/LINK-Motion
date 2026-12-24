# 2 · Music Game

这里是 LINK Motion 的 music 模块开发目录。可将本目录单独打开为工作会话。先看[本模块日志](WORKLOG.md)最新一条，按需查[主工程交接](../../../PROJECT.md)。

## 代码入口

- [rooms.gd](rooms.gd) 的 arena 生成音响、双层轨道和场地。animate 更新灯带。两条低轨面向下砍，两条肩高轨面向横挥。
- [dance.ogg](dance.ogg) 是 128 BPM 的 30 秒片段。替换前核对 [授权](../../../CREDITS.md)，同步曲长、节拍、谱面和界面。

## 共享接口

音符生成、位置、判定窗和得分在共享 [combat.gd](../../combat.gd) 的 set_mode、tick 和 step。挥击采样也供工厂使用。显示文字见 [main.gd](../../main.gd) 的 draw_blocks。

## 验证

在本目录用 PowerShell 执行 `..\..\..\check.ps1 music`。先解析本模块脚本，再运行共享集成测试。手动试玩用 Godot 打开 [主工程](../../project.godot)，按 2 进入本房间。

空格开局，左右键切换三档。检查左右肩高挥击与向下砍、漏击淡出、连击和暂停恢复。三档模拟测试应全部命中。

## 交付

本模块入口对应 `rooms.link`。修改这里的源码，主工程负责重新打包和生成校验表。向 WORKLOG.md 顶部补充结果，涉及共享文件时在交接中列明改动及其他受影响的房间。
