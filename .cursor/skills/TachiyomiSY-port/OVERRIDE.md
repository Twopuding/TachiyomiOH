# TachiyomiOH — TachiyomiSY-port 覆盖说明

## 上游本地路径

| 环境 | 路径 |
|------|------|
| Windows（默认） | `D:/Project/TachiyomiSY` |
| 相对路径 | 与 `TachiyomiOH` 仓库根同级 `../TachiyomiSY` |

Agent 应优先使用绝对路径 `D:/Project/TachiyomiSY` 读取上游；若不存在，提示用户 clone：

```powershell
git clone https://github.com/jobobby04/TachiyomiSY.git D:/Project/TachiyomiSY
```

## 1:1 定义（本项目）

- **必须对齐**：功能开关、筛选规则、排序、默认值、数据库字段含义、OAuth 流程、图源 API 解析、章节列表逻辑
- **允许差异**：UI 控件类型（Compose → ArkUI）、备份序列化格式（JSON vs protobuf）、Android 专有 API 的 HarmonyOS Kit 等价物
- **需标注**：任何故意不等价的行为写在代码注释 + 会话回复「平台差异」小节

## README 同步（移植完成后）

更新 README 中：

- `## 功能概览` → `### 已实现` / `### 规划中`
- `## 开发路线图` 对应 Phase 表状态列
- `## 与上游差异` 仅在有**新**平台边界时追加行

## 当前内置图源（移植新站时对照 SY 扩展）

| 图源 | OH 实现 | SY 参考 |
|------|---------|---------|
| 拷贝漫画 | `source/copymanga/` | Copy 扩展 / 相关 HttpSource |
| MangaDex | `source/mangadex/` | MangaDex 扩展 |
| vomic / 包子 | `StubMangaSource.ets` | 对应扩展（待移植） |
| 本地 | `source/local/` | `source-local` 模块 |

## 暂不 1:1 移植（除非用户明确要求）

- E-Hentai / ExHentai 等需单独合规评估的特性（见 README Phase 7 低优先级）
- Tachiyomi 扩展 APK 动态加载机制本身（改为内置图源实现）
