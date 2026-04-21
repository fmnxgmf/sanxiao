# 界面对接与验收清单

本清单聚焦 HUD 契约、界面联调、人工试玩和交付验收。

## 契约锁定

以下接口不得重命名或移除：

- Signals：`start_requested`、`restart_requested`
- Methods：`set_score(value)`、`set_moves(value)`、`set_target(value)`、`set_status(message)`、`show_result(success, message = "")`

## 基础对接顺序

1. 在主界面层实例化 `res://ui/hud/hud.tscn`
2. 将 `start_requested` 连接到“开始一局”的流程
3. 将 `restart_requested` 连接到“重开一局”的流程
4. 棋盘初始化后调用 `set_score`、`set_moves`、`set_target`
5. 对局过程中通过 `set_status` 更新当前状态说明
6. 成功或失败时调用 `show_result(success, message)`

## 直接可执行的验证命令

项目启动校验：

```powershell
& "D:\godot4.6\Godot_v4.6.1-stable_win64\Godot_v4.6.1-stable_win64_console.exe" --path "D:\ai_code\sanxiao" --headless --quit-after 2
```

编辑器加载校验：

```powershell
& "D:\godot4.6\Godot_v4.6.1-stable_win64\Godot_v4.6.1-stable_win64_console.exe" --path "D:\ai_code\sanxiao" --headless --editor --quit
```

核心棋盘测试脚本：

```powershell
& "D:\godot4.6\Godot_v4.6.1-stable_win64\Godot_v4.6.1-stable_win64_console.exe" --headless --path "D:\ai_code\sanxiao" --script res://tests/core/test_match3_board_runner.gd
```

期望测试输出：

- `PASS test_match3_board`

## 玩家玩法说明

### 如何开始一局

1. 打开项目后进入主场景
2. 确认 HUD 处于“准备中”
3. 点击“开始”进入本局

### 如何交换两个相邻格子

1. 先点击第一个格子
2. 再点击与其上下左右相邻的第二个格子
3. 主流程会判定该次交换是否合法，并在合法时结算结果

### 分数、步数、目标分别表示什么

- `分数`：当前本局累计得分
- `步数`：剩余可用交换次数
- `目标`：本局需要完成的目标说明

### 何时结束与如何重开

- 目标达成后，HUD 进入成功结果态
- 步数耗尽或主流程判定失败后，HUD 进入结束结果态
- 点击“重开”后，应重新进入新的对局流程，旧结果文案需要被清理

## 人工试玩检查

- 启动项目，确认 HUD 无缺失资源报错
- 确认初始状态显示“准备中”、可见“开始”按钮、结果文案隐藏
- 点击“开始”后，确认进入对局中，按钮切换为“重开”
- 尝试完成一次相邻格子交换，确认分数、步数、状态文案会更新
- 触发一局成功或失败，确认 HUD 显示结果态
- 点击“重开”，确认回到新的对局流程，旧的结果文案不会残留
- 确认较长的状态文案或结果文案不会溢出状态卡片

## Owner 验收步骤

1. 先运行根 README 中的 Godot 启动命令
2. 再运行 `--headless --quit-after 2`，确认主流程验证日志正常
3. 再运行 `--headless --editor --quit`，确认项目可被编辑器加载
4. 再运行核心测试脚本，确认输出 `PASS test_match3_board`
5. 最后手动试玩，重点看开始、交换、结算、重开四个阶段

## 已验证运行范围

- Headless 日志已验证：项目加载、待开始、开始一局、棋盘就绪、一次交换结算、结果态、重开
- Editor 校验已验证：项目与场景引用可正常加载
- Core 校验已验证：棋盘测试脚本仍能通过

## 主场景接线检查

- 确认主场景挂载的是 HUD 场景实例，而不是复制出来的散落节点
- 确认主流程通过公开方法更新 HUD，而不是直接改标签文本
- 确认“开始”和“重开”分别由对应信号驱动
- 确认棋盘状态变化后，HUD 的分数、步数、目标、结果会同步刷新

## 常见问题排查

- 按钮无响应：检查 HUD 是否仍绑定正确脚本
- 分数或步数不更新：检查主流程是否在棋盘状态变化后调用 HUD setter
- 结果文案为空：检查是否调用了 `show_result`
- 重开后状态异常：检查主流程是否先重置局内状态，再重新写入 HUD

## 当前非阻塞限制

- 死局/洗牌仍应视为后续持续验证项，除非在当前日志中被明确覆盖
- 当前验收聚焦一条可运行主流程，不代表已覆盖全部玩法分支
- 动画、特效、最终美术表现仍属于后续增强项
- 真实桌面点击覆盖仍需人工试玩继续确认
