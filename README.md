# Sanxiao

Godot 4.6 2D match-3 project workspace.

## Verified Playable Scope

当前工作区里，以下与主流程直接相关的行为已经过验证：

- Godot 项目可以正常打开并加载主场景。
- 主场景当前已验证流程为 `idle -> start -> swap resolve -> moves exhausted -> restart`。
- 开始一局后，棋盘会初始化，HUD 会显示分数、步数、目标与状态提示。
- 玩家可在棋盘内依次选择两个相邻格子尝试交换；成功消除后会刷新分数、步数与状态提示。
- 当步数耗尽时，本局进入结束态并显示结果提示。
- 点击重新开始后，会重新进入新一局并清理上一局的选择与状态。
- 主场景当前还验证了非法交换后的保护提示、结果态下的输入屏蔽，以及重开路径清理。
- HUD 在上述流程中仍只通过既有公开契约被驱动。
- core 棋盘测试入口当前可用且通过。

## Run With Godot 4.6.1

Use the installed editor binary directly:

```powershell
& "D:\godot4.6\Godot_v4.6.1-stable_win64\Godot_v4.6.1-stable_win64.exe" --path "D:\ai_code\sanxiao"
```

## Validation Commands

Project startup check:

```powershell
& "D:\godot4.6\Godot_v4.6.1-stable_win64\Godot_v4.6.1-stable_win64_console.exe" --path "D:\ai_code\sanxiao" --headless --quit-after 2
```

Editor-load check:

```powershell
& "D:\godot4.6\Godot_v4.6.1-stable_win64\Godot_v4.6.1-stable_win64_console.exe" --path "D:\ai_code\sanxiao" --headless --editor --quit
```

Core board test script:

```powershell
& "D:\godot4.6\Godot_v4.6.1-stable_win64\Godot_v4.6.1-stable_win64_console.exe" --headless --path "D:\ai_code\sanxiao" --script res://tests/core/test_match3_board_runner.gd
```

## Delivery Checklist

- Open the project and confirm the main scene loads without missing resources.
- Verify the game can enter a round, update HUD values, finish a round, and restart.
- Verify the HUD contract still uses `start_requested`, `restart_requested`, `set_score`, `set_moves`, `set_target`, `set_status`, and `show_result`.
- Run the two Godot validation commands above.
- Run the core board test script and confirm it prints `PASS test_match3_board`.

UI-specific integration and manual acceptance steps are documented in `ui/INTEGRATION_CHECKLIST.md`.

## Manual Playthrough

1. 使用上面的 Godot 4.6.1 编辑器命令打开项目。
2. 进入主场景后，先确认 HUD 处于初始待开始状态。
3. 点击开始游戏，确认新一局启动且棋盘完成初始化。
4. 在棋盘中依次点击两个相邻格子，尝试完成一次交换与结算，并观察分数、步数、目标和状态提示变化。
5. 继续进行，直到步数耗尽，确认本局进入结束态并显示结果提示。
6. 点击重新开始，确认新一局可以正常开始，且上一局的选择与状态已清理。

## Current Non-blocking Limits

- Deadlock recovery exists in the main-scene integration layer, but it should still be treated as a runtime-dependent recovery path unless it is explicitly hit in the current validation log.
- The validated desktop flow proves one runnable round path; it is not a claim of full gameplay balance coverage.
- Headless validation auto-drives one delivery check path; real desktop play still depends on manual tile clicks.
- Animation, effects, and final presentation polish remain follow-up work and do not change the existing HUD contract.
