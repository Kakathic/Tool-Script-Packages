# Tool-Script-Packages

Kho gói Termux build riêng cho app Tool Script (`com.tool.script`, `aarch64`).

## Chạy build

1. **Settings → Pages → Source:** chọn **GitHub Actions**.
2. **Actions → Build Termux packages → Run workflow.** Lần đầu để mặc định `python,python-pip`.

## Kết quả

| Nội dung | Địa chỉ |
|---|---|
| Bootstrap | `https://github.com/Kakathic/Tool-Script-Packages/releases/download/bootstrap/bootstrap-aarch64.zip` |
| Kho apt | `https://kakathic.github.io/Tool-Script-Packages` |

## Phía app cần làm (chưa có trong app)

1. Giải nén bootstrap vào `/data/data/com.tool.script/files/usr`.
2. Tạo symlink theo `SYMLINKS.txt` (mỗi dòng: `đích←đường-dẫn-link`), cấp quyền chạy cho `bin`, `libexec`, `lib/apt`.
3. Chạy `etc/termux/termux-bootstrap/second-stage/termux-bootstrap-second-stage.sh` bằng `$PREFIX/bin/bash`.
4. Đặt `PREFIX`, `TMPDIR=$PREFIX/tmp`, thêm `$PREFIX/bin` vào `PATH`.

`pkg` không chạy bằng root. App phải giữ `targetSdk = 28`.

## Lưu ý

- Kho chưa ký GPG (`trusted=yes`), chỉ hợp để thử.
- Muốn thêm gói: chạy lại workflow với danh sách gói mới.
- Đổi tên gói: sửa `APP_PACKAGE` trong workflow rồi build lại từ đầu, xóa hai release `debs` và `bootstrap` cũ.
