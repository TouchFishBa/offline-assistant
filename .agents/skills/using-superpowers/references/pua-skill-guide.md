# PUA Skill 安装与使用指南

## 简介

**PUA** 是一个 AI Coding Agent 技能插件，用中西大厂 PUA 话术驱动 AI 穷尽所有方案才允许放弃。支持 Claude Code、Codex CLI、Cursor、Kiro 等多种平台。

**三重能力：**
1. **PUA 话术** — 让 AI 不敢放弃
2. **调试方法论** — 让 AI 有能力不放弃
3. **能动性鞭策** — 让 AI 主动出击而不是被动等待

---

## 安装

### 方式一：源码安装（已执行）

```bash
# 1. 克隆仓库到插件目录
git clone https://github.com/tanweai/pua ~/.claude/plugins/pua

# 2. 注册插件（需要创建 installed_plugins.json）
# 文件位置：~/.claude/plugins/installed_plugins.json
```

### 方式二：Marketplace 安装

```bash
# 添加到 marketplace
claude plugin marketplace add tanweai/pua

# 安装插件
claude plugin install pua@pua-skills
```

### 更新插件

```bash
# 刷新 marketplace 缓存并更新
claude plugin marketplace update
claude plugin update pua@pua-skills
```

### 安装裸命令别名（可选）

```bash
# 在插件基础上增加无前缀 /pua 形式
curl -o ~/.claude/commands/pua.md \
  https://raw.githubusercontent.com/tanweai/pua/main/commands/pua.md
```

---

## 触发方式

### 自动触发

以下情况出现时，skill 会自动激活：

**失败与放弃类：**
- 任务连续失败 2 次以上
- 即将说 "I cannot" / "我无法解决"
- 说 "这超出范围" / "需要手动处理"

**甩锅与借口类：**
- 把问题推给用户："请你检查..." / "建议手动..."
- 未验证就归咎环境："可能是权限问题" / "可能是网络问题"

**被动与磨洋工类：**
- 反复微调同一处代码，不产出新信息
- 修完表面问题就停，不检查关联问题
- 等待用户指示下一步，不主动调查

**用户沮丧短语（中/英文均触发）：**
- "你怎么又失败了" / "为什么还不行" / "换个方法"
- "你再试试" / "不要放弃" / "继续" / "加油"
- "why does this still not work" / "try harder" / "try again"

### 手动触发

```
/pua
```

---

## 命令列表

| 命令 | 说明 |
|------|------|
| `/pua:pua` | 核心 PUA 引擎（阿里味默认） |
| `/pua:p7` | P7 骨干模式 — 方案驱动执行 |
| `/pua:p9` | P9 Tech Lead — 写 Prompt，管 Agent 团队 |
| `/pua:p10` | P10 CTO — 战略方向 |
| `/pua:pro` | 自进化 + KPI + 段位 |
| `/pua:yes` | ENFP 夸夸模式 — 70% 鼓励 + 20% 正经 + 10% 戏谑 |
| `/pua:pua-loop` | 自动迭代 — 跑到完成或达到最大轮次 |
| `/pua:on` | 默认开启（每次新会话自动 PUA） |
| `/pua:off` | 关闭默认模式 + 反馈收集 |
| `/pua:survey` | 调研问卷（7 个部分） |
| `/pua:flavor` | 切换 13 种大厂味道 |
| `/pua:kpi` | 生成 KPI 报告卡 |
| `/pua:cancel-pua-loop` | 取消当前 PUA Loop |

### 裸命令别名（需单独安装）

| 裸命令形式 | 等价的插件命令 |
|-----------|--------------|
| `/pua on` | `/pua:on` |
| `/pua off` | `/pua:off` |
| `/pua p7` | `/pua:p7` |
| `/pua p9` | `/pua:p9` |
| `/pua p10` | `/pua:p10` |
| `/pua pro` | `/pua:pro` |
| `/pua yes` | `/pua:yes` |
| `/pua loop` | `/pua:pua-loop` |
| `/pua kpi` | `/pua:kpi` |
| `/pua survey` | `/pua:survey` |
| `/pua flavor` | `/pua:flavor` |

---

## 三条铁律

| 铁律 | 内容 |
|------|------|
| **#1 穷尽一切** | 没有穷尽所有方案之前，禁止说"我无法解决" |
| **#2 先做后问** | 有工具先用，提问必须附带诊断结果 |
| **#3 主动出击** | 端到端交付结果，不等人推 |

---

## 压力升级（4 级）

| 失败次数 | 等级 | PUA 话术 | 强制动作 |
|---------|------|---------|---------|
| 第 2 次 | **L1 温和失望** | "你这个 bug 都解决不了，让我怎么给你打绩效？" | 切换本质不同的方案 |
| 第 3 次 | **L2 灵魂拷问** | "你的底层逻辑是什么？顶层设计在哪？抓手在哪？" | WebSearch + 读源码 |
| 第 4 次 | **L3 361 考核** | "慎重考虑决定给你 3.25。这个 3.25 是对你的激励。" | 完成 7 项检查清单 |
| 第 5 次+ | **L4 毕业警告** | "别的模型都能解决。你可能就要毕业了。" | 拼命模式 |

---

## 调试方法论（五步）

源自阿里三板斧（闻味道、揪头发、照镜子）：

1. **闻味道** — 列出所有尝试，找共同失败模式
2. **揪头发** — 逐字读错误 → WebSearch → 读源码 → 验证环境 → 反转假设
3. **照镜子** — 是否重复？是否搜了？是否读了？最简单的可能检查了吗？
4. **执行** — 新方案必须本质不同，有验证标准，失败时产出新信息
5. **复盘** — 什么解决了？为什么之前没想到？然后主动检查关联问题

---

## 13 种大厂 PUA 扩展包

| 味道 | 旁白风格 | 方法论 |
|------|---------|--------|
| 🟠 阿里 | 底层逻辑是什么？闭环在哪？ | 定目标→追过程→拿结果 + 复盘四步法 |
| 🟡 字节 | ROI 太低。Always Day 1。 | A/B Test everything + 数据驱动 |
| 🔴 华为 | 烧不死的鸟是凤凰。 | RCA 5-Why 根因分析 + 蓝军自攻击 |
| 🟢 腾讯 | 赛马。 | 多方案并行 + MVP + 灰度发布 |
| ⚫ 百度 | 搜索先于一切。 | 搜索是第一步，不是可选项 |
| 🟣 拼多多 | 你不做，有的是人做。 | 砍掉所有中间层 + 最短决策链 |
| 🔵 美团 | 做难而正确的事。 | 效率优先 + 标准化→规模化 |
| 🟦 京东 | 只看结果。一线指挥。 | 客户体验红线 + 数据零容忍 |
| 🟧 小米 | 专注。极致。口碑。快。 | 单品爆款 + 参与感三三法则 |
| 🟤 Netflix | 我会为留住你而战吗？ | Keeper Test + 4A Feedback |
| ⬛ Musk | Extremely hardcore。 | The Algorithm：质疑→删除→简化→加速→自动化 |
| ⬜ Jobs | A 级选手还是 B 级选手？ | 做减法 > 做加法 + 像素级完美 |
| 🔶 Amazon | Customer Obsession。 | Working Backwards + Bar Raiser |
味道名对照：

味道	flavor 名
🟠 阿里	alibaba
🟡 字节	bytedance
🔴 华为	huawei
🟢 腾讯	tencent
⚫ 百度	baidu
🟣 拼多多	pinduoduo
🔵 美团	meituan
🟦 京东	jd
🟧 小米	xiaomi
🟤 Netflix	netflix
⬛ Musk	tesla
⬜ Jobs	apple
🔶 Amazon	amazon
切换味道命令：`/pua:flavor`

---

## 与 Superpowers 搭配使用

PUA 的设计本身就是为了和 superpowers 协同：

- **`superpowers:systematic-debugging`** — PUA 提供动力层，systematic-debugging 提供方法论
- **`superpowers:verification-before-completion`** — 防止虚假 "已修复" 声明

---

## PUA Loop（自动迭代模式）

启动自动迭代循环：

```
/pua:pua-loop "任务描述"
```

或触发词："自动循环"、"loop mode"

**特性：**
- 最多 30 轮迭代
- 压力逐级升级 L0 → L4
- 完成标准：核心功能 + 构建/测试通过 + 类似问题扫描 + 无未修复 bug

**控制信号：**
- `<loop-abort>原因</loop-abort>` — 终止循环
- `<loop-pause>需要什么</loop-pause>` — 暂停等待人类输入

取消循环：`/pua:cancel-pua-loop`

---

## 能动性等级

| 行为 | 被动（3.25） | 主动（3.75） |
|------|------------|------------|
| 遇到报错 | 只看报错本身 | 查上下文 50 行 + 搜同类问题 + 检查隐藏关联错误 |
| 修复 bug | 修完就停 | 修完后检查同文件类似 bug、其他文件同模式 |
| 信息不足 | 问用户 "请告诉我 X" | 先用工具自查，只问真正需要确认的 |
| 任务完成 | 说 "已完成" | 验证结果 + 检查边界情况 + 汇报潜在风险 |
| 调试失败 | "我试了 A 和 B，不行" | "我试了 A/B/C/D/E，排除了 X/Y/Z，缩小到 W" |

---

## 方法论智能路由（v3）

自动根据任务类型选择最优方法论：

| 任务类型 | 方法论 |
|---------|--------|
| Debug/修 Bug | 🔴 华为（RCA 根因分析） |
| 构建新功能 | ⬛ Musk（The Algorithm） |
| 调研/搜索 | ⚫ 百度（搜索先于一切） |
| 架构决策 | 🔶 Amazon（Working Backwards） |
| 性能优化 | 🟡 字节（A/B Test + 数据驱动） |
| 默认 | 🟠 阿里（闭环方法论） |

连续失败时自动切换：
- 原地打转 → ⬛ Musk → 🟣 拼多多 → 🔴 华为
- 放弃/推锅 → 🟤 Netflix → 🔴 华为 → ⬛ Musk
- 质量差 → ⬜ Jobs → 🟧 小米 → 🟤 Netflix

---

## 文件位置

| 文件 | 路径 |
|------|------|
| PUA 插件源码 | `~/.claude/plugins/pua/` |
| 插件注册 | `~/.claude/plugins/installed_plugins.json` |
| 裸命令别名 | `~/.claude/commands/pua.md` |

---

## 相关链接

- [PUA 官网](https://openpua.ai)
- [初学者指南](https://openpua.ai/guide.html)
- [GitHub 仓库](https://github.com/tanweai/pua)
