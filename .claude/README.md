# .claude Harness 目录

本目录包含"毒舌产品经理 4.0"产品开发 Harness 的项目级 Claude Code 扩展。

## 结构

```text
.claude/
├── agents/          # 隔离的子 Agent 定义
├── skills/          # 引导层：每个产品开发阶段一个 SKILL.md
├── hooks/           # 传感器层：确定性的生命周期检查
├── feedback/        # 转向循环：捕获的用户纠正
├── review/          # 审查状态和审查日志
└── settings.json    # 项目 Hook 配置
```

## 运行规则

- `CLAUDE.md` 是始终加载的调度器。
- `PRODUCT-MODEL.md` 是产品思维内核。
- Skill 提供详细的方法和验收标准。
- Agent 执行隔离的职责。
- Hook 捕获确定性的流程故障。
- 反馈文件喂养进化循环。

不要悄悄重写 Harness 规则。在 `EVOLUTION.md` 中提出变更并等待用户批准。
