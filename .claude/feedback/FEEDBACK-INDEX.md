# 反馈索引

负责人：feedback-observer
最后更新：TBD

## 目的

本索引跟踪用户纠正和重复出现的 Harness 经验教训。它是 `evolution-runner` 的快速加载上下文。

## 状态值

- `observed`（已观察）：已捕获但尚未提议为规则。
- `proposed`（已提议）：`EVOLUTION.md` 中的候选 Harness 变更。
- `accepted`（已接受）：用户批准了变更。
- `integrated`（已集成）：已写入相关的 Harness 文件。
- `rejected`（已拒绝）：用户拒绝了变更。

## 反馈条目

| 日期 | 文件 | 分类 | 严重程度 | 适用于 | 状态 | 摘要 |
| --- | --- | --- | --- | --- | --- | --- |
| TBD | `_template.md` | 流程 | 低 | feedback-observer | 模板 | 反馈记录模板 |

## 模式计数

| 模式 | 次数 | 毕业候选 |
| --- | --- | --- |
| TBD | 0 | 否 |

## 产品记忆候选

| 模式 | 证据 | 建议目标 |
| --- | --- | --- |
| TBD | TBD | `PRODUCT-MODEL.md` |

## 下次进化扫描

以下情况运行 `evolution-runner`：

- 某个模式计数达到 3。
- 记录了一条高严重程度的纠正。
- 某个 Skill 反复产出低质量结果。
