#!/bin/sh
# Mục 4.1.2 – chạy trang tĩnh bằng image nginx có sẵn.
# Chạy lại nhiều lần không lỗi: xoá container cũ cùng tên trước khi tạo mới.
set -e

SITE_DIR="$(cd "$(dirname "$0")" && pwd)/site"

docker rm -f web-static >/dev/null 2>&1 || true

docker run -d \
  --name web-static \
  -p 8084:80 \
  -v "$SITE_DIR:/usr/share/nginx/html:ro" \
  --restart on-failure:3 \
  nginx:1.27-alpine
