# Tool-Script-Packages

Kho gói Termux build riêng cho app Tool Script (`com.tool.script`, `aarch64`).

## Chạy build

1. **Settings → Pages → Source:** chọn **GitHub Actions**.
2. **Actions → Build Termux packages → Run workflow.**

Danh sách gói nằm trong [`packages.txt`](packages.txt).

## Chạy tay: chọn gì

| Lựa chọn | Việc làm |
|---|---|
| Bootstrap + toàn bộ gói | Biên dịch lại tất cả |
| Chỉ toàn bộ gói | Biên dịch lại tất cả, giữ nguyên bootstrap đã đăng |
| Chỉ bootstrap | Ghép lại từ gói có sẵn trong kho, không biên dịch |
| Nhập ô **only** | Chỉ build gói đó, thêm vào kho và `packages.txt`; tích bootstrap thì ghép lại cả bootstrap |

Nếu chưa có kho, "Chỉ bootstrap" và ô **only** tự chuyển sang build toàn bộ gói.
Gói phụ thuộc đã có đúng phiên bản trong kho được tải về; nếu Termux đã lên phiên bản mới thì được build lại.

## Chạy tiếp sau khi lỗi

Khi build toàn bộ, các gói đã xong được lưu vào cache của GitHub (kể cả khi lỗi). Lần build toàn bộ sau chỉ biên dịch gói còn thiếu hoặc có phiên bản mới.

- Sửa bản vá của một gói đã build (`scripts/patch.sh`) mà phiên bản không đổi, hoặc đổi tên gói app: tích **clean** để build lại từ đầu.
- GitHub xóa cache không dùng quá 7 ngày, và khi tổng cache vượt 10 GB.

## Cập nhật định kỳ

- Tự build lúc 02:00 Chủ nhật (giờ Việt Nam) với mã `termux-packages` mới nhất. GitHub có thể chạy trễ.
- Đổi lịch: sửa dòng `cron` trong `.github/workflows/build.yml` (giờ UTC).
- Mỗi lần build đầy đủ thay toàn bộ kho apt, không giữ gói cũ.
- Repo công khai không có hoạt động trong 60 ngày thì GitHub tự tắt lịch, cần bật lại ở tab Actions.
- Nếu bản mới của Termux làm lỗi build, kho đang chạy được giữ nguyên.

## Kết quả

| Nội dung | Địa chỉ |
|---|---|
| Bootstrap | `https://github.com/Kakathic/Tool-Script-Packages/releases/download/bootstrap/bootstrap-aarch64.zip` |
| Kho apt | `https://kakathic.github.io/Tool-Script-Packages` |

Bootstrap chỉ có phần nền. Cài Python sau khi giải nén: `pkg install python python-pip`.

## Phía app cần làm (chưa có trong app)

1. Giải nén bootstrap vào `/data/data/com.tool.script/files/usr`.
2. Tạo symlink theo `SYMLINKS.txt` (mỗi dòng: `đích←đường-dẫn-link`), cấp quyền chạy cho `bin`, `libexec`, `lib/apt`.
3. Chạy `etc/termux/termux-bootstrap/second-stage/termux-bootstrap-second-stage.sh` bằng `$PREFIX/bin/bash`.
4. Đặt `PREFIX`, `TMPDIR=$PREFIX/tmp`, thêm `$PREFIX/bin` vào `PATH`.

`pkg` không chạy bằng root. App phải giữ `targetSdk = 28`.

## Lưu ý

- Kho chưa ký GPG (`trusted=yes`), chỉ hợp để thử.
- Muốn thêm gói: thêm vào `packages.txt` rồi chạy lại workflow.
- Đổi tên gói: sửa `APP_PACKAGE` trong workflow rồi build lại từ đầu, xóa release `bootstrap` cũ.
