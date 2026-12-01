# 更新日志

本文档记录 AutoMoGuDing SaaS 的重要变更。版本号建议遵循 `v主版本.次版本.修订号` 格式。

## Unreleased

### 新增

- 新增管理端 `/users/{id}/preauthorizations` 和用户端 `/u/preauthorizations` 预授权页面，支持未来上 / 下班双项、过去单日补卡项和历史折叠。
- 新增双端预授权列表、开始授权和确认完成 API；支持支付宝深链与 `https://ds.alipay.com/?scheme=...` 浏览器打开方式。
- 新增 `ClockInPreauthorization` 数据模型、`User.created_at` 及 Alembic 迁移，并纳入备份恢复。
- 新增真实 `304` 后原子领取预授权凭据并重试 1 次的打卡编排；普通成功打卡不读取、不消费凭据。
- 新增 `GET /api/map/embed`：按经纬度返回可嵌入的地图预览地址，`MAP_DISPLAY_PROVIDER` 支持 `amap`（默认）与 `baidu`，两家官方 URI 页面均免 key。

### 变更

- 同步根 README、前后端说明、功能速查、运行手册、贡献指南和 Roadmap，统一当前接口、部署、CI 和排障口径。
- 预授权日期根据用户创建日、实习计划结束日、打卡星期和上下班时间动态生成；过去日期每天只允许 1 次补卡凭据消费。
- 清理静态检查确认的无用 Python 导入和局部变量，不改变运行行为。
- 运行手册补充容器启动失败排障：`exit 3` / `OOMKilled` / 探针 Host 被拒的区分方式、启动期常见报错对照表、生产管理员密码规则（≥12 位且不含 `change` / `password`）、首次部署检查清单，以及 `TRUSTED_HOSTS` 与 `FRONTEND_ORIGINS` 在 403 `CSRF origin rejected` 中的区别。
- 质量门脚本扫描 Python 文件时排除 `.venv`、`venv`、`web/dist` 等本地生成目录，避免 uv 虚拟环境里的第三方代码导致门禁失败。
- Trivy 文件系统扫描跳过 `.venv`、`web/node_modules`、`web/dist`、`server/models_onnx`，依赖漏洞交由 `pip-audit` / `npm audit` 覆盖。
- CI 构建加 `concurrency`，同 ref 连续推送时取消上一轮；纯文档 / `deploy/` 改动不再触发镜像构建。
- 镜像不再安装 `libgl1` / `libglib2.0-0`（`opencv-python-headless` 不需要），apt 层从 72MB 降到几乎为 0，镜像体积 427MB → 354MB。
- 镜像不再对 `/app` 整棵树执行 `chown`，改用 `COPY --chown` 只给运行期需要写的 `server/images`、`server/models_onnx` 授权，镜像体积从 580MB 降到 427MB。
- 镜像构建把 `ARG BUILD_DATE/BUILD_VERSION/VCS_REF` 与 `LABEL` 移到依赖层之后，避免每次构建因元数据变化重建 `apt`、`uv sync` 等层（本地实测第二次构建全部命中缓存，4.7s 完成）。
- 管理端地图预览高度可拖动调整（拖动右下角，180px 到视口 80% 之间），并按浏览器本地记住上次高度，默认桌面 300px、窄屏 240px。
- 默认 CSP 的 `frame-src` 改为允许高德与百度地图域名（含重定向后的落地域名），原先只放行 `mapchaxun`，导致地图预览被浏览器拦截并提示「已阻止此内容」。
- 管理端打卡点位预览不再内嵌第三方 `https://www.mapchaxun.cn/jingweidu`：改为后端按经纬度下发地图嵌入地址，移除构建期变量 `VITE_MAP_DISPLAY_URL`；预览是只读 iframe，加载失败只显示占位提示，不影响地址与坐标保存。
- 后端静态检查统一使用 ruff：新增 `[tool.ruff]` 配置，按 isort 规则修正导入顺序并统一 `ruff format` 代码格式，CI 以 `uv run ruff check .` 和 `uv run ruff format --check .` 替代 `compileall`。
- Python 依赖与虚拟环境统一由 uv 管理：新增 `pyproject.toml`、`uv.lock` 和 `.python-version`，移除 `server/requirements.txt`；镜像构建、CI、OpenAPI 契约脚本和文档改为 `uv sync` / `uv run`。
- 后端依赖整体升级到当前稳定版：FastAPI 0.165、Starlette 1.10、SQLModel 0.0.50、SQLAlchemy 2.1、uvicorn 0.55、APScheduler 3.11、Alembic 1.20、httpx 0.29、numpy 2.5、onnxruntime 1.32、OpenCV 5.1、cryptography 50.0.2；最低 Python 版本提升到 3.12，镜像基础镜像换成 `python:3.12-slim`。
- 适配 SQLModel 0.0.50 的时区强校验：新增 `server.time_utils.as_utc()`，在任务锁、队列租约、批处理和指标等入口把无时区时间按 UTC 解释后落库，避免升级后写入报 `Datetime values must have timezone information`。
- 前端依赖升级到 Vue 3.5.46、Vue Router 5、Pinia 4、Element Plus 2.14、Vite 8、axios 1.21；`vite.config.js` 的 `manualChunks` 改为函数形式以适配 Vite 8 的 rolldown 打包器。
- CI 与镜像工具链升级：Node 24、MySQL 8.4 服务容器、uv 0.13.10，`actions/checkout` v7、`setup-python` v7、`setup-node` v7、`setup-uv` v10、`docker/*-action` v4/v6/v7、`trivy-action` 0.36、`cosign-installer` v4，全部继续按 40 位 SHA 固定。
- 预构建镜像默认地址迁移到本项目命名空间 `ghcr.io/yoobohl/27xk-gongxueyun`，同步更新 README 和运行手册中的拉取、验签示例。

### 安全

- 刷新前端 `package-lock.json`，修复 `vite`、`postcss`、`nanoid`、`source-map-js`、`follow-redirects` 共 8 条高危公告，`npm audit --audit-level=high` 恢复干净。
- 升级存在安全公告的依赖：`cryptography` 48.0.1 → 50.0.0、`pillow` 12.3.0 → 13.0.0、`filelock` 4.1.0 → 4.3.2，`uv run pip-audit` 恢复无已知漏洞。
- 因 `pillow` 13 要求 Python ≥ 3.11，最低 Python 版本、镜像基础镜像 `python:3.11-slim`、`.python-version` 和 CI 解释器统一提升到 3.11。
- `outRegisterNo` 按业务要求明文保存，但不会进入列表响应、日志、审计详情、通知或执行历史；`registerUrl` 和签名票据不持久化。
- 预授权签名票据限制用途、租户、用户、日期和类型，有效期为 30 分钟；旧票据不能重新激活已消费凭据。

### 修复

- 修复 `ALLOW_RUNTIME_SCHEMA_MIGRATIONS` 开启后只建表、不执行 Alembic 的问题；启动现在会升级并校验到 `head`，避免预授权接口因缺少 `User.created_at` 或预授权表返回 500。
- 修复镜像内缺少 `alembic.ini` 导致运行时迁移失败的问题：`Dockerfile` 现在把根目录的 `alembic.ini` 复制到 `/app`；两套 Compose 的 `app` 服务显式开启自动迁移，`worker` 等待 `app` 健康后启动。
- 修复旧版 FastAPI 环境重新生成 OpenAPI 快照时删除 CI 必需字段的问题；契约脚本现在拒绝非锁定版本覆盖快照。
- 修复 Alembic 迁移完成后应用日志被整体关闭的问题：`server/migrations/env.py` 调用 `fileConfig` 时传 `disable_existing_loggers=False`，启动失败现在能正常输出 traceback 和 `Application startup failed`，不再静默以 `exit 3` 退出。
- 修复并发首次确认同一日期时唯一约束异常导致 500；相同票据幂等返回，不同票据返回稳定业务冲突。
- 修复并发重新授权同一日期时后提交票据静默覆盖的问题；确认现有记录前使用数据库行锁串行化状态转换。
- 修复预授权重试再次返回 `304` 后仍创建即时验证登记的问题；现在标记「需重新授权」并停止。
- 修复批量队列任务未注入预授权 Hook 的问题；定时、手动和批量执行现在使用一致的凭据领取链路。
- 修复工学云打卡保存返回非 `200` 业务码时仍被判定成功的问题。
- 补齐支付宝登记接口要求的客户端标识请求头，与移动端请求契约保持一致。
- 修复 MySQL 无时区 UTC 时间在预授权列表和完成响应中被浏览器误当作本地时间的问题。
- 统一校验工学云返回的登记编号，只接受 1 至 128 位字母、数字和连字符。
- 预授权开始和完成动作统一为每用户、每 IP 每分钟 30 次，避免连续预存未来日期时过早触发 429。
- 修复实习计划同步失败仍提示成功的问题，并补齐未来状态 / 类型和历史状态筛选。

### 移除

- 删除内容已迁移的支付宝验证设计稿和完成计划。
- 删除一次性敏感调试脚本及本地测试缓存、构建产物和开发日志。

## 2026-07-15

### 新增

- 正确处理工学云打卡 `msg == "304"` 业务响应，创建支付宝安全验证登记，不再误报打卡成功。
- 新增用户端 `POST /app/clock-in/alipay/continue` 和管理端 `POST /users/{user_id}/clock-in/alipay/continue`，由用户完成验证后显式继续打卡。
- 新增两端共享支付宝验证对话框；登记编号和深链只保存在页面内存。

### 安全

- 支付宝登记编号和深链不写入审计日志、持久化执行结果或消息通知。
- 验证深链只接受 `alipays://` 协议，继续接口校验权限、租户、限流、登记编号和打卡类型。

### 修复

- 恢复 FastAPI `0.136.3` 生成的 OpenAPI `ValidationError` 字段，修复 Docker Publish 的后端契约测试。
- GitHub Actions 已完成后端、前端、Trivy、Docker 镜像构建与推送、cosign 签名和验签。

## 2026-07-14

### 变更

- 对齐工学云 5.32.6 的打卡请求协议和业务响应处理。
- 升级 Starlette、python-multipart、Pillow 和 cryptography，修复 Python 依赖审计告警。
- 修复前端传递依赖漏洞，使 `npm audit --audit-level=high` 不再阻断镜像发布。

## 2026-06-18

### 变更

- 重写 README、前后端说明、当前功能速查和运行手册，统一简体中文文档结构。
- AI 设置迁移到全局系统设置，读取接口只返回 `hasApiKey`，不回显 API Key。
- 用户端设置页增加个人推送配置，管理员仍可代为维护。
- 根地址 `/` 改为按会话分流：管理员进入管理端，用户进入 `/u`，未登录进入 `/u/login`。

## 2026-05-30

### 新增

- 文档：重写贡献指南、运行手册和路线图，统一成可读的简体中文版本。

### 变更

- 后端依赖升级到当前审计通过版本，修复 `pip-audit` 报出的 `python-dotenv`、`requests`、`pillow` 和 `starlette` 告警。
- CI：显式钉死 `httpx==0.28.1`，避免 `fastapi.testclient` 在干净 GitHub Actions 环境里缺测试依赖。
- CI：把 `actions/checkout`、`actions/setup-python` 和 `actions/setup-node` 升到 Node 24 兼容的固定 commit，消掉 runner 侧的 Node 20 退役告警。
- 删除管理端 MFA 产品面和 `/api/auth/mfa/*` 接口；新增迁移会清理历史 MFA 数据库列，临时残留列也不再参与登录校验。
- README、后端说明、前端说明和功能速查已同步到当前功能范围。

## 2026-05-23

### 新增

- 新增日报 / 周报 / 月报分类型补交能力，每个报告类型都有独立的一键补全部待补周期入口。
- 新增一键补卡限流退避能力，遇到“请求过于频繁”、`429` 或 `rate limit` 时等待后重试当前日期。
- 新增工学云 IP 限制熔断能力，遇到“IP非法请求过多，已限制访问”后会暂停非代理工学云请求；手动补卡代理会切换新 IP 后重试。
- 新增工学云请求代理能力：支持 `MOGUDING_PROXY_API_URL` 动态获取 `ip:端口`，自动读取 `accessName` / `accessPassword` 拼接代理；也支持 `MOGUDING_PROXY_URLS` 静态代理池。
- 新增管理端 Web 全局代理配置入口，可在「系统设置」中维护工学云动态代理接口、缓存秒数、接口超时和静态代理列表。
- 调整工学云代理作用域：代理仅在手动补卡执行阶段启用，正常登录、定时打卡、报告提交和缺卡查询不使用代理。
- 调整报告手动执行限流边界：`立即执行日报 / 周报 / 月报` 不再触发本系统 `/run` 接口的 429 限流，打卡和默认手动运行仍保留限流。
- 调整报告待补周期获取边界：未开启的日报 / 周报 / 月报不会自动查询未提交周期，后端接口也会直接返回空列表。
- 新增补卡和报告补交流程的批量间隔配置：
  - `CLOCKIN_MAKEUP_BATCH_DELAY_SECONDS`
  - `CLOCKIN_MAKEUP_RATE_LIMIT_RETRIES`
  - `CLOCKIN_MAKEUP_RATE_LIMIT_RETRY_SECONDS`
  - `CLOCKIN_MAKEUP_RATE_LIMIT_COOLDOWN_SECONDS`
  - `REPORT_MAKEUP_BATCH_DELAY_SECONDS`

### 变更

- 修正任务执行边界：普通定时打卡不会自动触发补卡，补卡只通过管理端或用户端手动接口执行。
- 一键补卡保留日期间隔，并在限流后对当前日期重试；当前日期恢复后会降低后续日期请求速度，持续限流时会停止剩余日期，避免继续触发远端风控。
- 一键补交报告按 `daily`、`weekly`、`monthly` 分别处理，不会跨类型混在一起补交。
- 优化 `docker-compose.yml` 和 `docker-compose.image.yml`，透传补卡 / 补交报告的批量间隔和限流重试配置。

## 2026-05-22

### 新增

- 新增缺卡记录筛选能力，支持从已打卡记录中识别待补日期。
- 新增按类型补卡能力：补卡前选择 `上班` 或 `下班`，一次只补一种类型。
- 新增「补选中」和「全部待补」两种补卡操作。
- 新增管理端补卡接口：
  - `GET /users/{user_id}/clock-in/missing-days`
  - `POST /users/{user_id}/clock-in/makeup`
  - `POST /users/{user_id}/clock-in/makeup-all`
- 新增用户端补卡接口：
  - `GET /app/clock-in/missing-days`
  - `POST /app/clock-in/makeup`
  - `POST /app/clock-in/makeup-all`
- 新增后端单元测试，覆盖打卡记录归一化、补卡请求构造、按类型补卡和批量补卡请求解析。

### 变更

- 补卡链路对齐当前远端能力。
- 管理端用户编辑页和用户端设置页的补卡日期改为多选，并按当前补卡类型过滤。
- README 更新到当前实现，补充补卡规则。

## 2026-05-15

### 新增

- 管理端能力：后台登录、角色权限、用户管理、用户执行日志、审计日志、通知配置、SMTP 测试、AI 测试、地理编码搜索与逆地理解析。
- 用户端能力：`/u/login`、`/u/register`、`/u`、`/u/settings`。
- 用户自助流程：注册 / 登录、绑定工学云账号、读取自身配置、自动获取打卡地址、保存打卡与报告配置、手动执行任务、查看执行记录、生成日报和提交日报。
- 自动化任务：基于 APScheduler 注册上班打卡、下班打卡、日报、周报和月报任务。
- 批量任务：支持并发执行、失败重试、暂停、恢复、取消和进度查询。

### 变更

- 统一执行结果回写逻辑，将执行状态、日志、最近运行时间、远端登录态和实习计划信息同步回用户数据。
- 前端统一消息提示入口，修正 `createWebHistory()` 模式下的 `401` 未登录跳转。
- 支持本地前后端分离开发和 Docker Compose 一体化部署。
