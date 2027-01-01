# Chạy Metabase trên máy khác

| Máy | Chạy gì | Thêm vào `.env` |
|---|---|---|
| Máy kho | Nguồn TPC-H, kho dữ liệu, Airflow | `DW_PASSWORD`, `DW_BIND` |
| Máy Metabase | Metabase và database riêng của nó | `METABASE_BIND` |

Hai máy dùng chung `docker-compose.yml` và cùng một mạng Tailscale. Máy Metabase cần Docker (trên Windows là Docker Desktop, phải đang mở) và khoảng 2 GB RAM trống.

`<IP máy kho>` và `<IP máy Metabase>` là địa chỉ mà lệnh `tailscale ip -4` in ra trên từng máy.

Làm lần lượt từ phần 1 đến phần 4, tránh lúc pipeline đang chạy. Dashboard sẽ báo lỗi từ lúc đổi mật khẩu `metabase_reader` đến khi xong phần 2.

## 1. Máy kho: đổi mật khẩu rồi mở kho

Hai mật khẩu mặc định của kho đang công khai trong repo này, nên phải đổi xong mới mở kho ra Tailscale.

Sinh mật khẩu mới cho `postgres` và lưu vào `.env`. Chỉ chạy một lần:

```bash
printf '\nDW_PASSWORD=%s\n' "$(openssl rand -hex 16)" >> .env
```

Áp dụng mật khẩu đó cho kho, phải thấy `ALTER ROLE`:

```bash
(. ./.env; echo "alter role postgres password '${DW_PASSWORD:?}'" | docker compose exec -T dw-db psql -U postgres)
```

Tự đặt mật khẩu cho `metabase_reader`. Gõ hai lần, màn hình không hiện chữ. Phần 2 cần dùng lại mật khẩu này:

```bash
docker compose exec dw-db psql -U postgres -c '\password metabase_reader'
```

Mở kho ở địa chỉ Tailscale:

```bash
echo "DW_BIND=$(tailscale ip -4)" >> .env
```

```bash
docker compose up -d --wait dw-db airflow
```

Thử lại bằng mật khẩu cũ. Cả hai lần đều phải báo `password authentication failed`:

```bash
for u in postgres metabase_reader; do docker compose exec -e PGPASSWORD=123456 dw-db psql -h "$(tailscale ip -4)" -p 15436 -U $u -d dw -c 'select 1'; done
```

Nếu vẫn vào được thì xóa dòng `DW_BIND` trong `.env`, chạy lại `docker compose up -d --wait dw-db airflow` để đóng kho, rồi đổi lại mật khẩu.

Cuối cùng, vào Airflow bấm Trigger cho `tpch_elt`. Lượt này phải thành công.

## 2. Máy kho: đổi kết nối trong Metabase

Đăng nhập Metabase bằng tài khoản quản trị, vào **Admin → Databases → Kho dữ liệu TPC-H → Edit connection details** và sửa ba ô:

| Ô | Giá trị |
|---|---|
| Host | `<IP máy kho>` |
| Port | `15436` |
| Password | mật khẩu `metabase_reader` vừa đặt |

Bấm **Save changes**. Trang phải hiện **Connected** và dashboard có số như cũ.

## 3. Máy kho: sao lưu rồi tắt Metabase

```bash
docker compose exec -T metabase-db pg_dump -U metabase metabase > ~/metabase-backup.sql
```

```bash
docker compose stop metabase metabase-db
```

Gửi riêng file `metabase-backup.sql` cho người giữ máy Metabase. File này chứa thông tin đăng nhập: không đưa lên GitHub hay nhóm chat, và xóa khi phục hồi xong.

## 4. Máy Metabase: phục hồi và bật

Để file sao lưu trong thư mục Downloads, không để trong thư mục code. Trên Windows dùng PowerShell, không dùng Git Bash.

```powershell
git clone https://github.com/Daduei/final-kho.git
cd final-kho
```

Lưu địa chỉ Tailscale của máy này. Trên Linux hoặc macOS, thay bằng `echo "METABASE_BIND=$(tailscale ip -4)" > .env`:

```powershell
Set-Content .env "METABASE_BIND=$(tailscale ip -4)"
```

Bật database của Metabase, rồi kiểm tra đường tới kho. Phải thấy `accepting connections`:

```powershell
docker compose up -d --wait metabase-db
docker compose exec metabase-db pg_isready -h <IP máy kho> -p 15436
```

Phục hồi trước khi bật Metabase lần đầu. Lệnh thứ hai không in gì là thành công:

```powershell
docker compose cp "$HOME/Downloads/metabase-backup.sql" metabase-db:/tmp/backup.sql
docker compose exec metabase-db psql -q -o /dev/null -1 -v ON_ERROR_STOP=1 -U metabase -f /tmp/backup.sql
docker compose up -d --wait metabase
```

Mở `http://<IP máy Metabase>:3001/dashboard/1` từ một máy khác và đăng nhập bằng tài khoản cũ.

## 5. Sau khi khởi động lại máy

Đợi Tailscale kết nối rồi bật:

| Máy | Lệnh |
|---|---|
| Máy kho | `docker compose up -d --wait tpch-db dw-db airflow` |
| Máy Metabase | `docker compose up -d --wait metabase` |

Trên máy kho, nhớ ghi tên dịch vụ. `docker compose up -d --wait` không kèm tên sẽ bật thêm một Metabase thứ hai ở đó.

## 6. Khi máy Metabase không dùng được

Trên máy kho, chạy `docker compose up -d --wait`. Metabase bật lại ở địa chỉ cũ, với dashboard như lúc sao lưu. Những gì sửa trên máy Metabase sau đó sẽ không có.

## Nếu gặp lỗi

| Hiện tượng | Cách xử lý |
|---|---|
| `pg_isready` báo `no response` | Kiểm tra Tailscale ở cả hai máy, kho đã bật chưa, và `<IP máy kho>` |
| Docker báo `unexpected character` khi đọc `.env` | File bị lưu sai bảng mã. Tạo lại bằng lệnh `Set-Content` ở phần 4 |
| Máy Metabase mở được trang, máy khác thì không | Tường lửa Windows đang chặn. Cho phép **Docker Desktop Backend** (`com.docker.backend.exe`), hoặc làm theo cách dưới đây |

Cách không cần sửa tường lửa: để Tailscale nhận kết nối thay cho Docker. Địa chỉ Metabase vẫn như cũ, chỉ máy trong mạng Tailscale vào được:

```powershell
Set-Content .env "METABASE_BIND=127.0.0.1"
docker compose up -d --wait metabase
tailscale serve --bg --tcp=3001 tcp://localhost:3001
```
