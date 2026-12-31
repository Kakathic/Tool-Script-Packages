#!/usr/bin/env bash
# Vá mã nguồn termux-packages cho app này.
# Dùng: patch.sh <thư mục termux-packages> <tên gói> <địa chỉ kho apt>
set -euo pipefail

src=$1
pkg_name=$2
repo_url=$3

# 1. Tên gói: mọi đường dẫn trong file ELF và script sẽ theo /data/data/<tên gói>.
props=$src/scripts/properties.sh
sed -i "s|^TERMUX_APP__PACKAGE_NAME=\"com.termux\"|TERMUX_APP__PACKAGE_NAME=\"$pkg_name\"|" "$props"
grep -qxF "TERMUX_APP__PACKAGE_NAME=\"$pkg_name\"" "$props"

# 2. sources.list trỏ về kho riêng (kho chưa ký GPG nên cần trusted=yes).
apt=$src/packages/apt/build.sh
sed -i "s|deb https://packages-cf.termux.dev/apt/termux-main/ stable main|deb [trusted=yes] $repo_url stable main|" "$apt"
grep -qF "deb [trusted=yes] $repo_url stable main" "$apt"

# 3. Tắt tự chọn mirror của lệnh pkg, nếu không nó ghi đè sources.list bằng kho chính thức (gói com.termux).
cat >> "$src/packages/termux-tools/build.sh" <<'PATCH'

termux_step_pre_configure() {
	local pkg_in="$TERMUX_PKG_SRCDIR/scripts/pkg.in"
	sed -i 's/^select_mirror() {$/select_mirror() {\n\treturn 0/' "$pkg_in"
	grep -A1 '^select_mirror() {$' "$pkg_in" | grep -q 'return 0' || termux_error_exit "Không vá được pkg.in"
	autoreconf -vfi
}
PATCH
