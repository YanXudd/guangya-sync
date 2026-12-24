# 配置说明

本文件列出**全部配置项**：Docker/.env 环境变量（启动期生效）与 Web 界面里的运行期设置。
配置模板见 [`.env.example`](../.env.example)；Docker 部署步骤见 [DOCKER.md](DOCKER.md)。

> 原则：`.env` 里**不写**的项用默认值；写了就覆盖默认值。
> 改动 `.env` 后需要 `docker compose up -d` 重新创建容器才生效（**不是** `restart`）。

---

## 1. 一份最小的 `.env`（只需设置 6 个参数）

```sh
WEB_PORT=8080              # 宿主机 Web 端口（容器内固定 8080）
TZ=Asia/Shanghai           # 时区（日志时间与定时任务）
DATA_PATH=./data           # → /app/data：数据库、日志、缓存
SYNC_PATH=./sync_folder    # → /app/sync_folder：需要上传的文件放这里
STRM_PATH=./strm           # → /app/strm：.strm 写在这里
UMASK=000                  # 新建文件权限掩码（000=777 / 002=775 / 022=755）
```

**其余全部内置默认，不用填**：登录账号 `admin` / 密码 `adminadmin`、在线授权服务器
地址/备用地址/公钥、验证节奏、会话与登录节流、内存参数……下面的表格列出全部
可覆盖项，**正常安装一个都不用改**。

---

## 2. 环境变量一览（`.env`）

### 2.0 需要设置的 6 项

| 变量 | 默认 | 说明 |
|---|---|---|
| `WEB_PORT` | `8080` | **宿主机**监听端口（容器内固定 8080） |
| `TZ` | `Asia/Shanghai` | 时区（日志/定时任务时间按它算） |
| `DATA_PATH` | `./data` | 数据目录（宿主机）→ 容器 `/app/data` |
| `SYNC_PATH` | `./sync_folder` | 同步目录（宿主机）→ 容器 `/app/sync_folder` |
| `STRM_PATH` | `./strm` | STRM 目录（宿主机）→ 容器 `/app/strm` |
| `UMASK` | `000` | 新建目录/文件权限掩码（八进制） |

### 2.1 登录与安全（已内置默认，一般不用改）

| 变量 | 默认 | 说明 |
|---|---|---|
| `ADMIN_USERNAME` | `admin` | Web 登录账号（**内置默认**；仅首次启动写入数据库，之后在界面「设置 → 账号与角色」改） |
| `ADMIN_PASSWORD` | `adminadmin` | Web 登录密码（**内置默认**；已知口令，**装好立刻在界面改掉**） |
| `SESSION_HOURS` | `72` | 登录会话 token 有效期（小时） |
| `LOGIN_MAX_FAILS` | `5` | 同一 IP 连续登录失败几次后锁定 |
| `LOGIN_LOCK_SECONDS` | `300` | 锁定时长（秒） |
| `PASSWORD_MIN_LENGTH` | `8` | 改密/初始化的口令最小长度 |
| `PASSWORD_MIN_CLASSES` | `0` | 要求至少几类字符（小写/大写/数字/符号）；0=不要求 |
| `COOKIE_SECURE` | `auto` | 会话 Cookie 的 Secure 属性：`auto`（按是否 HTTPS 判定）/`true`/`false` |
| `ALLOWED_ORIGINS` | 空 | 允许跨域的来源（逗号分隔）。默认空=不启用 CORS；前后端同源时保持为空 |
| `TRUSTED_PROXIES` | 空 | **可信反向代理**列表（逗号分隔 IP/CIDR）。只有它们转发的 `X-Forwarded-For`/`X-Real-IP` 才被采信；默认空=不信任任何转发头 |
| `ENABLE_API_DOCS` | 空 | 设为 `1` 时打开 `/api/docs` 与 `/api/openapi.json`（默认关闭，排障用） |

### 2.2 网络与端口（已内置）

| 变量 | 默认 | 说明 |
|---|---|---|
| `HOST` | `0.0.0.0` | 容器内监听地址（一般不改） |
| `PORT` | `8080` | 容器内端口（镜像/compose 已固定，一般不改） |

### 2.3 运行身份与文件权限（已内置，一般不用改）

| 变量 | 默认 | 说明 |
|---|---|---|
| `APP_UID` | `10001` | 容器降权后的运行用户 UID（非 root） |
| `APP_GID` | `10001` | 容器降权后的运行用户 GID |
| `UMASK` | `000`（镜像内） | 新建目录/文件权限掩码，八进制：`002`/`000`/`022`/`077`。Unraid 用 `000` 或 `002` |

> 容器入口会把 `/app/data`、`/app/sync_folder`、`/app/strm` 的归属自动对齐到
> `APP_UID:APP_GID` 后 `setpriv` 降权运行，**宿主机目录不需要手工 chown**；
> `APP_UID`/`APP_GID` 不设也行（默认 `10001:10001`）。改完 `docker compose up -d` 生效。

### 2.4 数据目录（一般不改）

| 变量 | 默认 | 说明 |
|---|---|---|
| `DATA_DIR` | `/app/data` | 数据库+日志+缓存目录（容器内固定；想换位置改 `DATA_PATH` 挂载） |
| `SYNC_DIR` | `/app/sync_folder` | 默认同步目录（容器内固定；想换位置改 `SYNC_PATH` 挂载） |
| `LOG_LEVEL` | `INFO` | 日志级别：`DEBUG`/`INFO`/`WARNING`/`ERROR` |
| `LOG_RETENTION` | `2000` | 日志保留条数 |
| `REQUEST_TIMEOUT` | `30` | 调用云盘接口的单次请求超时（秒） |

### 2.5 定时任务

| 变量 | 默认 | 说明 |
|---|---|---|
| `DAILY_REPORT_HOUR` | `9` | 每日日报发送的整点（小时） |
| `INDEX_HOUR` | `22` | 每晚云盘索引重建的整点 |
| `INDEX_MODE` | `flat` | 索引构建方式：`flat` 全盘平铺（快，默认）/ `tree` 逐目录递归（慢，兜底） |
| `INDEX_MIN_INTERVAL_HOURS` | `24` | 自动全量重建索引的最小间隔（小时）。下限 6，别设太小（会撞风控） |
| `TASK_RETENTION_DAYS` | `90` | 任务历史保留天数 |

### 2.6 在线授权（正常安装无需配置）

发行版已把主/备授权服务器地址与 Ed25519 公钥以密文内置（`app._sealed`）。
**正常安装不需要设置任何授权变量**，只要登录后在「设置 → 安全与日志 → 在线授权」输入授权码即可。

需要覆盖时才用：

| 变量 | 默认 | 说明 |
|---|---|---|
| `LICENSE_SERVER` | 内置主地址 | 主授权服务器地址（覆盖内置值） |
| `LICENSE_BACKUP_SERVER` | 内置备地址 | 备用授权服务器地址 |
| `LICENSE_KEY` | 空 | 初始授权码（也可在网页输入，网页输入优先且持久化到库里） |
| `LICENSE_PUBLIC_KEY` | 内置公钥 | 票据验签公钥（base64 裸 32 字节）；可逗号分隔多个 |
| `LICENSE_CHECK_INTERVAL_HOURS` | `12` | **已激活**后多久验证一次（小时） |
| `LICENSE_UNACTIVATED_CHECK_SECONDS` | `300` | **未激活**时多久验证一次（秒） |
| `LICENSE_RETRY_COUNT` | `2` | 主服务器失效后重试次数（每次延时 `LICENSE_RETRY_DELAY_SECONDS`） |
| `LICENSE_RETRY_DELAY_SECONDS` | `30` | 重试间隔（秒） |
| `LICENSE_BACKUP_RETRY_COUNT` | `1` | 备用服务器额外重试次数（1 → 共验证 2 次） |
| `LICENSE_TIMEOUT_SECONDS` | `10` | 单次授权请求超时（秒） |
| `LICENSE_SERVER_DOWN_RETRY_SECONDS` | `3600` | 主备均不可达后，下次验证间隔（秒，1 小时） |
| `LICENSE_SERVER_DOWN_DISABLE_HOURS` | `24` | 主备均因服务器问题不可达满多少小时**禁用受限功能** |
| `LICENSE_GRACE_HOURS` | `24` | 离线宽限（小时，票据过期后按它算） |
| `LICENSE_FAILOVER_HOURS` | `24` | 保留项（新逻辑下主失效立即转备用，此值不再用于切换） |

> **验证节奏（固定逻辑）**：未激活每 5 分钟、已激活每 12 小时；
> 主失效 → 延时 30 秒重试 2 次 → 转备用验证 2 次（每次延时 30 秒）→
> 主备均失效 → 1 小时后再试 → 连续 24 小时不可达才禁用功能。
> 服务端可下发策略覆盖上述数值（服务端「验证策略」里改的值优先）。

### 2.7 其他（排障 / 兼容用，一般不改）

| 变量 | 默认 | 说明 |
|---|---|---|
| `GY_NO_DELETE` | 空 | 设为 `1` 时「删除云端文件」不真删，改为移到备份目录（误删保护） |
| `GY_BAK_DIR` | `CloudDrive-GYYP/backup` | 上述备份目录 |
| `GUANGYA_API_BASE` | `https://api.guangyapan.com` | 光鸭接口域名（自建反代/mock 时覆盖） |
| `GUANGYA_ACCOUNT_BASE` | `https://account.guangyapan.com` | 光鸭账号域名 |
| `PAN123_OPEN_BASE` / `PAN123_LOGIN_BASE` / `PAN123_WEB_BASE` | 123 盘官方地址 | 123 盘接口地址覆盖 |
| `TMDB_API_KEY` | 空 | TMDB 凭证（也可在界面「设置 → 通知与代理 → TMDB」里填） |
| `SCRAPE_CONCURRENCY` | `8` | 刮削并发数（界面里也能调） |
| `GS_CLOUD_PROVIDER` | 空 | 覆盖云 provider 名（排障用） |

> compose 里还固定设置了 glibc 内存参数 `MALLOC_ARENA_MAX=2`、
> `MALLOC_TRIM_THRESHOLD_=131072`、`MALLOC_MMAP_THRESHOLD_=131072`（限制 glibc 多线程
> arena 导致的内存不归还，**不建议改**）。

---

## 3. Web 界面里的运行期设置

这些不进 `.env`，存在数据库里，在网页上改、立即生效（无需重启）：

「设置」页分**七个分组**：

| 分组 | 内容 |
|---|---|
| **账号与角色** | 主盘 / 备用盘 / 123 盘的授权与连接；同步文件过滤；未命中秒传后怎么入库 |
| **传输与扫描** | 上传引擎开关；传输策略；上传账号与最终归档；带宽与额度；失败重试；云添加；扫描 / Hash / 快照 / 规则 / 安全 |
| **AI** | OpenAI 兼容接口（地址、模型名、API Key）。刮削的 AI 辅助识别、新剧改名/入库的分类、音乐 AI 识别都用这一份 |
| **通知与代理** | 通知通道（钉钉/飞书/企业微信/Telegram/Server酱/Webhook）；Emby API 与路径映射；TMDB 刮削；分类兜底封面；出网代理 |
| **界面与皮肤** | 外观偏好（款式/皮肤/明暗），写服务端 = 全设备同步 |
| **安全与日志** | 修改账号密码；**在线授权**（输入激活码、查看状态）；日志级别 |
| **版本与备份** | 版本信息/复制给支持人员；导出与导入 `.gybk` 备份 |

各功能（同步策略、STRM、刮削、通知、123 盘、音乐）的详细字段说明见
客户端右上角 **「使用说明」**（可搜索，覆盖 200+ 条目）。

---

## 4. 常见配置场景

### 4.1 只做「本地 → 云端」只读备份（最常用）

- 挂载加 `:ro`（或保持可写但不改）
- 同步方式选「只上传备份」
- 不放任何删除/镜像策略

### 4.2 本地是「中转盘」，上传成功即删本地

在 `volumes` 里该挂载**不要**加 `:ro`（读写），同步策略选「移动」或「上传即删本地」。
（策略里不会删上传失败的文件。）

### 4.3 给 Emby / Jellyfin 生成 STRM

1. 设置 `STRM_PATH`（宿主机 STRM 目录，例：`/mnt/user/Cloud-Strm`）→ 容器 `/app/strm`
2. 网页「STRM」页建 STRM 任务，放置目录填 `/app/strm`（或其子目录）
3. 「设置 → 通知与代理 → Emby」填 Emby 地址、API Key、**路径映射**（例 `/app/strm=/Strm`）

### 4.4 通过反向代理从公网访问

```sh
# .env
WEB_PORT=8080
TRUSTED_PROXIES=172.17.0.1          # 你的反代地址/网段
COOKIE_SECURE=auto
# ALLOWED_ORIGINS 留空
```

反代需支持 WebSocket。建议只在反代/内网暴露 8080，不要把 8080 直接开到公网。

### 4.5 调整内存上限

compose 默认 `mem_limit: 3g`、`memswap_limit: 4g`。同步超大文件或并发高时可调高：

```yaml
    mem_limit: 6g
    memswap_limit: 8g
```

---

## 5. 改完配置怎么生效

| 改动 | 命令 |
|---|---|
| `.env` 里任何变量 | `docker compose up -d`（重新创建容器才读到新环境） |
| `docker-compose.yml` 的挂载/端口/内存 | `docker compose up -d` |
| 网页里的设置 | 即时生效（无需重启） |
| 升级镜像 | `docker compose down` → `docker load` → 改 `APP_VERSION` → `docker compose up -d` |

> 注：`docker compose restart` **不会**重读 `.env` 的新值。

---

## 6. 校验配置

```sh
docker compose config          # 展开后的最终配置（可检查变量拼写/默认值）
docker compose exec guangya-sync env | sort | grep -v PASSWORD   # 容器内实际环境变量
```
