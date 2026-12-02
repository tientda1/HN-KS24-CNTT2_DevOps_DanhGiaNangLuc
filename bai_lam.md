# Bài làm DevOps – ShopLite

Họ tên: Tống Đức Anh Tiến
Mã sinh viên: (điền)
Lớp: HN-KS24-CNTT2
Repository: https://github.com/tientda1/HN-KS24-CNTT2_DevOps_DanhGiaNangLuc

## Pha 1 (không dùng AI) – tự đánh dấu phần đã push trước mốc 1

- [x] 4.1.1 Git – [x] 4.1.2 Nginx – [x] 4.1.3 PostgreSQL
- [x] 4.2.1 Dockerfile – [x] 4.2.2 docker-compose – [x] 4.2.3 CI

Ghi chú Pha 1:
- Merge `feature/tim-kiem` vào `main` tạo merge commit, giữ cả hai dòng của
  `CHANGELOG.md` ("Danh sách sản phẩm: GET /api/products" và
  "Tìm kiếm sản phẩm theo tên"), không còn dấu xung đột.
- `git revert` commit "Chỉ chạy test khi có biến CHAY_TEST" (không xoá lịch sử).
- `git rm --cached .env.local`, `.gitignore` bỏ qua `.env*` và mở lại
  `!.env.example`. Không viết lại lịch sử.
- Tag chú thích `v1.0.1` trỏ vào commit hoàn tất 4.1.1 a–d, đã push.

## Pha 2 (được dùng AI)

### Báo cáo sự cố hệ thống junior/

| # | Hiện tượng (lỗi gì, xem ở đâu) | Nguyên nhân | Cách sửa | Kiểm chứng bằng lệnh nào |
|---|---|---|---|---|
| 1 | `docker compose -f junior/docker-compose.yml up` dừng ngay: `service "web" depends on undefined service "api": invalid compose project` | `web.depends_on` trỏ tới `api` trong khi tên dịch vụ là `shop` | Đổi `depends_on` của `web` thành `shop` | `docker compose -f junior/docker-compose.yml config` rồi `up -d --build` |
| 2 | Sau khi sửa (1), `web` ở trạng thái `restarting`; log: `[emerg] host not found in upstream "shop"` và `bind ... 8085 failed: port is already allocated` | Hai lỗi: (a) mount `./nginx` (thư mục) vào đường dẫn tệp `/etc/nginx/conf.d/default.conf`; (b) proxy sai cổng | Mount đúng tệp `./nginx/default.conf`; `proxy_pass` trỏ `shop:9090` thay vì `8080` | `docker logs shoplite-tk-web-1`, `docker inspect shoplite-tk-web-1` |
| 3 | `shop` khởi động trước khi PostgreSQL sẵn sàng, log báo không kết nối được CSDL rồi phải khởi động lại; `/actuator/health` có `db` DOWN | `depends_on` dạng danh sách chỉ chờ container *được tạo*, không chờ CSDL sẵn sàng; thiếu healthcheck | Thêm healthcheck `pg_isready` cho `db`, healthcheck cho `shop`; dùng `depends_on: condition: service_healthy` | `docker inspect -f '{{.RestartCount}}' shoplite-tk-shop-1` = 0 trên volume trống; `curl localhost:8085/actuator/health` có `db` UP |
| 4 | Dữ liệu không vào được CSDL dù cấu hình nhìn "đúng": `POSTGRES_DB: shop` nhưng app dùng `DB_NAME=shoplite` | Tên CSDL của PostgreSQL và tên app trỏ tới không khớp, đồng thời giá trị bị ghi cứng thay vì đọc từ `.env` | Đưa `POSTGRES_DB`/`POSTGRES_USER`/`POSTGRES_PASSWORD` về đọc từ `.env`, dùng chung biến với `shop` | `curl localhost:8085/api/products` trả 200 thay vì 500 |

Bổ sung mục 4.3.4 (nâng cao) đã làm:
- Chỉ `web` mở cổng ra máy (`8085:80`); `db` và `shop` không publish cổng.
- Cả 3 dịch vụ có `restart: unless-stopped`.
- `mem_limit: 512m` cho `shop`.

### Pipeline phát hành (release.yml): lỗi đã sửa

| # | Lỗi | Cách sửa |
|---|---|---|
| 1 | Chỉ chạy khi `release: published`, không chạy khi push tag `phat-hanh-*` | `on: push: tags: ['phat-hanh-*']` |
| 2 | Thiếu quyền đẩy gói nên không thể push lên GHCR | Thêm `permissions: packages: write` |
| 3 | Lệnh `run: gradlew test` sai trên runner Linux | Đổi `working-directory: app` + `./gradlew test` (kèm `chmod +x`) |
| 4 | `push: false` nên không đẩy image lên | `push: true` |
| 5 | Không có tag `latest`, image không mang phiên bản theo tên tag | Thêm tag `latest`; truyền `build-arg APP_VERSION=${github.ref_name}` và `ENV APP_VERSION` trong Dockerfile |

Kiểm chứng: tab Actions xanh ở run của tag `phat-hanh-1`; image công khai;
`docker run -e SPRING_PROFILES_ACTIVE=local -p 8080:8080 ghcr.io/tientda1/shoplite-shop:phat-hanh-1`
rồi `curl localhost:8080/api/version` trả `{"version":"phat-hanh-1"}`.

### Nhật ký dùng AI

| # | Bạn hỏi AI điều gì | AI gợi ý gì | Bạn giữ / sửa / bỏ, vì sao |
|---|---|---|---|
| 1 | Chẩn đoán vì sao `docker compose up` của junior báo lỗi ngay | Chỉ ra `depends_on` trỏ `api` không tồn tại, mount sai đường dẫn, proxy sai cổng | Giữ cả ba; tự kiểm chứng lại bằng `docker compose config` và log container |
| 2 | Làm sao để `shop` không phải khởi động lại khi db chưa sẵn sàng | Thêm healthcheck `pg_isready` và `depends_on: condition: service_healthy` | Giữ; đã bỏ `start_period` quá dài AI đề xuất vì làm chậm lần chạy đầu |
| 3 | Vì sao `docker images` báo 365MB trong khi `docker inspect` báo ~112MB | Do Docker Desktop tính theo manifest đa nền tảng | Giữ kết luận; kiểm chứng thêm bằng `docker export \| wc -c` (238MB giải nén, vẫn dưới 300MB) |
| 4 | Script `run_db.sh` chạy lần hai làm mất dữ liệu / container restart loop | Do `docker rm -f` cắt ngang `initdb` của lần chạy trước | Giữ ý chờ `pg_isready` trước khi kết thúc; tự viết lại vòng lặp thay vì dùng `sleep` cố định AI gợi ý |
