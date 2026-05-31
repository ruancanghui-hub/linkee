---
name: code-review
description: 每次代码变更后进行两阶段审查：先检查功能完整性是否符合 Spec/设计，再检查代码质量。
allowed-tools: Read Grep Glob Bash
---

# 代码审查

## 目的

代码不是编译通过就算完成了。它在符合产品承诺、且没有在今天的乐观中埋下明天的事故时才算完成。

## 触发条件

以下情况使用本 Skill：

- 代码文件被创建或编辑。
- 一个任务完成。
- 一个 bug 修复完成。
- 一个阶段完成。
- `.claude/review/pending-review.json` 显示需要审查。

## Stage 1：功能完整性

读取：

- `Product-Spec.md`
- `Design-Brief.md`
- 设计稿引用
- `DEV-PLAN.md` 中的当前任务
- 变更的代码

检查：

- 必需的行为已实现。
- 没有遗漏必需的行为。
- 没有添加有风险的额外行为。
- UI 符合设计优先级。
- 在需要的地方存在空态/加载中/错误/禁用状态。
- Spec 中的边界情况已处理。

如果存在任何 HIGH 级别问题，停在 Stage 1 并返回 FAIL。

## Stage 2：代码质量

仅在 Stage 1 通过后运行。

检查：

- 命名清晰
- 类型安全
- 本地风格一致
- 结构合理
- 避免了不必要的抽象
- 安全和隐私问题
- 性能风险
- 关键路径的测试覆盖

## 输出格式

```text
审查阶段：1 或 2
结果：PASS / FAIL

发现：
- [HIGH] 文件:行号 问题，影响，建议修复
- [MEDIUM] ...
- [LOW] ...

缺失测试：
- ...

决策：
- PASS / FIX_REQUIRED
```

## 完成规则

当两个阶段都通过时：

1. 更新 `.claude/review/REVIEW-LOG.md`。
2. 清除 `.claude/review/pending-review.json`。
3. 如适用，更新 `DEV-PLAN.md` 任务状态。

如果任一阶段失败，将发现发送给 `bug-fixer` 或 `dev-builder`，然后从 Stage 1 重新审查。
