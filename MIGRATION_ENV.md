# 环境变量迁移记录

## 整改日期
2026-04-23

## 整改目标
将 NextCloud 配置从 `.nextcloud.conf` 文件迁移到环境变量方式，支持 OpenClaw SecretRef 密钥管理机制。

## 整改内容

### 1. 脚本修改

#### upload.sh
- ✅ 添加环境变量优先级读取逻辑
- ✅ 保留 `.nextcloud.conf` 向后兼容支持
- ✅ 添加配置验证和错误提示
- ✅ 变量名统一：`PASSWORD` → `PASS`，`WEBDAV_BASE` → `WEBDAV_URL`

#### download.sh
- ✅ 添加环境变量优先级读取逻辑
- ✅ 保留 `.nextcloud.conf` 向后兼容支持
- ✅ 添加配置验证和错误提示
- ✅ 变量名统一：`PASSWORD` → `PASS`，`WEBDAV_BASE` → `WEBDAV_URL`

#### list-directories.sh
- ✅ 添加环境变量优先级读取逻辑
- ✅ 保留 `.nextcloud.conf` 向后兼容支持
- ✅ 添加配置验证和错误提示
- ✅ 变量名统一：`PASSWORD` → `PASS`，`WEBDAV_BASE` → `WEBDAV_URL`

### 2. 文档更新

#### SKILL.md
- ✅ 添加"配置信息"章节，说明环境变量和 SecretRef 配置方式
- ✅ 添加"安全注意事项"章节
- ✅ 更新"脚本参考"章节，明确环境变量依赖
- ✅ 更新配置优先级说明

#### README.md
- ✅ 更新"快速开始"章节，推荐环境变量方式
- ✅ 添加 OpenClaw SecretRef 配置示例
- ✅ 更新"脚本说明"章节
- ✅ 更新"故障排除"章节
- ✅ 更新"安全注意事项"章节

#### .nextcloud.conf.example
- ✅ 添加环境变量配置说明
- ✅ 添加 OpenClaw SecretRef 配置示例
- ✅ 标注传统配置文件方式

#### TOOLS.md
- ✅ 移除明文密码
- ✅ 添加环境变量配置示例
- ✅ 添加 OpenClaw SecretRef 配置示例
- ✅ 添加安全提示

### 3. 配置优先级

```
1. 环境变量（推荐，支持 SecretRef）
   ↓
2. .nextcloud.conf 文件（传统方式，向后兼容）
   ↓
3. 报错（如果两种方式都未配置）
```

## 环境变量说明

```bash
NEXTCLOUD_USERNAME    # 用户名
NEXTCLOUD_PASSWORD    # 密码
NEXTCLOUD_WEBDAV_BASE # WebDAV 基础 URL
```

## OpenClaw SecretRef 配置

在 `~/.openclaw/openclaw.json` 中配置：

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

## 测试验证

```bash
# 设置环境变量（使用真实值替换占位符）
export NEXTCLOUD_USERNAME="your-username"
export NEXTCLOUD_PASSWORD="your-password"
export NEXTCLOUD_WEBDAV_BASE="https://your-nextcloud-domain.com/remote.php/dav/files/{USERNAME}/"

# 测试目录列表
./scripts/list-directories.sh

# 预期输出：
# ✅ 可用目录：
#   📂 botshare/
#   📂 Notes/
#   📂 Talk/
#   ...
```

## 安全改进

1. **配置不落地**：环境变量方式下，密码不存储在文件中
2. **支持 SecretRef**：可对接 1Password、HashiCorp Vault 等密钥管理工具
3. **审计友好**：支持 `openclaw secrets audit` 命令检查配置
4. **向后兼容**：保留 `.nextcloud.conf` 支持，不影响现有用户

## 后续建议

1. 在 `~/.openclaw/.env` 中设置环境变量（已存在）
2. 考虑在 `~/.openclaw/openclaw.json` 中配置 SecretRef（可选）
3. 定期轮换密码并通过 `openclaw secrets reload` 刷新
4. 生产环境考虑使用 SecretRef + exec 源对接密钥管理工具

## 参考文档

- OpenClaw Secrets Management: https://docs.openclaw.ai/gateway/secrets
- OpenClaw Configuration: https://docs.openclaw.ai/gateway/configuration
