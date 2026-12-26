# Docker 使用说明

## 安装

1. 下载 Release 里的 `guangya-sync-1.2.94-release.tar.gz` 并解压
2. `docker load -i guangya-sync-1.2.94-image.tar.gz`
3. `cp .env.example .env`（按需修改）
4. `docker compose up -d`

打开 `http://<宿主机IP>:8080`，首次登录 `admin` / `adminadmin`（请立即改密）。

| 参数 | 默认 | 容器内 |
|---|---|---|
| `WEB_PORT` | `8080` | `8080` |
| `TZ` | `Asia/Shanghai` | — |
| `DATA_PATH` | `./data` | `/app/data` |
| `SYNC_PATH` | `./sync_folder` | `/app/sync_folder` |
| `STRM_PATH` | `./strm` | `/app/strm` |
| `UMASK` | `000` | — |

Unraid / 群晖等面板手动建容器时填同样的字段即可（镜像 `guangya-sync:1.2.94`）。

## 目录挂载

- `/app/data`：数据库、日志、缓存（持久化，不要手工删）
- `/app/sync_folder`：需要上传的文件放这里
- `/app/strm`：`.strm` 写在这里，Emby/Jellyfin 读同一目录

挂额外目录：在 compose 的 `volumes:` 加一行，例如：

```yaml
      - /path/to/movies:/app/sync_folder/movies:ro
```

改完 `docker compose up -d` 生效。

## 权限

容器启动时会自动对齐三个挂载目录的归属，并以非 root 运行，宿主机目录不需要手工 chown。
如需指定运行身份，在 `.env` 里设 `APP_UID` / `APP_GID`（例如 Unraid 用 `99:100`）。

## 端口与反向代理

- 宿主机端口由 `WEB_PORT` 决定。
- 走反向代理时把代理地址加进 `TRUSTED_PROXIES`（逗号分隔 IP 或 CIDR），反代需支持 WebSocket。
- 建议只在反向代理或内网暴露端口，不要把 8080 直接开到公网。

## 备份与恢复

- 应用内：「设置 → 安全与备份 → 导出备份」，导出 `.gybk` 单文件（含数据库与配置）。
- 整目录：打包或复制 `DATA_PATH` 指向的宿主机目录即可。

## 升级与回滚

```sh
docker compose down
docker load -i guangya-sync-<新版本>-image.tar.gz
# 改 .env 的 APP_VERSION
docker compose up -d
```

数据在 `DATA_PATH` 里，升级只换镜像不会丢数据。回滚：改回旧版本号再 `up -d`。

## 健康检查与日志

```sh
docker compose ps
docker compose logs -f --tail=100
curl -s http://127.0.0.1:8080/healthz
curl -s http://127.0.0.1:8080/api/version
```

## 排错

| 现象 | 处理 |
|---|---|
| 端口被占 | 改 `WEB_PORT` |
| 目录不可写 | 换支持权限的本地目录，或设 `APP_UID`/`APP_GID` |
| 登录后停在授权卡片 | 「设置 → 版本与授权 → 在线授权」输入授权码 |
| Emby 里不能播 | 检查 STRM 目录与 Emby 路径映射、直链是否过期 |
| 刮削失败 | 检查出网与 TMDB 配置 |
| 反向代理后来源 IP 都是代理 | 配置 `TRUSTED_PROXIES` |
| 忘记密码 | 默认 `admin` / `adminadmin`，或恢复备份 |

## 卸载

```sh
docker compose down                # 停容器，数据保留
docker rmi guangya-sync:1.2.94     # 删镜像
# 彻底清理再手工删除 DATA_PATH 目录
```
