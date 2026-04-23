#!/bin/bash
# NextCloud 目录列表获取脚本
# 用法：./list-directories.sh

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

echo "📁 获取 NextCloud 目录列表..."
echo "WebDAV 地址：$WEBDAV_URL"
echo ""

# 发送 PROPFIND 请求
RESPONSE=$(curl -s -X PROPFIND -u "$USERNAME:$PASS" "$WEBDAV_URL" -H "Depth: 1")

if [ $? -ne 0 ]; then
    echo "❌ 错误：无法连接到 NextCloud 服务器"
    exit 1
fi

# 检查是否认证成功
if echo "$RESPONSE" | grep -q "NotAuthenticated\|401"; then
    echo "❌ 错误：认证失败，请检查用户名和密码"
    exit 1
fi

# 解析 XML 提取目录名称
echo "✅ 可用目录："
echo ""

# 提取所有目录路径并格式化
DIRECTORIES=$(echo "$RESPONSE" | grep -oP '<d:href>[^<]+</d:href>' | \
  sed 's|<d:href>||g; s|</d:href>||g' | \
  grep -v '/remote\.php/dav/files/[^/]*/$' | \
  sed 's|.*/remote\.php/dav/files/[^/]*/||' | \
  grep -v '^$' | \
  sort -u)

if [ -z "$DIRECTORIES" ]; then
    echo "  （根目录，无子目录）"
else
    echo "$DIRECTORIES" | while read -r dir; do
        echo "  📂 $dir"
    done
fi

echo ""

# 获取配额信息
QUOTA_USED=$(echo "$RESPONSE" | grep -oP '(?<=<d:quota-used-bytes>)[0-9]+' | head -1)
QUOTA_AVAILABLE=$(echo "$RESPONSE" | grep -oP '(?<=<d:quota-available-bytes>)-?[0-9]+' | head -1)

if [ -n "$QUOTA_USED" ]; then
    USED_HUMAN=$(numfmt --to=iec-i --suffix=B "$QUOTA_USED" 2>/dev/null || echo "$QUOTA_USED bytes")
    echo "📊 已用空间：$USED_HUMAN"
    
    if [ "$QUOTA_AVAILABLE" != "-3" ] && [ -n "$QUOTA_AVAILABLE" ] && [ "$QUOTA_AVAILABLE" -gt 0 ] 2>/dev/null; then
        AVAIL_HUMAN=$(numfmt --to=iec-i --suffix=B "$QUOTA_AVAILABLE" 2>/dev/null || echo "$QUOTA_AVAILABLE bytes")
        echo "📊 剩余空间：$AVAIL_HUMAN"
    else
        echo "📊 剩余空间：无限制"
    fi
fi

echo ""

# 输出为 JSON 格式（供程序使用）
if [ "$1" == "--json" ]; then
    echo "{"
    echo "  \"directories\": ["
    echo "$DIRECTORIES" | awk 'NF {printf "    \"%s\"%s\n", $0, (NR==length ? "" : ",")}'
    echo "  ],"
    echo "  \"quota_used_bytes\": $QUOTA_USED,"
    echo "  \"quota_available_bytes\": $QUOTA_AVAILABLE"
    echo "}"
fi
