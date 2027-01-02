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
	# configure chỉ đổi đường dẫn theo biến môi trường, không có thì mặc định com.termux.
	export TERMUX_APP_PACKAGE TERMUX_BASE_DIR TERMUX_CACHE_DIR TERMUX_PREFIX TERMUX_ANDROID_HOME
	autoreconf -vfi
}
PATCH
# Tăng revision để gói đã lưu trong cache hoặc đã cài trên máy được thay bằng bản vá này.
tools=$src/packages/termux-tools/build.sh
rev=$(sed -n 's/^TERMUX_PKG_REVISION=//p' "$tools")
if [ -n "$rev" ]; then
	sed -i "s/^TERMUX_PKG_REVISION=.*/TERMUX_PKG_REVISION=$((rev + 100))/" "$tools"
else
	sed -i '/^TERMUX_PKG_VERSION=/a TERMUX_PKG_REVISION=100' "$tools"
fi

# 4. Cho phép build-package.sh -i tải gói phụ thuộc đã build từ kho riêng thay vì biên dịch lại.
sed -i "s|^TERMUX_REPO_APP__PACKAGE_NAME=\"com.termux\"|TERMUX_REPO_APP__PACKAGE_NAME=\"$pkg_name\"|" "$props"
grep -qxF "TERMUX_REPO_APP__PACKAGE_NAME=\"$pkg_name\"" "$props"
jq --arg url "$repo_url" 'with_entries(if .key == "pkg_format" then . else .value += {url: $url, distribution: "stable", component: "main"} end)' \
	"$src/repo.json" > "$src/repo.json.new"
mv "$src/repo.json.new" "$src/repo.json"

# 5. Kho chưa ký GPG: bỏ bước kiểm tra chữ ký (vẫn kiểm tra SHA-256 của từng gói, tải qua HTTPS).
get=$src/scripts/build/termux_get_repo_files.sh
sed -i 's|RELEASE_FILE_SIG_URL="${RELEASE_FILE_URL}.gpg"|RELEASE_FILE_SIG_URL="${RELEASE_FILE_URL}"|' "$get"
sed -i 's|if ! gpg --verify "${RELEASE_FILE}.gpg" "${RELEASE_FILE}"; then|if false; then # kho riêng chưa ký|' "$get"
grep -qF 'RELEASE_FILE_SIG_URL="${RELEASE_FILE_URL}"' "$get"
! grep -qF 'gpg --verify' "$get"

# 6. Đảm bảo thư mục đích tồn tại trước khi ghi script fallback vào bootstrap.
bootstrap=$src/scripts/generate-bootstraps.sh
grep -qF '# TODO: Remove it when Termux app supports `pacman` bootstraps installation.' "$bootstrap"
sed -i '/# TODO: Remove it when Termux app supports `pacman` bootstraps installation./i\	mkdir -p "${BOOTSTRAP_ROOTFS}/${TERMUX__PREFIX__PROFILE_D_DIR}"' "$bootstrap"
grep -qF 'mkdir -p "${BOOTSTRAP_ROOTFS}/${TERMUX__PREFIX__PROFILE_D_DIR}"' "$bootstrap"

# 7. Dùng bản mirror Debian có cùng SHA-256 vì archive.hadrons.org timeout trên Actions.
libmd=$src/packages/libmd/build.sh
grep -qxF 'TERMUX_PKG_SRCURL="https://archive.hadrons.org/software/libmd/libmd-${TERMUX_PKG_VERSION}.tar.xz"' "$libmd"
sed -i 's|^TERMUX_PKG_SRCURL="https://archive.hadrons.org/software/libmd/libmd-${TERMUX_PKG_VERSION}.tar.xz"$|TERMUX_PKG_SRCURL="https://deb.debian.org/debian/pool/main/libm/libmd/libmd_${TERMUX_PKG_VERSION}.orig.tar.xz"|' "$libmd"
grep -qxF 'TERMUX_PKG_SRCURL="https://deb.debian.org/debian/pool/main/libm/libmd/libmd_${TERMUX_PKG_VERSION}.orig.tar.xz"' "$libmd"

# 8. Bỏ command-not-found: lúc build nó tải Contents từ chính kho này, mà kho chưa đăng thì 404.
for f in "$src/scripts/build-bootstraps.sh" "$bootstrap"; do
	sed -i -e 's|^\([[:space:]]*\)PACKAGES+=("command-not-found")$|\1:|' -e 's|^\([[:space:]]*\)pull_package command-not-found$|\1:|' "$f"
	! grep -qE 'PACKAGES\+=\("command-not-found"\)|pull_package command-not-found' "$f"
done

# 9. GitLab tạo lại tệp nén tự động nên SHA-256 bị lệch: dùng bản phát hành chính thức của cairo.
cairo=$src/packages/libcairo/build.sh
if grep -qxF 'TERMUX_PKG_VERSION="1.18.6"' "$cairo"; then
	sed -i -e 's|^TERMUX_PKG_SRCURL=.*|TERMUX_PKG_SRCURL="https://cairographics.org/releases/cairo-${TERMUX_PKG_VERSION}.tar.xz"|' \
		-e 's|^TERMUX_PKG_SHA256=.*|TERMUX_PKG_SHA256=1c767308174337a74694da0f3ec069c271452163a1ef4540964c50c301f157d4|' "$cairo"
	grep -qF 'https://cairographics.org/releases/' "$cairo"
fi

# 10. Tải lỗi hoặc sai SHA-256 thì thử mirror khai báo sẵn; chỉ nhận tệp đúng SHA-256.
dl=$src/scripts/build/termux_download.sh
grep -qx 'termux_download() {' "$dl"
sed -i 's/^termux_download() {$/termux_download_one() {/' "$dl"
cat > "$dl.fallback" <<'PATCH'
termux_mirrors() {
	local u=$1
	case $u in
		https://mirrors.kernel.org/gnu/*) printf '%s\n' "https://ftpmirror.gnu.org/${u#*/gnu/}" "https://ftp.gnu.org/gnu/${u#*/gnu/}" ;;
		https://ftp.gnu.org/gnu/*) printf '%s\n' "https://mirrors.kernel.org/gnu/${u#*/gnu/}" "https://ftpmirror.gnu.org/${u#*/gnu/}" ;;
		https://ftpmirror.gnu.org/*) printf '%s\n' "https://mirrors.kernel.org/gnu/${u#*ftpmirror.gnu.org/}" ;;
		https://deb.debian.org/debian/*) printf '%s\n' "https://ftp.debian.org/debian/${u#*/debian/}" ;;
		https://ftp.debian.org/debian/*) printf '%s\n' "https://deb.debian.org/debian/${u#*/debian/}" ;;
		https://download.savannah.gnu.org/releases/*) printf '%s\n' "https://download-mirror.savannah.gnu.org/releases/${u#*/releases/}" ;;
		https://downloads.apache.org/*) printf '%s\n' "https://archive.apache.org/dist/${u#*downloads.apache.org/}" ;;
		https://download.gnome.org/sources/*) printf '%s\n' "https://ftp.gnome.org/pub/gnome/sources/${u#*/sources/}" ;;
		https://xorg.freedesktop.org/releases/*) printf '%s\n' "https://www.x.org/releases/${u#*/releases/}" ;;
		https://downloads.xiph.org/releases/*) printf '%s\n' "https://ftp.osuosl.org/pub/xiph/releases/${u#*/releases/}" ;;
		https://www.gnupg.org/ftp/gcrypt/*) printf '%s\n' "https://mirrors.dotsrc.org/gcrypt/${u#*/gcrypt/}" ;;
	esac
}

termux_download() {
	termux_download_one "$@" && return 0
	# Không có SHA-256 thì không kiểm được tệp từ mirror.
	[[ "${3-}" =~ ^[0-9a-f]{64}$ ]] || return 1
	local mirror
	for mirror in $(termux_mirrors "$1"); do
		echo "Thử nguồn dự phòng: $mirror" 1>&2
		termux_download_one "$mirror" "$2" "$3" && return 0
	done
	return 1
}

PATCH
sed -i "/^# Make script standalone executable/e cat '$dl.fallback'" "$dl"
rm "$dl.fallback"
grep -qx 'termux_download() {' "$dl"

# 11. git không kèm gitk / git-gui: app không có X11, mà riêng hai phần này kéo theo tk và cả chuỗi thư viện đồ họa.
git_pkg=$src/packages/git
rm -f "$git_pkg/git-gitk.subpackage.sh" "$git_pkg/git-gui.subpackage.sh"
sed -i -e '/^--with-tcltk=/d' -e 's|^NO_GETTEXT=1$|NO_GETTEXT=1\nNO_TCLTK=1|' "$git_pkg/build.sh"
grep -qx 'NO_TCLTK=1' "$git_pkg/build.sh"
