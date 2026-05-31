# Hooks

这些脚本为 Harness 实现确定性传感器。

Claude Code 从 `.claude/settings.json` 加载它们。

## Hooks

| 脚本 | 事件 | 目的 |
| --- | --- | --- |
| `pre-commit-check` | `PreToolUse` on `Bash` | 验证失败时阻止 `git commit`。 |
| `auto-push` | `PostToolUse` on `Bash` | 成功 `git commit` 后，在存在远程仓库时自动推送。 |
| `stop-gate` | `Stop` | 当代码变更仍需审查时阻止停止。 |
| `detect-feedback-signal` | `UserPromptSubmit` | 检测纠正性短语并注入反馈捕获上下文。 |
| `mark-review-needed` | `PostToolUse` on file edits | 将变更的代码文件标记为需要审查。 |
| `check-evolution` | `SessionStart` | 提醒 Claude 注意待处理的反馈/进化工作。 |

## 备注

- Hook 有意设计得小巧和确定性。
- 语义判断属于 Skill 和子 Agent。
- 如果 Hook 错误地阻止了进度，在修改前先记录反馈。
