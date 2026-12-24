# 配置说明

在 `.env` 里按需修改这几个参数，其余全部内置默认。

| 参数 | 默认 | 说明 |
|---|---|---|
| `WEB_PORT` | `8080` | 宿主机 Web 端口（容器内固定 8080） |
| `TZ` | `Asia/Shanghai` | 时区 |
| `DATA_PATH` | `./data` | 数据目录（宿主机）→ `/app/data` |
| `SYNC_PATH` | `./sync_folder` | 同步目录（宿主机）→ `/app/sync_folder` |
| `STRM_PATH` | `./strm` | STRM 目录（宿主机）→ `/app/strm` |
| `UMASK` | `000` | 新建文件权限掩码：`000`=777 / `002`=775 / `022`=755 |

- 登录账号 `admin` / 密码 `adminadmin` 已内置，登录后请在界面里改掉。
- 授权、会话、限速、并发等都已内置默认值，不用设置。
- 模板见 [`.env.example`](../.env.example)。改完 `.env` 后 `docker compose up -d` 生效。

## 其他可选参数

| 变量 | 说明 |
|---|---|
| `APP_UID` / `APP_GID` | 容器运行身份（默认 `10001:10001`；Unraid 可设 `99:100`） |
| `TRUSTED_PROXIES` | 反向代理地址（逗号分隔 IP/CIDR） |
| `LOG_LEVEL` | 日志级别（默认 `INFO`） |

同步策略、STRM、刮削、通知、AI、123 盘、音乐等运行期设置在 Web 界面里修改，即时生效。

## 配置怎么生效

| 改动 | 命令 |
|---|---|
| `.env` 或 compose | `docker compose up -d` |
| Web 界面里的设置 | 即时生效 |
| 升级镜像 | `docker compose down` → `docker load` → 改 `APP_VERSION` → `docker compose up -d` |
