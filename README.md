# dsh-session-delete-desktop

给 **DSH 官方桌面版 0.3.0（Windows）** 的会话右键菜单补一个「删除会话」。

这是 [Supreshone/dsh-session-delete](https://github.com/Supreshone/dsh-session-delete) 的桌面版移植。原补丁面向 0.2.2-rc.5 macOS 命令行/web 版；桌面版 0.3.0 架构变了不少（双层控制器、v4 zstd 会话存储、UI 模块别名），照原思路重写了一遍，发出来给用桌面版的人。你在别的版本上试过、或者有更好的做法，欢迎 issue 和 PR。

同样没有冒犯官方的意思——删除会话官方一直没做，大概是驻留实体的卸载成本问题。哪天官方出了，这个补丁就退役。

## 先说清楚

- 实测环境：`@deepseek-ai/dsh-desktop` **0.3.0-rc.3**，Windows 11 x64。其他小版本打不上时 `apply.sh` 会报错退出并回滚，不会留一半。
- 需要 **Git Bash**（要用里面的 `patch`；Git for Windows 自带）。
- 非官方补丁，直接改安装目录下的文件。DSH 升级会把补丁覆盖掉，升级后重跑一次 `apply.sh`。
- **删除是真删，没有回收站。想清楚再点。**

## 怎么用

clone 或者下 zip，DSH 完全退出（托盘右键退出），然后在 Git Bash 里：

```bash
bash apply.sh
```

脚本会自动探测常见安装位置（`C:\Program Files`、`D:\Programs`、 `%LOCALAPPDATA%\Programs` 下的 `DeepSeek Harness`），找不到就手动传：

```bash
bash apply.sh <你的 DeepSeek Harness 安装目录>
```

每个文件先备份成 `.orig-<时间戳>`，任一补丁不匹配立即整体回滚；打完做 `node --check` 语法校验。装完重启 DSH，侧边栏任意会话右键，红色「删除会话」。

## 不想要了

```bash
bash restore.sh
```

用最近的备份字节级还原，重启 DSH 生效。

## 功能细节

- 删除顺序：归档封印（停运行、堵后续模型步骤）→ 等 agent 停止（超时判失败回滚）→ 物理删会话目录 + projcache → 清工作区记账 → 广播 removed 事件；失败自动回滚（含置顶状态恢复），审计写在 `~/.dsh/storages/session-delete/audit.jsonl`
- 路径防护：只允许删会话根目录之内的目录，Windows 大小写不敏感已处理
- 删正在看的会话：先切到邻近会话再删
- 8 语言文案（zh/en/ja/es/fr/de/ru/pt），确认对话框说明不可撤销

## 已知的几个边界

- 活会话删掉后，id 在归档集合里留标记到下次重启——故意的，驻留内存的实体靠它挡写盘。**删除后到重启前，该会话不应被后台机制（auto-resume 等）唤醒**；稳妥做法是删完重启一次
- 子 agent/子 session 的记账不递归清理——**别删还带着子 agent 干活的会话**
- 开了多窗口时，另一窗可能留个死壳，刷新就好（官方 removed 事件固有行为）

## 致谢与反馈

删除流程的核心设计（archive-seal 覆盖危险窗口、失败回滚、审计留痕）沿自原仓库作者的做法。本移植版经多轮交叉审计，修掉了 Windows 大小写、回滚对称性、停止超时等一批问题，审计过程本身也是很好的学习材料。

问题反馈请开 issue。
