# Docker 详细使用说明

本文件是**光鸭同步助手（guangya-sync）**的 Docker 部署与运维手册。
面向把镜像跑起来的用户；配置项含义见 [CONFIG.md](CONFIG.md)。

- [1. 文件清单](#1-文件清单)
- [2. 安装（只需设置 6 个参数）](#2-安装只需设置-6-个参数)
- [3. 目录挂载](#3-目录挂载)
- [4. 运行身份与权限（UID/GID、UMASK）](#4-运行身份与权限uidgid-umask)
- [5. 端口与反向代理](#5-端口与反向代理)
- [6. 数据与备份](#6-数据与备份)
- [7. 升级与回滚](#7-升级与回滚)
- [8. 健康检查与日志](#8-健康检查与日志)
- [9. 排错](#9-排错)
- [10. 卸载](#10-卸载)

---

## 1. 文件清单

从 [Releases](https://github.com/YanXudd/guangya-sync/releases) 下载
`guangya-sync-1.2.80-release.tar.gz`，解压后得到 `guangya-sync-1.2.80/`：

| 文件 | 说明 |
|---|---|
| `guangya-sync-1.2.80-image.tar.gz` | 预构建镜像（`docker load` 用，约 100MB） |
| `docker-compose.yml` | 编排文件（**直接使用预构建镜像，无 `build:`**） |
| `.env.example` | 配置模板，复制成 `.env` 使用 |
| `install.sh` | 一键安装：导入镜像 → 生成 `.env` → 创建目录 → 启动 |
| `README-成品.md` | 成品包说明 |

> 本仓库本身的文件（`docker-compose.yml`、`.env.example`、`install.sh`）与成品包内的一致；
> 镜像不在仓库里（太大），只放在 Release 资产。

---

## 2. 安装（只需设置 6 个参数）

**全部可配置项只有 6 个**（`docker-compose.yml` 里也只出现这 6 个），其余全部内置默认
（登录账号 `admin` / 密码 `adminadmin`、授权服务器地址与公钥、校验策略、会话与登录节流……）：

| 参数 | 默认 | 对应容器内 | 说明 |
|---|---|---|---|
| `WEB_PORT` | `8080` | `8080` | 宿主机 Web 端口（容器内固定 8080） |
| `TZ` | `Asia/Shanghai` | — | 时区，影响日志时间与定时任务 |
| `DATA_PATH` | `./data` | `/app/data` | 数据目录：数据库、日志、缓存（丢了等于丢全部任务与索引） |
| `SYNC_PATH` | `./sync_folder` | `/app/sync_folder` | 同步目录：需要上传的文件放这里 |
| `STRM_PATH` | `./strm` | `/app/strm` | STRM 目录：`.strm` 写在这里，Emby/Jellyfin 读同一目录 |
| `UMASK` | `000` | — | 新建文件权限掩码：`000`=777 / `002`=775 / `022`=755 |

### 2.1 一键脚本

```sh
tar xzf guangya-sync-1.2.80-release.tar.gz
cd guangya-sync-1.2.80
sh install.sh
```

脚本做三件事：

1. `docker load -i guangya-sync-1.2.80-image.tar.gz`
2. 没有 `.env` 时从 `.env.example` 生成（**默认参数即可用**，登录账号 `admin` / 密码 `adminadmin`）
3. 创建 `.env` 里 `DATA_PATH` / `SYNC_PATH` / `STRM_PATH` 指向的目录，然后 `docker compose up -d`

### 2.2 手动

```sh
docker load -i guangya-sync-1.2.80-image.tar.gz
cp .env.example .env
# 按需改 6 个参数（不改也能跑）
docker compose up -d
```

### 2.3 Unraid / 群晖等面板（不使用 compose）

在面板里建容器时填这几个字段即可（其余保持镜像默认）：

| 面板字段 | 值 | 容器内 / 说明 |
|---|---|---|
| 镜像 | `guangya-sync:1.2.80` | 先 `docker load -i guangya-sync-1.2.80-image.tar.gz` |
| 网络类型 | 你的自定义网络 / bridge | 用自定义网络指定 IP 时可不做端口映射，直接 `http://<IP>:8080` |
| **Web 端口** | 容器端口 `8080`（宿主机填你想用的端口） | 容器内固定 8080 |
| **数据目录**（路径） | 宿主机目录 | → `/app/data` |
| **同步目录**（路径） | 宿主机目录 | → `/app/sync_folder` |
| **STRM**（路径） | 宿主机目录 | → `/app/strm` |
| **时区**（变量） | `TZ=Asia/Shanghai` | 影响日志时间与定时任务 |
| **UMASK**（变量） | `UMASK=000` | 新建文件权限掩码 |

> 登录账号/密码**不用填**（内置 `admin` / `adminadmin`）。
> 宿主机目录**不需要手工 chown**（见 §4）。

### 2.4 验证

```sh
docker compose ps                                 # 状态应 healthy
curl -s http://127.0.0.1:8080/api/version         # {"version":"1.2.80",...}
curl -s http://127.0.0.1:8080/healthz             # {"ok":true,"status":"live",...}
curl -s http://127.0.0.1:8080/api/readiness       # {"ok":true,"status":"ready",...}
```

---

## 3. 目录挂载

`docker-compose.yml` 默认挂三处（都是 `.env` 里的参数，容器内路径固定）：

| 宿主机（`.env` 参数） | 容器内 | 说明 |
|---|---|---|
| `DATA_PATH`（默认 `./data`） | `/app/data` | SQLite 数据库 + 日志 + 缓存（**持久化，不要手工删**） |
| `SYNC_PATH`（默认 `./sync_folder`） | `/app/sync_folder` | 默认同步目录：需要上传的文件放这里 |
| `STRM_PATH`（默认 `./strm`） | `/app/strm` | STRM 放置目录：`.strm` 写在这里，Emby/Jellyfin 读同一目录 |

### 3.1 挂额外目录（NAS / 硬盘）

在 `docker-compose.yml` 的 `volumes:` 段加一行，例如：

```yaml
      - ./sync_folder:/app/sync_folder
      # 只读挂载（只做本地→云端备份时推荐）
      - /mnt/nas-movies:/app/sync_folder/movies:ro
      # 可写挂载（要开「上传即删本地」时必须是可写）
      - /mnt/disk1/photos:/app/sync_folder/photos
```

改完 `docker compose up -d` 生效，然后在 Web 界面为每个挂载点建一条同步规则：
「同步传输 → ＋ 新建同步」，来源选容器内路径（如 `/app/sync_folder/movies`）。

> STRM 任务里的「放置目录」填 `/app/strm`（或其子目录），对应宿主机的 `STRM_PATH`。

### 3.2 关于只读（`:ro`）

- 只读挂载**不能**开「上传即删本地」/「移动」策略（会报错）。
- 挂载点只影响容器内可见性，NAS 本身的挂载由宿主机负责（如 `/etc/fstab`）。

### 3.3 路径映射（Emby 刮削）

刮削 / STRM 需要**容器内路径 ↔ Emby 看到的路径**映射。若 Emby 与本容器看到的同一文件
路径不同（例如容器 `/app/strm`，Emby `/mnt/user/Cloud-Strm`），在
「设置 → 通知与代理 → Emby」里填映射（格式 `助手前缀=Emby前缀`，例 `/app/strm=/Strm`）。
**路径映射必须填**，否则 Emby 通知会失败。

---

## 4. 运行身份与权限（UID/GID、UMASK）

### 4.1 怎么运行的

- 容器入口（`gy-entrypoint.sh`）以 root 启动，只做一件事：把三个挂载点
  `/app/data`、`/app/sync_folder`、`/app/strm` 的归属对齐到 `APP_UID:APP_GID`
  （默认 `10001:10001`），必要时开放顶层写权限；然后立刻 `setpriv` 降权，
  **真正的 Python 进程始终以非 root 运行**。
- 因此**宿主机目录不需要手工 chown**，也不需要设置 `APP_UID` / `APP_GID`。
- `security_opt: no-new-privileges:true`：降权之后拿不到任何提权能力，
  镜像内也没有 setuid/sudo。

> 数据目录会递归修正归属（SQLite 及其 WAL/日志）；同步目录与 STRM 目录只改顶层
> 归属与权限，**不递归**改你媒体库里原有文件。

### 4.2 想指定运行身份

在 `.env` 里写 `APP_UID` / `APP_GID`（例如 Unraid 的 `nobody:users` 是 `99:100`），
入口脚本按这两个值对齐归属并降权。常见组合：

| 场景 | 建议 |
|---|---|
| 默认（推荐） | 不设，即 `10001:10001` |
| Unraid（共享归属 `nobody:users`） | `APP_UID=99` `APP_GID=100` `UMASK=000`（或更严格的 `002`） |
| 想文件归宿主本人 | `APP_UID=$(id -u)` `APP_GID=$(id -g)` |

### 4.3 UMASK

`UMASK` 控制容器新建目录/文件的权限（镜像默认 `000` → 目录 777；可在 `.env` 覆盖）：

| UMASK | 新建目录 | 新建文件 |
|---|---|---|
| `000` | `777` | `666` |
| `002` | `775` | `664` |
| `022` | `755` | `644` |

### 4.4 若仍报「目录不可写」

- 宿主机目录所在文件系统不支持 chown（NTFS / 某些 SMB 挂载）→ 换本地目录，或把
  `APP_UID`/`APP_GID` 改成能写该目录的 uid/gid。
- 你自己用 `--user` 指定了别的身份 → 入口脚本不会以 root 启动，无法对齐归属，
  需自己对目录 `chown`。

### 4.5 从老的 root 容器迁移数据

老版本（1.2.77 及之前）以 `10001:10001` 直接运行，数据可能属旧身份。新版本入口脚本
会自动把 `/app/data` 递归对齐到 `APP_UID:APP_GID`，**无需手工操作**；若想自己核对：

```sh
docker compose exec guangya-sync id -u             # 期望 10001（不是 0）
docker compose exec guangya-sync ls -l /app/data   # 归属已对齐
```

---

## 5. 端口与反向代理

- 宿主机端口由 `.env` 的 `WEB_PORT` 决定（默认 `8080:8080`）。
- 走反向代理（Nginx / Caddy / Traefik / Lucky 等）时：

  1. 把反向代理的地址加进 `.env` 的 `TRUSTED_PROXIES`（逗号分隔 IP 或 CIDR），
     否则审计里来源 IP 全是代理地址：
     ```sh
     TRUSTED_PROXIES=192.168.1.10,172.17.0.0/16
     ```
  2. HTTPS 部署建议 `COOKIE_SECURE=auto`（默认）或 `true`。
  3. 反代要支持 WebSocket（实时进度/日志推送）并设置较长的读取超时。
  4. `ALLOWED_ORIGINS` 仅在前后端**不同源**时需要；默认留空（最安全）。

---

## 6. 数据与备份

### 6.1 数据在哪

| 数据 | 位置 |
|---|---|
| SQLite（同步索引、任务历史、设置、账号） | `<DATA_PATH>/guangya-sync.db`（容器 `/app/data/guangya-sync.db`） |
| 日志 | `<DATA_PATH>/logs/app.log` |
| STRM 备份 zip、缓存 | `<DATA_PATH>/...` |

`docker compose down` **不删数据**；只有你手工删掉 `DATA_PATH` 目录才会丢。

### 6.2 应用内备份（推荐）

Web 界面「设置 → 版本与备份 → 备份」导出 `guangya-backup-YYYYMMDD-HHMMSS.gybk`
（单文件、AES-256-GCM 加密、含数据库与配置）。恢复同样在「版本与备份」里导入。

### 6.3 整目录备份 / 迁移

```sh
# 备份（DATA_PATH 换成你的 .env 里的值，默认 ./data）
docker compose down
tar czf guangya-data-$(date +%F).tar.gz -C ./data .
docker compose up -d

# 新机器恢复
mkdir -p ./data && tar xzf guangya-data-YYYY-MM-DD.tar.gz -C ./data
```

> 换机器时别忘把 `.env` 和 `SYNC_PATH`/`STRM_PATH` 的内容一起带走。

---

## 7. 升级与回滚

```sh
cd guangya-sync-<目录>
docker compose down
docker load -i guangya-sync-<新版本>-image.tar.gz
# 编辑 .env：APP_VERSION=<新版本>
docker compose up -d
```

- 版本 = `APP_VERSION`（同时决定镜像 tag），`/api/version` 返回同一个值，便于核对。
- **回滚**：把 `APP_VERSION` 改回旧版本编号 `docker compose up -d`（旧镜像还在本机时）。
- 升级不丢数据（`DATA_PATH` 不变）。
- 跨大版本升级前建议先在「设置 → 版本与备份」导出 `.gybk`。

---

## 8. 健康检查与日志

| 端点 | 说明 |
|---|---|
| `GET /healthz` | 存活探针：只回答进程在不在（不查 DB） |
| `GET /api/readiness` | 就绪探针：DB 可读写 + 数据目录可写 + 关键 worker 存活；未登录只回 `{ok,status,version}` |
| `GET /api/version` | 版本信息（免登录）：version/build_time/author/product |

compose 的 `healthcheck` 用 `/api/readiness`，间隔 30s、超时 5s、重试 3 次、启动宽限 25s。

```sh
docker compose logs -f --tail=100          # 看日志
docker compose ps                          # 看健康状态
docker stats guangya-sync                  # 看内存/CPU
```

日志按 docker 的 `json-file` 驱动轮转：单文件 10MB × 3 个。

---

## 9. 排错

| 现象 | 原因 / 处理 |
|---|---|
| `unable to open database file` / 目录不可写 | 见 §4.4（文件系统不支持 chown / 自行 `--user`） |
| 容器反复重启 | `docker compose logs --tail=100` 看报错；`docker compose ps` 看 HEALTH；常见是端口占用 |
| 端口被占 | 改 `.env` 的 `WEB_PORT` |
| 登录后所有接口 403 / 停在授权卡片 | 未激活或授权失效 → 「设置 → 在线授权」输入授权码；或授权服务器不可达 |
| Emby 里点开不能播 | 检查 STRM 放置目录是否被 Emby 读到、路径映射、直链是否过期 |
| 刮削全失败 | TMDB 需要出网；配「设置 → 通知与代理 → 出网代理」与 TMDB API Key |
| 内存涨到 limit 被杀 | 调高 compose 的 `mem_limit`/`memswap_limit`（默认 3g）；或调低并发 |
| 反向代理后来源 IP 全是代理 | 配 `TRUSTED_PROXIES` |
| Unraid STRM 报 Permission denied | `UMASK=000`（默认已是）+ 可选 `APP_UID=99 APP_GID=100` |
| 忘记管理员密码 | 重置数据目录会丢配置；建议先备份 `.gybk`。默认账号 `admin` / 密码 `adminadmin` |

查看日志里的关键信息：

```sh
docker compose logs guangya-sync | grep -i "WARNING\|ERROR"
docker compose exec guangya-sync ls -l /app/data        # 容器内权限
docker compose exec guangya-sync python -c "import os; print(os.getuid(), os.getgid())"
```

---

## 10. 卸载

```sh
docker compose down                # 停容器（DATA_PATH 里的数据保留）
docker rmi guangya-sync:1.2.80     # 删镜像
# 要彻底清掉数据：再手工删除 DATA_PATH 指向的目录
```

---

## 附：镜像标签约定

- 镜像 tag = `guangya-sync:<version>`，如 `guangya-sync:1.2.80`，不用 `latest`。
- 原因：升级出问题可直接用旧 tag 回滚；报障时能确认跑的是哪一版
  （`/api/version` 返回同一个值）。

## 附：镜像里有什么

- 全部 68 个业务模块：Cython 原生扩展 `.so`（已 `strip`，无符号表/调试信息）；
  **无 `.py` 源码、无 `.pyc`**。
- 静态前端（`app/web/`）、`default_runtime.json`（出厂默认配置）、依赖库、
  入口脚本 `/usr/local/bin/gy-entrypoint.sh`。
- **没有**：`scripts/`、`tests/`、任何 `.env`、明文授权服务器地址/公钥。
