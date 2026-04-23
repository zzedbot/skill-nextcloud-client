#!/bin/bash
# NextCloud WebDAV 下载脚本
# 用法：./download.sh <远程文件路径> <本地目标目录> [本地文件名]

set -e

# 从环境变量读取配置（支持 OpenClaw SecretRef）
# 优先级：环境变量 > .nextcloud.conf > 报错
if [ -n "$NEXTCLOUD_USERNAME" ] && [ -n "$NEXTCLOUD_PASSWORD" ]; then
    USERNAME="$NEXTCLOUD_USERNAME"
    PASS="$NEXTCLOUD_PASSWORD"
    WEBDAV_URL="${NEXTCLOUD_WEBDAV_BASE:-https://your-nextcloud-domain.com/remote.php/dav/files/${USERNAME}/}"
elif [ -f "$(dirname "$0")/../.nextcloud.conf" ]; then
    echo "⚠️  警告：使用 .nextcloud.conf 配置文件（建议使用环境变量）"
    source "$(dirname "$0")/../.nextcloud.conf"
    USERNAME="${NEXTCLOUD_USERNAME}"
    PASS="${NEXTCLOUD_PASSWORD}"
    WEBDAV_URL="${NEXTCLOUD_WEBDAV_BASE}"
else
    echo "❌ 错误：未找到 NextCloud 配置"
    echo "请设置环境变量："
    echo "  export NEXTCLOUD_USERNAME=\"your-username\""
    echo "  export NEXTCLOUD_PASSWORD=\"your-password\""
    echo "  export NEXTCLOUD_WEBDAV_BASE=\"https://your-nextcloud-domain.com/remote.php/dav/files/{USERNAME}/\""
    echo "或创建 .nextcloud.conf 文件（参见 .nextcloud.conf.example）"
    exit 1
fi

# 验证配置是否存在
if [ -z "$USERNAME" ] || [ -z "$PASS" ]; then
    echo "❌ 错误：用户名或密码未设置"
    exit 1
fi

# 参数检查
if [ $# -lt 2 ]; then
    echo "用法：$0 <远程文件路径> <本地目标目录> [本地文件名]"
    echo ""
    echo "参数说明："
    echo "  远程文件路径 - NextCloud 中的相对路径（如：myfiles/video.mp4）"
    echo "  本地目标目录 - 下载到的本地目录"
    echo "  本地文件名   - 可选，保存的文件名（默认使用远程文件名）"
    echo ""
    echo "环境变量："
    echo "  NEXTCLOUD_WEBDAV_BASE - WebDAV 基础 URL"
    echo "  NEXTCLOUD_USERNAME    - 用户名"
    echo "  NEXTCLOUD_PASSWORD    - 密码"
    exit 1
fi

REMOTE_PATH="$1"
LOCAL_DIR="$2"
LOCAL_FILENAME="${3:-$(basename "$REMOTE_PATH")}"

# 构建远程文件 URL
REMOTE_URL="${WEBDAV_URL}${REMOTE_PATH}"

# 创建本地目录（如果不存在）
if [ ! -d "$LOCAL_DIR" ]; then
    echo "📁 创建目录：$LOCAL_DIR"
    mkdir -p "$LOCAL_DIR"
fi

# 本地文件完整路径
LOCAL_FILE="${LOCAL_DIR}/${LOCAL_FILENAME}"

# 检查本地文件是否已存在
if [ -f "$LOCAL_FILE" ]; then
    echo "⚠️  警告：本地文件已存在：$LOCAL_FILE"
    echo ""
    echo "📋 请选择："
    echo "  1. 覆盖现有文件"
    echo "  2. 使用新文件名"
    echo "  3. 取消下载"
    echo ""
    # 自动选择覆盖（可以通过参数控制）
    echo "自动选择：覆盖现有文件"
fi

echo "📥 准备下载："
echo "  远程：$REMOTE_URL"
echo "  本地：$LOCAL_FILE"
echo ""

# 先获取远程文件信息
echo "🔍 检查远程文件..."
REMOTE_INFO=$(curl -s -X PROPFIND -u "$USERNAME:$PASS" "$REMOTE_URL" -H "Depth: 0" -H "Content-Type: application/xml" --data '<?xml version="1.0"?>
<d:propfind xmlns:d="DAV:">
  <d:prop>
    <d:getcontentlength/>
    <d:getlastmodified/>
    <d:getcontenttype/>
  </d:prop>
</d:propfind>')

# 检查文件是否存在
if echo "$REMOTE_INFO" | grep -q "404 Not Found\|HTTP/1.1 404"; then
    echo "❌ 错误：远程文件不存在：$REMOTE_PATH"
    exit 1
fi

# 提取文件大小
REMOTE_SIZE=$(echo "$REMOTE_INFO" | grep -oP '(?<=<d:getcontentlength>)[0-9]+' | head -1)

if [ -n "$REMOTE_SIZE" ]; then
    SIZE_HUMAN=$(numfmt --to=iec-i --suffix=B "$REMOTE_SIZE" 2>/dev/null || echo "$REMOTE_SIZE bytes")
    echo "📦 文件大小：$SIZE_HUMAN"
else
    echo "📦 文件大小：未知"
fi

# 提取最后修改时间
LAST_MODIFIED=$(echo "$REMOTE_INFO" | grep -oP '(?<=<d:getlastmodified>)[^<]+' | head -1)
if [ -n "$LAST_MODIFIED" ]; then
    echo "📅 最后修改：$LAST_MODIFIED"
fi

echo ""
echo "📥 开始下载..."
echo ""

# 执行下载
HTTP_CODE=$(curl -s -w "%{http_code}" -o "$LOCAL_FILE" \
  -u "$USERNAME:$PASS" \
  "$REMOTE_URL" \
  --create-dirs)

# 检查结果
if [[ "$HTTP_CODE" =~ ^2[0-9][0-9]$ ]]; then
    echo "✅ 下载成功！"
    echo "HTTP 状态码：$HTTP_CODE"
    echo "保存位置：$LOCAL_FILE"
    
    # 验证文件大小
    if [ -n "$REMOTE_SIZE" ]; then
        LOCAL_SIZE=$(stat -c%s "$LOCAL_FILE" 2>/dev/null || stat -f%z "$LOCAL_FILE" 2>/dev/null)
        LOCAL_SIZE_HUMAN=$(numfmt --to=iec-i --suffix=B "$LOCAL_SIZE" 2>/dev/null || echo "$LOCAL_SIZE bytes")
        echo "本地大小：$LOCAL_SIZE_HUMAN"
        
        if [ "$REMOTE_SIZE" == "$LOCAL_SIZE" ]; then
            echo "✅ 文件大小验证通过"
        else
            echo "⚠️  警告：文件大小不匹配（远程：$REMOTE_SIZE, 本地：$LOCAL_SIZE）"
        fi
    fi
    
    exit 0
else
    echo "❌ 下载失败！"
    echo "HTTP 状态码：$HTTP_CODE"
    
    # 清理失败的文件
    if [ -f "$LOCAL_FILE" ]; then
        rm -f "$LOCAL_FILE"
    fi
    
    exit 1
fi
