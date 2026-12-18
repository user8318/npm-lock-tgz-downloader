# npm-lock-tgz-downloader

一个用于根据 `package-lock.json` 批量下载 npm TGZ 包的 Windows PowerShell 脚本。适用于依赖包归档、离线缓存和迁移 npm 项目依赖等场景。

## 功能特性

- 读取 `package-lock.json` 中 `packages` 字段的 `resolved` 下载地址。
- 支持 `lockfileVersion` 2 和 3。
- 自动去除重复下载地址。
- 下载文件统一保存到脚本所在目录下的 `tgz-packages` 文件夹。
- 自动跳过已存在且非空的文件，方便中断后继续下载。
- 每个包最多尝试下载 3 次，失败重试前等待 2 秒。
- 下载完成后显示新下载、跳过和失败的数量，并列出失败地址。
- 出错或处理完成后暂停窗口，便于查看结果。

## 环境要求

- Windows
- Windows PowerShell 5.1 或 PowerShell 7+
- 可以访问锁文件中 `resolved` 地址的网络环境

## 使用方法

### 方法一：双击启动器

推荐直接双击 `download-tgz.cmd`。启动器仅在当前 PowerShell 进程中使用 `Bypass` 执行策略，不会修改系统的执行策略设置。

根据提示输入 `package-lock.json` 的完整路径，然后按 Enter：

```text
请输入 package-lock.json 的文件路径: D:\my-project\package-lock.json
```

路径两端的单引号或双引号会被自动去除。

### 方法二：通过 PowerShell 运行

在项目目录中执行：

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ".\download-tgz.ps1"
```

也可以在系统允许运行本地 PowerShell 脚本时，右键 `download-tgz.ps1`，选择“使用 PowerShell 运行”。Windows 11 需要先选择“显示更多选项”。

## 输出目录

```text
npm-lock-tgz-downloader/
├── download-tgz.cmd
├── download-tgz.ps1
├── README.md
└── tgz-packages/
    ├── accepts-1.3.9.tgz
    └── ...
```

下载文件名取自 `resolved` URL 的最后一段。例如：

```text
https://registry.npmjs.org/accepts/-/accepts-1.3.9.tgz
```

会保存为：

```text
tgz-packages/accepts-1.3.9.tgz
```

## 运行结果

处理完成后会显示类似以下信息：

```text
处理完成：新下载 100 个，跳过 20 个，失败 0 个。
保存位置：C:\workspace\npm-lock-tgz-downloader\tgz-packages
```

退出码说明：

| 退出码 | 含义 |
| --- | --- |
| `0` | 全部下载成功、跳过已有文件，或锁文件中没有 TGZ 地址 |
| `1` | 输入或锁文件无效，或存在一个或多个下载失败 |

## 注意事项

- 锁文件必须包含 `packages` 字段；仅包含旧版 `dependencies` 结构的 `lockfileVersion` 1 文件不适用。
- 脚本只处理具有 `resolved` 地址的依赖，没有该字段的条目会被忽略。
- 已存在且大小大于 0 的文件会直接跳过，脚本不会重新校验文件内容或完整性。
- 私有 npm 仓库的地址需要当前网络环境无需额外身份验证即可访问。
