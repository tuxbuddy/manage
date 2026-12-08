# 软件仓库

私有软件仓库覆盖 RPM / DEB 两种包格式：上游同步 → 校验落盘 → 元数据生成与 GPG 签名 → 发布（原子切换）→ 分发给受管主机。入口 `/manage/repository-ops`。

![软件仓库列表](../guide/images/repositories.png)

## 建仓与上游

- **新建仓库**：选项目、包格式（rpm/deb）、架构；可设置描述、发布保留版本数等。
- **上游源**：添加上游 URL；同步计划（每日/每周间隔）由后台调度器执行；上游画像支持按版本/过滤器的定制同步。

## 同步与发布

- **同步**：从上游拉取 repomd（RPM）或 Release/Packages（DEB），逐包 sha256 校验落盘；GPG 密钥存在时用 `rpmkeys` 做签名校验，无效包进隔离区。
- **上传**：除同步外支持手工上传（分片续传，单包上限 2 GiB）。
- **发布**：生成 repodata / Dists 元数据并做 Go 原生 OpenPGP 签名（`repomd.xml.asc` / `InRelease`），产出不可变 revision，`current` 指针原子切换；历史版本按保留策略 GC（被分发引用的版本永不删除）。

## 分发给受管主机

- Agent 定期拉取所属项目的分发配置，自动生成 `/etc/yum.repos.d/*.repo`（`repo_gpgcheck=1`）或 apt `signed-by` 源；
- 公开镜像源地址：`http://<控制台域名>/repo/<仓库id>/current/...`（无需认证），yum / apt 直接可用；
- 远程发布节点（repository-node）：把仓库发布到远端机器，控制台入队任务，节点认领执行（见 [Docker 部署 §4](../guide/deploy-docker.md#_4-远程发布节点-repository-node)）。

## 包管理

- 包列表支持按名称/版本检索；包删除按 NEVRA 精确匹配；
- 隔离区：签名校验失败包进入隔离，可人工核查后放行；
- 库存导入导出、任务日志与诊断下载、任务取消/重试均在仓库运维页。

![仓库运维](../guide/images/repository-ops.png)
