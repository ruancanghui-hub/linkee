# Harness 进化记录

状态：活跃
负责人：evolution-runner
最后更新：TBD

## 1. 目的

本文件记录对 Harness 自身的提议变更和已接受变更。Harness 应该因为用户纠正了它而改进，而非因为 Agent 在用户背后偷偷重写了规则。

## 2. 进化规则

不自动更改任何 Harness 规则。

反馈经过四个状态：

1. `observed`（已观察）：从用户纠正或工作流失败中捕获。
2. `proposed`（已提议）：重复次数足够多或严重程度足够高，建议形成规则。
3. `accepted`（已接受）：用户批准了规则变更。
4. `integrated`（已集成）：规则已写入相关的 Skill、Agent、Hook 或 `CLAUDE.md`。

## 3. 毕业标准

当满足以下任一条件时，反馈模式应被提议毕业：

- 相同的纠正出现 3 次或以上。
- 一次纠正避免了高成本的返工。
- 某个 Skill 反复产出低质量结果。
- 某个重复出现的工作流没有 Skill 覆盖。
- 某个重复出现的产品判断跨项目或功能适用，应纳入 `PRODUCT-MODEL.md`。

## 3.1 快速进化模式

Harness 应该快速进化，但不能鲁莽。

允许自动更新的内容：

- 向 `PRODUCT-MODEL.md` 添加低风险观察作为产品记忆。
- 向 `.claude/feedback/raw-signals.jsonl` 追加原始反馈信号。
- 在 `FEEDBACK-INDEX.md` 中标记候选模式。

需要用户批准的内容：

- 修改 `CLAUDE.md`。
- 修改任何 `SKILL.md`。
- 修改 Hook 行为。
- 将观察提升为强制规则。
- 创建或删除 Skill。

快速进化意味着快速捕获和提议，而不是在用户不注意时悄悄改变操作系统。

## 4. 提议模板

```text
## 提议：TBD

状态：proposed
来源反馈：
- .claude/feedback/TBD.md

问题：
TBD

提议规则：
TBD

目标文件：
TBD

预期收益：
TBD

用户决策：
待定
```

## 5. 活跃提议

暂无活跃提议。

## 6. 已集成规则

| 日期 | 规则 | 目标 | 来源反馈 |
| --- | --- | --- | --- |
| TBD | 初始 Harness 框架 | 全部 | 手动 |
| TBD | 添加产品模型作为产品思维内核 | `PRODUCT-MODEL.md` | 用户目标 |

## 7. 已拒绝提议

| 日期 | 提议 | 原因 |
| --- | --- | --- |
| TBD | TBD | TBD |
