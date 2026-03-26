#!/bin/bash
# NextCloud WebDAV 上传脚本
# 用法：./upload.sh <文件路径> <目标目录> <文件名>

set -e

# 从环境变量或参数读取配置
WEBDAV_BASE="${NEXTCLOUD_WEBDAV_BASE:-https://your-nextcloud-domain.com/remote.php/dav/files/{USERNAME}/}"
USERNAME="${NEXTCLOUD_USERNAME:-{USERNAME}}"
PASSWORD="${NEXTCLOUD_PASSWORD:-}"

# 参数检查
if [ $# -lt 2 ]; then
    echo "用法：$0 <文件路径> <目标目录> [文件名]"
    echo "环境变量："
    echo "  NEXTCLOUD_WEBDAV_BASE - WebDAV 基础 URL"
    echo "  NEXTCLOUD_USERNAME    - 用户名"
    echo "  NEXTCLOUD_PASSWORD    - 密码（或通过参数传递）"
    exit 1
fi

FILE_PATH="$1"
TARGET_DIR="$2"
FILENAME="${3:-$(basename "$FILE_PATH")}"

# 验证文件存在
if [ ! -f "$FILE_PATH" ]; then
    echo "❌ 错误：文件不存在：$FILE_PATH"
    exit 1
fi

# 获取文件大小
FILE_SIZE=$(stat -c%s "$FILE_PATH" 2>/dev/null || stat -f%z "$FILE_PATH" 2>/dev/null)
echo "📦 准备上传：$FILENAME ($(numfmt --to=iec-i --suffix=B $FILE_SIZE 2>/dev/null || echo "${FILE_SIZE} bytes"))"

# 构建上传 URL
UPLOAD_URL="${WEBDAV_BASE}${TARGET_DIR}/${FILENAME}"

echo "📤 上传到：$UPLOAD_URL"
echo ""

# 执行上传
RESPONSE=$(curl -s -w "\n%{http_code}" -T "$FILE_PATH" \
  -u "$USERNAME:$PASSWORD" \
  "$UPLOAD_URL" \
  -H "Expect:" \
  -v 2>&1)

# 提取 HTTP 状态码
HTTP_CODE=$(echo "$RESPONSE" | tail -n1)
RESPONSE_BODY=$(echo "$RESPONSE" | sed '$d')

# 检查结果
if [[ "$HTTP_CODE" =~ ^2[0-9][0-9]$ ]]; then
    echo "✅ 上传成功！"
    echo "HTTP 状态码：$HTTP_CODE"
    
    # 提取文件 ID（如果有）
    FILE_ID=$(echo "$RESPONSE_BODY" | grep -oP '(?<=OC-FileId: )[^\r\n]+' || echo "N/A")
    if [ "$FILE_ID" != "N/A" ]; then
        echo "文件 ID: $FILE_ID"
    fi
    
    exit 0
else
    echo "❌ 上传失败！"
    echo "HTTP 状态码：$HTTP_CODE"
    echo ""
    echo "响应内容："
    echo "$RESPONSE_BODY" | tail -20
    exit 1
fi
