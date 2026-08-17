# Engineering 授权决策文档（草稿）

**状态**：待用户审批  
**日期**：2026-05-18

## 授权前提条件检查

| 条件 | 状态 | 说明 |
|------|------|------|
| Pilot 信号明确 | ✅ | RNFC 5/5 > Walker 5/5 |
| GPT 独立审计 | ✅ | CREDIBLE（Phase 6.5） |
| GPT 外部代码审查 | ⏳ | 进行中 |
| 自查 CRITICAL 清零 | ✅ | Phase 7c：S01/manifest_writer 命名对齐 |
| 测试 ≥ 65 pass | ✅ | 70 函数（预期 68 pass + 2 skip） |
| 治理框架完整 | ✅ | contract/decision 文档齐全 |

## 授权内容

### 允许

- 获取 7 天连续 BDS 广播星历数据（DOY 125-131, 2025）
- 执行 Ns = 24/48/72/96/120 全规模扫描
- 生成 `result_level = engineering` 的输出
- 计算多日统计指标（均值/标准差/置信区间）

### 仍然禁止

- 修改评估器数学（evaluator 版本锁定）
- 生成 official 或 publication_grade 结果
- 修改 pilot 归档数据
- 使用旧代码/旧数据路径

### 新增 data_asset_id

`gnss_brdm_2025_125to131_07d_multiday`

## 决策

- [ ] 用户批准：授权 Engineering（签字行）
- [ ] GPT 外部审查：CREDIBLE 或更高（等待结果填入）
