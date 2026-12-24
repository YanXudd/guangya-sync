# Docker 详细使用说明

本文件是**光鸭同步助手（guangya-sync）**的 Docker 部署与运维手册。
面向把镜像跑起来的用户；配置项含义见 [CONFIG.md](CONFIG.md)。

- [1. 文件清单](#1-文件清单)
- [2. 安装](#2-安装)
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
`guangya-sync-1.2.77-release.tar.gz`，解压后得到 `guangya-sync-1.2.77/`：

| 文件 | 说明 |
|---|---|
| `guangya-sync-1.2.77-image.tar.gz` | 预构建镜像（`docker load` 用，约 100MB） |
| `docker-compose.yml` | 编排文件（**直接使用预构建镜像，无 `build:`**） |
| `.env.example` | 配置模板，复制成 `.env` 使用 |
| `install.sh` | 一键安装：导入镜像 → 生成 `.env` → 启动 |
| `README-成品.md` | 成品包说明 |

> 本仓库本身的文件（`docker-compose.yml`、`.env.example`、`install.sh`）与成品包内的一致；
> 镜像不在仓库里（太大），只放在 Release 资产。

---

## 2. 安装

### 2.1 一键脚本

```sh
tar xzf guangya-sync-1.2.77-release.tar.gz
cd guangya-sync-1.2.77
sh install.sh
```

脚本做三件事：

1. `docker load -i guangya-sync-1.2.77-image.tar.gz`
2. 没有 `.env` 时从 `.env.example` 生成，并**随机生成管理员密码**（打印在终端）
3. `mkdir -p sync_folder` 并 `chown` 到 `APP_UID:APP_GID`，然后 `docker compose up -d`

### 2.2 手动

```sh
docker load -i guangya-sync-1.2.77-image.tar.gz
cp .env.example .env
# 编辑 .env：至少改 ADMIN_PASSWORD
docker compose up -d
```

> ⚠️ 手动方式不改 `ADMIN_PASSWORD` 就会用默认 `adminadmin`（已知口令）。
> 启动日志会 WARNING、界面顶部会常驻提示。

### 2.3 验证

```sh
docker compose ps                                 # 状态应 healthy
curl -s http://127.0.0.1:8080/api/version         # {"version":"1.2.77",...}
curl -s http://127.0.0.1:8080/healthz             # {"ok":true,"status":"live",...}
curl -s http://127.0.0.1:8080/api/readiness       # {"ok":true,"status":"ready",...}
```

---

## 3. 目录挂载

`docker-compose.yml` 默认挂了两处：

| 宿主机 | 容器内 | 说明 |
|---|---|---|
| 命名卷 `guangya-data` | `/app/data` | SQLite 数据库 + 日志 + 缓存（**持久化，不要手工删**） |
| `./sync_folder` | `/app/sync_folder` | 默认同步目录 |

### 3.1 挂你自己的目录（NAS / 硬盘）

在 `docker-compose.yml` 的 `volumes:` 段加一行，例如：

```yaml
      - ./sync_folder:/app/sync_folder
      # 只读挂载（只做本地→云端备份时推荐）
      - /mnt/nas-movies:/app/sync_folder/movies:ro
      # STRM 放置目录（给 Emby 读）
      - /mnt/nas-cloud-strm:/Cloud-Strm
      # 可写挂载（要开「上传即删本地」时必须是可写）
      - /mnt/disk1/photos:/app/sync_folder/photos
```

改完 `docker compose up -d` 生效，然后在 Web 界面为每个挂载点建一条同步规则：
「同步传输 → ＋ 新建同步」，来源选容器内路径（如 `/app/sync_folder/movies`）。

### 3.2 关于只读（`:ro`）

- 只读挂载**不能**开「上传即删本地」/「移动」策略（会报错）。
- 挂载点只影响容器内可见性，NAS 本身的挂载由宿主机负责（如 `/etc/fstab`）。

### 3.3 路径映射（Emby 刮削）

刮削 / STRM 需要**容器内路径 ↔ Emby 看到的路径**映射。若 Emby 与本容器看到的同一文件
路径不同（例如容器 `/Cloud-Strm`，Emby `/mnt/user/Cloud-Strm`），在
「设置 → 通知与代理 → Emby」里填映射。**路径映射必须填**，否则 Emby 通知会失败。

---

## 4. 运行身份与权限（UID/GID、UMASK）

容器**默认非 root**：`user: "${APP_UID:-10001}:${APP_GID:-10001}"`，
`security_opt: no-new-privileges:true`。镜像里没有任何"以 root 启动再降权"的入口。

### 4.1 为什么会「目录不可写」

宿主机上的 `./sync_folder` 是你（如 `1000:1000`）建的，容器内进程是 `10001:10001`，
于是写不进去——程序**不会退回 root**，直接拒绝启动并报错。

两种处理：

```sh
# 方案 A：改宿主机属主
sudo chown -R 10001:10001 ./sync_folder

# 方案 B：改容器运行身份（写进 .env）
APP_UID=1000
APP_GID=1000
```

### 4.2 Unraid / 群晖

- **Unraid**：共享归属是 `nobody:users(99:100)`，建议
  `APP_UID=99`、`APP_GID=100`、`UMASK=000`（或更严格的 `002`）。
- **群晖**：按实际共享属主填写 `APP_UID`/`APP_GID`。
- `UMASK` 控制容器新建目录/文件的权限（默认 022 → 目录 755）；Unraid 上设 `000`
  可以让容器建的目录 Unraid 端也能写。

### 4.3 从老的 root 容器迁移数据

老版本以 root 运行，`./data` 与 `./sync_folder` 都归 root。可直接：

```sh
docker compose down
sudo chown -R 10001:10001 ./data ./sync_folder     # 若 .env 改过 APP_UID/APP_GID 就换成对应值
docker compose up -d
docker compose exec guangya-sync id -u             # 期望 10001（不是 0）
docker compose exec guangya-sync ls -l /app/data   # 期望属主不是 root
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
| SQLite（同步索引、任务历史、设置、账号） | `/app/data/guangya-sync.db` |
| 日志 | `/app/data/logs/app.log` |
| STRM 备份 zip、缓存 | `/app/data/...` |

对应命名卷 `<compose 项目名>_guangya-data`，默认 `guangya-sync_guangya-data`。
`docker compose down` **不删卷**；只有 `docker compose down -v` 或 `docker volume rm` 才删。

### 6.2 应用内备份（推荐）

Web 界面「设置 → 版本与备份 → 备份」导出 `guangya-backup-YYYYMMDD-HHMMSS.gybk`
（单文件、AES-256-GCM 加密、含数据库与配置）。恢复同样在「版本与备份」里导入。

### 6.3 整卷备份 / 迁移

```sh
# 备份
docker compose down
docker run --rm -v guangya-sync_guangya-data:/data -v "$PWD":/backup alpine \
  tar czf /backup/guangya-data-$(date +%F).tar.gz -C /data .
docker compose up -d

# 新机器恢复
docker volume create guangya-sync_guangya-data
docker run --rm -v guangya-sync_guangya-data:/data -v "$PWD":/backup alpine \
  tar xzf /backup/guangya-data-YYYY-MM-DD.tar.gz -C /data
```

> 换机器时别忘把 `.env` 和挂载的同步目录一起带走。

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
- 升级不丢数据（命名卷不变）。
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
| `unable to open database file` / 目录不可写 | 属主不对 → `chown` 或改 `APP_UID/APP_GID`（见 §4） |
| 容器反复重启 | `docker compose logs --tail=100` 看报错；`docker compose ps` 看 HEALTH；常见是目录权限/端口占用 |
| 端口被占 | 改 `.env` 的 `WEB_PORT` |
| 登录后所有接口 403 / 停在授权卡片 | 未激活或授权失效 → 「设置 → 在线授权」输入授权码；或授权服务器不可达（见 §在线授权） |
| Emby 里点开不能播 | 检查 STRM 放置目录是否被 Emby 读到、路径映射、直链是否过期 |
| 刮削全失败 | TMDB 需要出网；配「设置 → 通知与代理 → 出网代理」与 TMDB API Key |
| 内存涨到 limit 被杀 | 调高 compose 的 `mem_limit`/`memswap_limit`（默认 3g）；或调低并发 |
| 反向代理后来源 IP 全是代理 | 配 `TRUSTED_PROXIES` |
| Unraid STRM "有时候"报 Permission denied | `APP_UID=99 APP_GID=100 UMASK=000` |
| 忘记管理员密码 | 有待办方式：进容器改库，或重置数据卷（会丢配置）。建议先备份 `.gybk` |

查看日志里的关键信息：

```sh
docker compose logs guangya-sync | grep -i "WARNING\|ERROR"
docker compose exec guangya-sync ls -l /app/data        # 容器内权限
docker compose exec guangya-sync python -c "import os; print(os.getuid(), os.getgid())"
```

---

## 10. 卸载

```sh
docker compose down            # 停容器；数据卷保留
docker compose down -v         # 同时删除命名卷（⚠️ 数据会丢）
docker rmi guangya-sync:1.2.77 # 删镜像
```

---

## 附：镜像标签约定

- 镜像 tag = `guangya-sync:<version>`，如 `guangya-sync:1.2.77`，不用 `latest`。
- 原因：升级出问题可直接用旧 tag 回滚；报障时能确认跑的是哪一版
  （`/api/version` 返回同一个值）。

## 附：镜像里有什么

- 全部 68 个业务模块：Cython 原生扩展 `.so`（已 `strip`，无符号表/调试信息）；
  **无 `.py` 源码、无 `.pyc`**。
- 静态前端（`app/web/`）、`default_runtime.json`（出厂默认配置）、依赖库。
- **没有**：`scripts/`、`tests/`、任何 `.env`、明文授权服务器地址/公钥。
