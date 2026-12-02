#!/bin/sh
# Mục 4.1.3 – chạy PostgreSQL bằng image có sẵn.
# Chạy lại nhiều lần không lỗi: xoá container cũ cùng tên (volume giữ nguyên)
# rồi chờ CSDL sẵn sàng trước khi kết thúc, để lần chạy sau không cắt ngang
# quá trình initdb của lần trước.
set -e

docker rm -f pg-tim-kiem >/dev/null 2>&1 || true

docker run -d \
  --name pg-tim-kiem \
  -p 5436:5432 \
  -e POSTGRES_DB=timkiem \
  -e POSTGRES_USER=tk \
  -e POSTGRES_PASSWORD=tk2026 \
  -v pgdata-tk:/var/lib/postgresql/data \
  --restart unless-stopped \
  --memory 256m \
  postgres:16-alpine

i=0
until docker exec pg-tim-kiem pg_isready -U tk -d timkiem >/dev/null 2>&1; do
  i=$((i + 1))
  if [ "$i" -ge 60 ]; then
    echo "PostgreSQL không sẵn sàng sau 60 giây" >&2
    docker logs pg-tim-kiem --tail 20 >&2 || true
    exit 1
  fi
  sleep 1
done

echo "PostgreSQL sẵn sàng ở cổng 5436 (CSDL timkiem, user tk)"
