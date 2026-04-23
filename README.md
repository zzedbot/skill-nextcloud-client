---
name: nextcloud-client
description: 通过 WebDAV 协议上传/下载文件到 NextCloud 的通用客户端技能。当用户提到上传、下载、备份、同步、归档、获取、读取、传输文件到 NextCloud、云存储、WebDAV、网盘、云盘时使用。支持目录验证、大小写检测、文件存在性检查。即使用户只说"传到云端"、"从云盘获取"、"归档到 NextCloud"、"从\\Nextcloud\xxx\xx 目录读取/下载"、"上传到：\\Nextcloud\xxxx 目录"也要触发。支持完整路径表述（如/Nextcloud/目录/文件）。
---

# NextCloud Client Skill

通过 WebDAV 协议上传/下载文件到 NextCloud 的通用客户端技能，包含目录验证和确认机制。

**技能名称**: `nextcloud-client`

## 快速开始

### 1. 配置

#### 方式一:环境变量(推荐,支持 OpenClaw SecretRef)

在 `~/.openclaw/.env` 或系统环境中设置:

```bash
export NEXTCLOUD_USERNAME="your-username"
export NEXTCLOUD_PASSWORD="your-password"
export NEXTCLOUD_WEBDAV_BASE="https://your-nextcloud-domain.com/remote.php/dav/files/{USERNAME}/"
```

**OpenClaw SecretRef 配置**(在 `~/.openclaw/openclaw.json` 中):

```json5
{
  "secrets": {
    "providers": {
      "default": { "source": "env" }
    }
  },
  "skills": {
    "entries": {
      "nextcloud-client": {
        "credentials": {
          "username": { "source": "env", "provider": "default", "id": "NEXTCLOUD_USERNAME" },
          "password": { "source": "env", "provider": "default", "id": "NEXTCLOUD_PASSWORD" },
          "webdavUrl": { "source": "env", "provider": "default", "id": "NEXTCLOUD_WEBDAV_BASE" }
        }
      }
    }
  }
}
```

#### 方式二:配置文件(传统方式,向后兼容)

```bash
cd /path/to/skills/nextcloud-client
cp .nextcloud.conf.example .nextcloud.conf
# 编辑 .nextcloud.conf 填入你的 NextCloud 凭据
```

⚠️ **注意**:不要将 `.nextcloud.conf` 提交到 Git(已加入 `.gitignore`)

### 2. 使用方式

#### 方式 A:通过 OpenClaw 技能调用

```
用户:帮我把这个文件上传到 NextCloud 的 BotShare 目录
文件:/path/to/file.mp4
```

技能会自动:
1. 验证文件存在
2. 获取远程目录列表
3. 比对目录名(检测大小写差异)
4. 向用户确认(如有差异)
5. 执行上传
6. 汇报结果

#### 方式 B:直接使用脚本

```bash
# 环境变量已自动读取,无需 source 配置文件

# 列出目录
./scripts/list-directories.sh

# 上传文件
./scripts/upload.sh /path/to/file.mp4 your-directory file.mp4

# 下载文件
./scripts/download.sh your-directory/file.mp4 /local/path/ [local-filename.mp4]
```

### 3. 配置优先级

1. **环境变量**(推荐,支持 SecretRef)
2. **.nextcloud.conf 文件**(传统方式,向后兼容)
3. **报错**(如果两种方式都未配置)

## 功能特性

### ✅ 目录验证

上传前自动获取远程目录列表,检测:
- **大小写不匹配**:用户说 `MyFiles` → 实际 `myfiles`
- **相似名称**:多个相似目录时列出选项
- **目录不存在**:询问是否创建或选择其他

### ✅ 文件下载

- 验证远程文件存在
- 检查本地文件是否已存在(提示覆盖确认)
- 自动创建本地目录
- 下载后验证文件完整性(大小比对)

### ✅ 确认机制

发现差异时暂停并询问用户:

```
📁 目录确认

您指定的目录:MyFiles
实际存在的目录:myfiles

差异:大小写不匹配

请确认:
1. 上传到 myfiles ✅
2. 选择其他目录:Documents, Photos
3. 创建新目录 MyFiles
```

### ✅ 上传验证

- 检查文件存在性
- 显示文件大小和进度
- 验证上传结果(HTTP 状态码)
- 返回文件 ID 和 ETag

## 示例场景

### 场景 1:标准上传
```bash
# 用户输入
"上传 /home/video.mp4 到 MyFiles 目录"

# 技能执行
1. ✅ 文件存在
2. 📁 获取目录:myfiles, Documents, Photos
3. ⚠️ 大小写差异:MyFiles → myfiles
4. 📋 用户确认 → ✅ 确认
5. 📤 上传中...
6. ✅ 上传成功!
```

### 场景 2:目录不存在
```bash
# 用户输入
"上传到 Projects 目录"

# 技能执行
1. 📁 获取目录:myfiles, Documents, Photos
2. ❌ Projects 不存在
3. 📋 询问:创建新目录或选择现有目录
```

### 场景 3:多个相似目录
```bash
# 用户输入
"上传到 work 目录"

# 技能执行
1. 📁 获取目录:Work, work-2024, work-archive
2. ⚠️ 多个相似目录
3. 📋 列出选项让用户选择
```

### 场景 4:下载文件
```bash
# 用户输入
"从 NextCloud 下载 myfiles/report.pdf 到 /home/downloads/"

# 技能执行
1. 🔍 验证远程文件存在
2. 📦 获取文件信息:2.5MB
3. ✅ 本地文件不存在
4. 📥 开始下载
5. ✅ 验证文件大小
6. 📋 汇报成功
```

### 场景 5:下载已存在的文件
```bash
# 用户输入
"下载 myfiles/data.xlsx"

# 技能执行
1. 🔍 验证远程文件存在
2. ⚠️ 本地文件已存在
3. 📋 询问是否覆盖
4. 用户确认
5. 📥 下载并验证
```

## 脚本说明

所有脚本自动从环境变量读取配置:

```bash
NEXTCLOUD_USERNAME    # 用户名
NEXTCLOUD_PASSWORD    # 密码
NEXTCLOUD_WEBDAV_BASE # WebDAV 基础 URL
```

### list-directories.sh

列出 NextCloud 根目录下的所有目录和配额信息。

```bash
./scripts/list-directories.sh [--json]
```

输出示例:
```
✅ 可用目录:
  📂 myfiles/
  📂 Documents/
  📂 Photos/

📊 已用空间:357.2 MiB
📊 剩余空间:无限制
```

### upload.sh

上传文件到指定目录。

```bash
./scripts/upload.sh <文件路径> <目标目录> [文件名]
```

参数:
- `文件路径`:本地文件的绝对或相对路径
- `目标目录`:NextCloud 目录名
- `文件名`:可选,上传后的文件名(默认使用原文件名)

**技能**: `nextcloud-client`

### download.sh

下载文件到本地指定目录。

```bash
./scripts/download.sh <远程文件路径> <本地目标目录> [本地文件名]
```

参数:
- `远程文件路径`:NextCloud 中的相对路径(如 `myfiles/file.mp4`)
- `本地目标目录`:下载到的本地目录
- `本地文件名`:可选,保存的文件名(默认使用远程文件名)

**技能**: `nextcloud-client`

功能:
- ✅ 验证远程文件存在
- ✅ 检查本地文件是否已存在(提示覆盖)
- ✅ 自动创建本地目录
- ✅ 下载后验证文件完整性

## 故障排除

### 认证失败
```
❌ 错误:认证失败,请检查用户名和密码
```
**解决**:检查环境变量 `NEXTCLOUD_USERNAME` 和 `NEXTCLOUD_PASSWORD` 是否正确。某些 NextCloud 实例需要使用"应用密码"而非登录密码。

### 配置未找到
```
❌ 错误:未找到 NextCloud 配置
```
**解决**:设置环境变量或创建 `.nextcloud.conf` 文件:
```bash
export NEXTCLOUD_USERNAME="your-username"
export NEXTCLOUD_PASSWORD="your-password"
export NEXTCLOUD_WEBDAV_BASE="https://your-nextcloud-domain.com/remote.php/dav/files/{USERNAME}/"
```

### 目录不存在
```
❌ 错误:目标目录不存在
```
**解决**:使用 `list-directories.sh` 查看可用目录,或确认是否需要创建新目录。

### 上传超时
```
❌ 上传失败:Connection timeout
```
**解决**:大文件上传需要更长的超时时间。设置 `NEXTCLOUD_TIMEOUT=600`(10 分钟)。

### 文件大小限制
某些 NextCloud 实例有上传大小限制(如 512MB)。检查服务器配置或联系管理员。

## 安全注意事项

- ⚠️ **使用环境变量**(推荐):支持 OpenClaw SecretRef,配置不落地
- ⚠️ **不要提交 `.nextcloud.conf` 到 Git**(已加入 `.gitignore`)
- ⚠️ 使用应用密码而非登录密码(如果支持)
- ⚠️ 确保 WebDAV 地址使用 HTTPS

## 文件结构

```
nextcloud-upload/
├── SKILL.md                  # 技能定义
├── README.md                 # 使用说明
├── TEST_RESULTS.md           # 测试结果
├── .nextcloud.conf.example   # 配置模板
├── .gitignore               # Git 忽略规则
├── scripts/
│   ├── upload.sh            # 上传脚本
│   ├── download.sh          # 下载脚本
│   └── list-directories.sh  # 目录列表脚本
└── evals/                   # 测试用例(可选)
    └── evals.json
```

## 开发计划

- [ ] 支持断点续传(大文件分块上传/下载)
- [ ] 支持上传整个目录
- [ ] 支持文件重命名/移动/删除
- [ ] 支持共享链接生成
- [ ] 支持增量同步(比对时间戳)

## 许可证

MIT
