# 技能重命名记录

**日期**: 2026-03-18  
**操作**: 重命名技能目录和文件

---

## 变更原因

技能从单纯的上传功能扩展为完整的上传/下载客户端，原名 `nextcloud-upload` 不再准确反映功能范围。

---

## 变更内容

### 目录重命名

```
/path/to/skills/nextcloud-upload/  →  /path/to/skills/nextcloud-client/
```

### 文件更新清单

| 文件 | 变更内容 |
|------|----------|
| `SKILL.md` | 标题从 "NextCloud Upload/Download Skill" 改为 "NextCloud Client Skill" |
| `README.md` | 更新标题、技能名称、路径引用 |
| `TEST_RESULTS.md` | 更新标题、版本信息、技能名称 |
| `evals/evals.json` | `skill_name` 从 `nextcloud-upload-download` 改为 `nextcloud-client` |
| `TOOLS.md` | 技能描述从 "NextCloud 文件上传" 改为 "NextCloud 文件上传/下载" |

---

## 新技能信息

**技能名称**: `nextcloud-client`  
**版本**: v2.0.0  
**位置**: `/path/to/skills/nextcloud-client/`

### 功能

- ✅ 上传文件到 NextCloud
- ✅ 从 NextCloud 下载文件
- ✅ 目录验证和确认机制
- ✅ 大小写不匹配检测
- ✅ 文件完整性验证（大小比对、MD5 哈希）

### 脚本

- `scripts/upload.sh` - 上传脚本
- `scripts/download.sh` - 下载脚本
- `scripts/list-directories.sh` - 目录列表脚本

### 测试用例

共 10 个测试用例：
- 上传：6 个
- 下载：4 个

**通过率**: 9/9 (100%) ✅

---

## 使用方式

### 通过 OpenClaw 调用

```
用户：帮我把这个文件上传到 NextCloud 的 BotShare 目录
文件：/path/to/file.mp4
```

```
用户：从 NextCloud 下载 myfiles/report.pdf 到 /home/downloads/
```

### 直接使用脚本

```bash
cd /path/to/skills/nextcloud-client
source .nextcloud.conf

# 上传
./scripts/upload.sh /path/to/file.mp4 myfiles file.mp4

# 下载
./scripts/download.sh myfiles/file.mp4 /local/path/
```

---

## 后续步骤

- [ ] 推送到 GitHub：`zzedbot/skill-nextcloud-client`
- [ ] 更新技能仓库名称（如已推送）
- [ ] 通知用户技能已更名

---

*重命名完成时间：2026-03-18 10:25*
