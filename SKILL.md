---
name: nextcloud-client
description: 通过 WebDAV 协议上传/下载文件到 NextCloud 的通用客户端技能。当用户提到上传、下载、备份、同步、归档、获取、读取、传输文件到 NextCloud、云存储、WebDAV、网盘、云盘时使用。支持目录验证、大小写检测、文件存在性检查。即使用户只说"传到云端"、"从云盘获取"、"归档到 NextCloud"、"从\\Nextcloud\xxx\xx 目录读取/下载"、"上传到：\\Nextcloud\xxxx 目录"也要触发。支持完整路径表述（如/Nextcloud/目录/文件）。
---

# NextCloud Client Skill

一个用于通过 WebDAV 协议上传/下载文件到 NextCloud 的通用客户端技能。

## 触发时机

**上传场景** - 当用户想要：
- 上传文件到 NextCloud
- 将文件同步到云存储
- 备份文件到 NextCloud 服务器
- 通过 WebDAV 传输文件

**下载场景** - 当用户想要：
- 从 NextCloud 下载文件
- 获取云存储中的文件
- 同步 NextCloud 文件到本地
- 备份 NextCloud 文件到本地

## 配置信息

### 推荐方式：环境变量（支持 OpenClaw SecretRef）

技能通过环境变量读取 NextCloud 配置，支持 OpenClaw 的 SecretRef 密钥管理机制：

```bash
# 在 ~/.openclaw/.env 或系统环境中设置：
export NEXTCLOUD_USERNAME="your-username"
export NEXTCLOUD_PASSWORD="your-password"
export NEXTCLOUD_WEBDAV_BASE="https://your-nextcloud-domain.com/remote.php/dav/files/{USERNAME}/"
```

**OpenClaw SecretRef 配置**（在 `~/.openclaw/openclaw.json` 中）：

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

### 传统方式：配置文件（向后兼容）

复制 `.nextcloud.conf.example` 为 `.nextcloud.conf` 并填入真实配置：

```bash
cp .nextcloud.conf.example .nextcloud.conf
# 编辑 .nextcloud.conf 填入真实凭据
```

⚠️ **注意**：不要将 `.nextcloud.conf` 提交到 Git（已加入 `.gitignore`）

### 配置优先级

1. **环境变量**（推荐，支持 SecretRef）
2. **.nextcloud.conf 文件**（传统方式，向后兼容）
3. **报错**（如果两种方式都未配置）

## 工作流程

### 📤 上传工作流程

#### 1. 提取上传信息

从用户消息中提取：
- **文件路径**：本地文件的绝对路径或相对路径
- **目标目录**：用户指定的 NextCloud 目录名（如 `BotShare`、`Documents` 等）
- **文件名**：可选，用户指定新文件名，否则使用原文件名

### 2. 验证文件存在

```bash
ls -la "{文件路径}"
```

如果文件不存在，向用户确认正确的文件路径。

### 3. 获取远程目录列表

使用 WebDAV PROPFIND 请求列出用户根目录下的所有目录：

```bash
curl -X PROPFIND -u "{username}:{password}" "{webdav_base_url}" -H "Depth: 1"
```

解析返回的 XML，提取所有可用的目录名称。

### 4. 目录匹配与确认（关键步骤！）

**比较用户指定的目录名与实际存在的目录：**

- **完全匹配**：直接继续上传
- **大小写不匹配**（如用户说 `MyFiles` 但实际是 `myfiles`）：
  - ⚠️ **必须向用户确认**：`"检测到目录名大小写差异：您说的是 '{用户输入}'，但实际目录是 '{实际目录}'。是否上传到 '{实际目录}'？"`
- **部分匹配**（相似名称）：
  - 列出所有相似目录供用户选择
- **无匹配**：
  - 询问用户是否要创建新目录，或选择现有目录

**确认模板：**
```
📁 目录确认

您指定的目录：{用户输入}
实际存在的目录：{实际目录}

差异：大小写不匹配 / 名称相似 / 目录不存在

请确认：
1. 上传到 {实际目录} ✅
2. 选择其他目录：{目录列表}
3. 创建新目录 {用户输入}
```

### 5. 执行上传

用户确认后，使用 curl 上传：

```bash
curl -T "{文件路径}" -u "{username}:{password}" "{webdav_base_url}{目标目录}/{文件名}" -v
```

### 6. 验证上传结果

检查响应：
- **成功**：返回 `201 Created` 或 `204 No Content`，包含 `OC-FileId` 和 `ETag`
- **失败**：返回错误信息（认证失败、空间不足、权限不足等）

### 7. 汇报结果

成功时输出：
```
✅ 上传成功！

文件：{文件名}
大小：{文件大小}
位置：{目标目录}
耗时：{上传时间}
文件 ID: {OC-FileId}
```

失败时输出具体错误原因和解决建议。

---

### 📥 下载工作流程

#### 1. 提取下载信息

从用户消息中提取：
- **远程文件路径**：NextCloud 中的相对路径（如 `myfiles/video.mp4`）
- **本地目标目录**：下载到的本地目录
- **本地文件名**：可选，保存的文件名（默认使用远程文件名）

#### 2. 验证远程文件存在

使用 WebDAV PROPFIND 请求检查远程文件：

```bash
curl -X PROPFIND -u "{username}:{password}" "{webdav_base_url}{远程路径}" \
  -H "Depth: 0" \
  -H "Content-Type: application/xml" \
  --data '<?xml version="1.0"?><d:propfind xmlns:d="DAV:"><d:prop><d:getcontentlength/></d:prop></d:propfind>'
```

- **文件存在**：返回文件大小和元数据
- **文件不存在**：返回 404 错误，向用户报告

#### 3. 检查本地文件

```bash
ls -la "{本地目标目录}/{文件名}"
```

- **文件已存在**：向用户确认是否覆盖
- **文件不存在**：继续下载

#### 4. 执行下载

用户确认（如需）后，使用 curl 下载：

```bash
curl -o "{本地路径}" -u "{username}:{password}" "{webdav_base_url}{远程路径}"
```

#### 5. 验证下载结果

- **文件大小比对**：远程大小 vs 本地大小
- **成功**：返回保存位置、文件大小、最后修改时间
- **失败**：返回错误信息（认证失败、文件不存在、磁盘空间不足等）

#### 6. 汇报结果

成功时输出：
```
✅ 下载成功！

文件：{文件名}
大小：{文件大小}
位置：{本地路径}
最后修改：{最后修改时间}
```

失败时输出具体错误原因和解决建议。

---

## 注意事项

### 安全注意事项

1. **使用环境变量**（推荐）：支持 OpenClaw SecretRef，配置不落地
2. **不要提交敏感配置**：`.nextcloud.conf` 已加入 `.gitignore`
3. **使用应用密码**：如果 NextCloud 支持，使用应用密码而非登录密码
4. **HTTPS 连接**：确保 WebDAV 地址使用 HTTPS 协议

### 上传注意事项

1. **目录名大小写敏感**：NextCloud 目录名区分大小写，必须验证
2. **大文件上传**：超过 100MB 的文件可能需要更长的超时时间
3. **认证失败**：检查凭据是否正确，或是否需要交互式登录
4. **空间配额**：上传前可检查剩余空间（从 PROPFIND 响应的 `quota-available-bytes` 获取）

### 下载注意事项

1. **文件覆盖**：本地文件已存在时会提示确认
2. **完整性验证**：下载后自动比对文件大小
3. **目录创建**：本地目标目录不存在时自动创建
4. **大文件下载**：建议显示进度（可使用 `--progress-bar` 参数）

## 示例

### 示例 1：标准上传
```
用户：帮我把这个视频上传到 NextCloud 的 BotShare 目录：/home/user/video.mp4

技能执行：
1. 验证文件 /home/user/video.mp4 存在 ✅
2. 获取目录列表：Notes, Talk, myfiles, Documents
3. 检测到大小写差异：用户说 "MyFiles" → 实际 "myfiles"
4. 向用户确认 → 用户确认
5. 上传到 myfiles/video.mp4
6. 汇报成功
```

### 示例 2：目录不存在
```
用户：上传文件到 Projects 目录

技能执行：
1. 获取目录列表：Notes, Talk, myfiles, Documents
2. Projects 目录不存在
3. 询问用户：是否创建新目录，或选择现有目录
```

### 示例 3：多个相似目录
```
用户：上传到 work 目录

技能执行：
1. 获取目录列表：Work, work-2024, work-archive, Documents
2. 发现多个相似目录
3. 列出选项让用户选择
```

### 示例 4：下载文件
```
用户：从 NextCloud 下载 myfiles/report.pdf 到 /home/downloads/

技能执行：
1. 验证远程文件 myfiles/report.pdf 存在 ✅
2. 获取文件信息：大小 2.5MB，最后修改 2026-03-18
3. 检查本地 /home/downloads/report.pdf 不存在 ✅
4. 开始下载...
5. 验证文件大小 ✅
6. 汇报成功
```

### 示例 5：下载已存在的文件
```
用户：下载 myfiles/data.xlsx

技能执行：
1. 验证远程文件存在 ✅
2. 检测到本地文件已存在：./data.xlsx
3. ⚠️ 询问用户：是否覆盖？
4. 用户确认覆盖
5. 下载并验证
6. 汇报成功
```

## 脚本参考

技能名称：`nextcloud-client`

### 环境变量说明

所有脚本自动从以下环境变量读取配置：

```bash
NEXTCLOUD_USERNAME    # 用户名
NEXTCLOUD_PASSWORD    # 密码
NEXTCLOUD_WEBDAV_BASE # WebDAV 基础 URL
```

### 获取目录列表脚本
```bash
#!/bin/bash
# 列出 NextCloud 根目录下的所有目录
# 依赖环境变量：NEXTCLOUD_USERNAME, NEXTCLOUD_PASSWORD, NEXTCLOUD_WEBDAV_BASE
curl -s -X PROPFIND -u "$NEXTCLOUD_USERNAME:$NEXTCLOUD_PASSWORD" "$NEXTCLOUD_WEBDAV_BASE" -H "Depth: 1" | \
  grep -oP '(?<=<d:href>)/remote\.php/dav/files/[^/]+/[^/]+/' | \
  sed 's|.*/||' | sort -u
```

### 上传脚本
```bash
#!/bin/bash
# 上传文件到 NextCloud
# 用法：./upload.sh <文件路径> <目标目录> [文件名]
# 依赖环境变量：NEXTCLOUD_USERNAME, NEXTCLOUD_PASSWORD, NEXTCLOUD_WEBDAV_BASE
curl -T "$FILE_PATH" \
  -u "$NEXTCLOUD_USERNAME:$NEXTCLOUD_PASSWORD" \
  "${NEXTCLOUD_WEBDAV_BASE}${TARGET_DIR}/${FILENAME}" \
  -H "Expect:"
```

### 下载脚本
```bash
#!/bin/bash
# 下载文件从 NextCloud
# 用法：./download.sh <远程文件路径> <本地目标目录> [本地文件名]
# 依赖环境变量：NEXTCLOUD_USERNAME, NEXTCLOUD_PASSWORD, NEXTCLOUD_WEBDAV_BASE
curl -o "$LOCAL_FILE" \
  -u "$NEXTCLOUD_USERNAME:$NEXTCLOUD_PASSWORD" \
  "${NEXTCLOUD_WEBDAV_BASE}${REMOTE_PATH}"
```

### 目录列表脚本（完整版）
```bash
#!/bin/bash
# 列出 NextCloud 根目录下的所有目录（包含配额信息）
# 用法：./list-directories.sh [--json]
# 依赖环境变量：NEXTCLOUD_USERNAME, NEXTCLOUD_PASSWORD, NEXTCLOUD_WEBDAV_BASE
curl -s -X PROPFIND -u "$NEXTCLOUD_USERNAME:$NEXTCLOUD_PASSWORD" "$NEXTCLOUD_WEBDAV_BASE" -H "Depth: 1" | \
  grep -oP '<d:href>[^<]+</d:href>' | \
  sed 's|<d:href>||g; s|</d:href>||g' | \
  grep -v '/remote\.php/dav/files/[^/]*/$' | \
  sed 's|.*/remote\.php/dav/files/[^/]*/||' | \
  sort -u
```
