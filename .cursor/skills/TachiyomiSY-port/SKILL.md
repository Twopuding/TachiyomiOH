---
name: tachiyomisy-port
description: >-
  Ports TachiyomiSY (Android/Kotlin) features and fixes to TachiyomiOH (HarmonyOS/ArkTS)
  with 1:1 behavioral parity against the local upstream clone. Use when implementing,
  fixing, or reviewing TachiyomiOH features; when the user mentions TachiyomiSY, upstream,
  移植, port, or sibling repo D:/Project/TachiyomiSY; or when any change should mirror
  jobobby04/TachiyomiSY.
---

# TachiyomiSY → TachiyomiOH 1:1 移植

## 上游基准（verbatim）

`D:/Project/TachiyomiSY` 是 https://github.com/jobobby04/TachiyomiSY git clone 的项目，**该项目的所有改动都需要按照该项目进行 1:1 进行移植**。

- 本地路径（Windows）：`D:/Project/TachiyomiSY`（与 `TachiyomiOH` 同级）
- 远程：`https://github.com/jobobby04/TachiyomiSY`
- 鸿蒙仓库：`TachiyomiOH`（本仓库）

**1:1** 指：业务逻辑、数据语义、用户可见行为、偏好项含义、图源 ID / 备份字段对照与上游一致；仅因 HarmonyOS 平台不可替代的部分做等价实现，并在代码注释或 README「与上游差异」中说明。

## When to apply

- 新增或修改 TachiyomiOH 功能、修复、图源、设置、数据库、阅读器
- 用户指定对照 SY、移植某模块、同步上游改动
- 审查 OH 改动是否偏离上游行为

与 **HarmonyProject-API**（API 上限）、**HarmonyProject-build**（编译与 README 同步）并行：本 skill 管 **上游对照与 1:1 移植**。

## Mandatory workflow

### 1. 在上游定位真源

在写 OH 代码前，**必须先**在 `D:/Project/TachiyomiSY` 找到对应实现：

```text
Grep / Read 上游 Kotlin、.sq、XML、strings
→ 记录：类名、函数、调用链、偏好 key、SQL 表/列、UI 流程
```

若用户描述的是 SY 某 commit / PR，用 `git log` / `git diff` 在上游仓库查看具体改动范围。

### 2. 映射到鸿蒙落点

用 [mapping.md](mapping.md) 将上游模块映射到 `entry/src/main/ets/` 目录。无现成文件时，按同层职责新建，并遵循已有命名（`*Repository`、`*Service`、`*Page`）。

### 3. 1:1 移植规则

| 维度 | 要求 |
|------|------|
| 逻辑 | 条件分支、排序、过滤、默认值与 SY 一致；勿擅自简化或「优化」 |
| 数据 | 表/字段语义对齐 `data/.../sqldelight/`；偏好 key 与上游 SharedPreferences / DataStore 一致 |
| 图源 | `SourceIdGenerator` / `SourceIds` 与 `HttpSource.generateId` 一致；内置图源逻辑对照 `source-api` 与具体扩展 |
| UI | 屏幕流程、设置项、开关文案与 SY 对应界面一致；壳层用 HDS（`HdsTabs` / `HdsNavigation`） |
| 注释 | 新建或大幅改动处加 `@see TachiyomiSY <相对路径>` 或 `aligned with upstream ...` |

### 4. 平台等价（仅必要时）

README「与上游差异」已列平台边界，移植时只做等价替换：

| SY (Android) | OH (HarmonyOS) |
|--------------|----------------|
| SQLDelight | `MangaDatabase.ets` / RelationalStore |
| WorkManager | `WorkScheduler` / `LibraryUpdateWorkExtension` |
| 扩展 APK | `SourceRegistry` 内置图源 + `ExtensionCatalog.ets` |
| SubsamplingScaleImageView | `ReaderPage` + `List` / `Image` |
| Custom Tabs OAuth | `Web` + Deep Link（`mihon://`） |

**禁止**：因平台不同而跳过 SY 已有能力（除非 README 路线图标为「待评估」并在回复中说明）。

### 5. 验证与文档

1. 对照上游：列出 SY 文件 ↔ OH 文件对照表（复杂改动时在回复中简要给出）
2. 编译：遵循 **HarmonyProject-build**（`assembleHap`）
3. API：遵循 **HarmonyProject-API**（不得超 API 23）
4. README：完成功能后更新路线图 / 功能概览（build skill 的 `OVERRIDE.md` 段落）

## 项目级 override

若存在 `.cursor/skills/TachiyomiSY-port/OVERRIDE.md`，优先遵循其中的路径约定、已确认差异与禁用移植项。

## 移植检查清单

```
- [ ] 已在 D:/Project/TachiyomiSY 阅读对应上游代码（含调用方）
- [ ] OH 改动与 SY 行为 1:1，平台差异已文档化
- [ ] 图源 ID / 备份 / 偏好与上游语义一致
- [ ] 新增页面已注册 main_pages.json + 路由
- [ ] 字符串进 resources（base + zh_CN 如需）
- [ ] HarmonyProject-build 编译通过
- [ ] README 路线图 / 功能概览已同步
```

## 常见入口速查

| 任务 | 上游先看 | 鸿蒙落点 |
|------|----------|----------|
| 书架 / 分类 | `app/.../ui/library/`、`domain/.../library/` | `pages/library/`、`repository/MangaRepository.ets` |
| 阅读器 | `app/.../ui/reader/` | `pages/reader/ReaderPage.ets`、`common/ReaderPreferences.ets` |
| 图源浏览 | `app/.../ui/browse/` | `pages/browse/`、`source/` |
| 追踪 | `app/.../ui/more/settings/track/` | `track/`、`pages/track/` |
| 备份 | `app/.../data/backup/` | `backup/BackupService.ets` |
| 本地图源 | `source-local/` | `source/local/` |
| 数据库表 | `data/.../sqldelight/tachiyomi/data/*.sq` | `database/MangaDatabase.ets` |

完整映射见 [mapping.md](mapping.md)。

## 回复格式（复杂移植）

```markdown
## 上游对照
- SY: `path/to/File.kt` — 职责摘要
- OH: `entry/src/main/ets/...` — 对应实现

## 1:1 要点
- （行为 / 数据 / 偏好与 SY 对齐的条目）

## 平台差异（如有）
- （等价实现说明）
```
