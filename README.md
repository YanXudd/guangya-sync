# 光鸭同步助手（guangya-sync）

把本地文件夹自动、增量、可靠地同步到 [光鸭云盘](https://www.guangyapan.com) 的 Docker 应用。
自带 Web 控制台：实时进度、任务历史、日志、策略配置、在线授权。

**当前版本：`1.2.80`**

> 本仓库只发布成品（预构建 Docker 镜像 + 部署文件），不含源码。

## 安装

1. 到 [Releases](https://github.com/YanXudd/guangya-sync/releases) 下载
   `guangya-sync-1.2.80-release.tar.gz` 并解压
2. 导入镜像并启动：

```sh
docker load -i guangya-sync-1.2.80-image.tar.gz
cp .env.example .env
docker compose up -d
```

`.env` 里需要设置的参数：

| 参数 | 默认 | 说明 |
|---|---|---|
| `WEB_PORT` | `8080` | 宿主机 Web 端口（容器内固定 8080） |
| `TZ` | `Asia/Shanghai` | 时区 |
| `DATA_PATH` | `./data` | 数据目录 → `/app/data`（数据库、日志、缓存） |
| `SYNC_PATH` | `./sync_folder` | 同步目录 → `/app/sync_folder`（要上传的文件放这里） |
| `STRM_PATH` | `./strm` | STRM 目录 → `/app/strm`（`.strm` 写在这里） |
| `UMASK` | `000` | 新建文件权限掩码：`000`=777 / `002`=775 / `022`=755 |

登录账号 `admin`、密码 `adminadmin` 是内置默认，装好后请立即在界面里改掉。
其余配置（授权、会话、限速、并发等）都已内置默认值，不用设置。

打开 `http://<宿主机IP>:8080`。

### 一键脚本

```sh
tar xzf guangya-sync-1.2.80-release.tar.gz && cd guangya-sync-1.2.80
sh install.sh
```

脚本会导入镜像、生成 `.env`、创建挂载目录并启动容器。

### Unraid 等面板

| 面板字段 | 值 | 容器内 |
|---|---|---|
| 镜像 | `guangya-sync:1.2.80` | 先 `docker load -i guangya-sync-1.2.80-image.tar.gz` |
| Web 端口 | 容器端口 `8080`，宿主机填想用的端口 | 容器内固定 8080 |
| 数据目录 | 宿主机目录（例 `./data`） | `/app/data` |
| 同步目录 | 宿主机目录（例 `./sync_folder`） | `/app/sync_folder` |
| STRM | 宿主机目录（例 `./strm`） | `/app/strm` |
| 时区 | `TZ=Asia/Shanghai` | — |
| UMASK | `UMASK=000` | — |

宿主机目录不需要手工 chown，容器会自动对齐归属后以非 root 运行。

## 首次使用

1. 登录光鸭账号：「设置 → 账号与角色 → 主盘」，填手机号收验证码登录
2. 新建自动同步：「同步传输 → ＋ 新建同步」，选本地来源（如 `/app/sync_folder/movies`）
   → 选云盘目的地 → 选同步方式（默认「只上传备份」）
3. 激活授权：「设置 → 安全与日志 → 在线授权」，输入授权码

STRM 任务里的「放置目录」填 `/app/strm`（或其子目录），对应宿主机的 `STRM_PATH`。

## 在线授权

- 授权服务器已内置，不需要配置
- 首次使用：登录后进入「设置 → 安全与日志 → 在线授权」，输入授权码激活
- 授权校验由客户端自动完成，无需配置
- 授权失效时受限功能会立即停用（同步 / STRM / 刮削；「我的云盘」仍可用），
  续期或重新激活后自动恢复

## 升级与回滚

```sh
docker compose down
docker load -i guangya-sync-<新版本>-image.tar.gz
# 把 .env 的 APP_VERSION 改成新版本号
docker compose up -d
```

数据在 `DATA_PATH` 指定的宿主机目录里（默认 `./data`），升级只换镜像，不会丢数据。
**回滚**：把 `.env` 的 `APP_VERSION` 改回旧版本号，再 `docker compose up -d`。

## 备份与迁移

- **应用内备份**：「设置 → 版本与备份 → 备份」，导出 `.gybk` 单文件（含数据库与配置）
- **整目录备份**：打包或复制 `DATA_PATH` 指向的宿主机目录

## 常见问题

**Q：8080 被占用？**
改 `.env` 的 `WEB_PORT`，再 `docker compose up -d`。

**Q：容器起不来，日志说目录不可写？**
宿主机目录所在文件系统需要支持权限修改（不要用 NTFS 或某些 SMB 挂载）。

**Q：升级后任务或设置没了？**
数据在 `DATA_PATH` 目录里，升级只换镜像；确认 `DATA_PATH` 没变、目录没被清空。

**Q：授权显示「授权服务器不可达」？**
短时间不可达不影响使用；检查宿主网络或代理，之后会自动重试。

**Q：怎么改密码 / 账号？**
默认账号 `admin`、密码 `adminadmin`，在「设置 → 账号与角色」里改，立即生效。

## 文档

| 文档 | 内容 |
|---|---|
| [docs/DOCKER.md](docs/DOCKER.md) | Docker 使用说明：挂载、权限、反向代理、备份、排错、卸载 |
| [docs/CONFIG.md](docs/CONFIG.md) | 配置说明 |
| [CHANGELOG.md](CHANGELOG.md) | 版本历史 |

## 免责声明

- 本项目仅供学习与个人使用，请遵守光鸭云盘的服务条款与当地法律法规。
- 使用本工具产生的任何数据丢失、账号风险或法律问题，由使用者自行承担。
- 本项目与光鸭云盘官方无关，未获官方背书。
