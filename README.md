# 椋羽 AI · Open WebUI + 免费号池（Codespace 版）

这个仓库用来在 **GitHub Codespace** 上一键跑起完整的 Open WebUI，并内置一个免费模型号池。
站点小站的 `/openwebui` 入口会跳转到这里。

## 它做了什么

创建 Codespace 后会自动：

1. 安装 Bun（号池推理需要）
2. 启动**免费号池**（`localhost:18900`，聚合 24 个免费模型）
3. 用 Docker 启动 **Open WebUI**（`localhost:8080`），并自动接上号池
4. 你只需把 `8080` 端口设为 Public，拿到公网地址

## 你要做的（约 5 分钟）

### 第 1 步：创建 Codespace

打开仓库 <https://github.com/wangking2010/openwebui-codespace> →
绿色 **Code** 按钮 → **Codespaces** 标签 → **Create codespace on main**。

首次创建会自动跑配置脚本，等它跑完（约 3-5 分钟，第一次要拉 Docker 镜像）。
看到终端打印 `Open WebUI 已就绪` 就成了。

### 第 2 步：把 8080 端口设为公开的

在 Codespace 底部的 **Ports** 面板找到 `8080`：
右键 → **Port Visibility** → **Public**。
（不设 Public 的话，只有你自己用 GitHub 账号能打开，小站访客会看到 401。）

设好后，鼠标悬停会显示一个形如
`https://wangking2010-openwebui-codespace-8080.app.github.dev` 的地址——**复制它**。

### 第 3 步：抢注管理员 + 关注册

打开上面的地址 → 第一次会让你 **注册管理员账号**，你自己注册一个（第一个就是管理员）。
然后：左下角头像 → **Admin Panel** → **Settings** → **General** → 关掉 **Enable New Sign Ups**。

### 第 4 步：把地址告诉我

把第 2 步复制的地址发给我，我配到小站的环境变量里，之后 `/openwebui` 入口就能跳过去了。

## 额度提醒

免费账号每月 120 核时，2 核机型约 60 小时。Codespace 闲置 30 分钟自动停机（0 消耗），
下次点开入口时会自动唤醒（需站点侧配了唤醒令牌）。长时间没人用就让它睡，别一直挂着。

## 排错

| 现象 | 处理 |
|---|---|
| 终端报 `bun: command not found` | 重开 Codespace 终端，或手动 `bash .devcontainer/setup.sh` |
| Open WebUI 打不开 / 一直转圈 | `docker logs -f open-webui` 看日志；首次冷启动要等 1-2 分钟 |
| 模型列表为空 | 号池没起来：`bash .devcontainer/start.sh`，或看 `runtime/ofm.log` |
| 想手动重启全部 | `bash .devcontainer/start.sh`（幂等，已在跑的不会重复起） |
