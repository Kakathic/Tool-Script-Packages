#!/usr/bin/env bash
# Kho apt: repo/pool chứa .deb, chỉ mục binary-aarch64 gồm cả gói kiến trúc "all" (giống kho Termux).
# repo.sh pull <địa chỉ kho>   tải các gói đang có trên kho về repo/pool
# repo.sh add <thư mục deb>    thêm gói mới, thay bản cũ cùng tên
# repo.sh index                tạo lại Packages và Release
set -euo pipefail

pool=repo/pool
dist=repo/dists/stable

case $1 in
	pull)
		url=$2
		mkdir -p "$pool"
		list=$(mktemp)
		curl -fsSL "$url/dists/stable/main/binary-aarch64/Packages" > "$list" ||
			{ echo "Chưa có kho tại $url. Hãy chạy build đầy đủ trước."; exit 1; }
		curl -fsSL "$url/dists/stable/main/binary-all/Packages" >> "$list" 2>/dev/null || true
		sed -n 's/^Filename: //p' "$list" | sed 's|^\./||' | sort -u | while read -r f; do
			curl -fsSL --retry 3 -o "$pool/$(basename "$f")" "$url/$f"
		done
		;;
	add)
		mkdir -p "$pool"
		for deb in "$2"/*.deb; do
			name=$(basename "$deb")
			rm -f "$pool/${name%%_*}"_*.deb
		done
		cp "$2"/*.deb "$pool/"
		;;
	index)
		rm -rf "$dist"
		mkdir -p "$dist/main/binary-aarch64"
		(cd repo && apt-ftparchive packages pool > dists/stable/main/binary-aarch64/Packages)
		xz -k "$dist/main/binary-aarch64/Packages"
		release=$(cd "$dist" && apt-ftparchive \
			-o APT::FTPArchive::Release::Suite=stable \
			-o APT::FTPArchive::Release::Codename=stable \
			-o APT::FTPArchive::Release::Components=main \
			-o APT::FTPArchive::Release::Architectures=aarch64 \
			release .)
		printf '%s\n' "$release" > "$dist/Release"
		du -sh repo
		;;
	*)
		echo "Lệnh không rõ: $1"; exit 1 ;;
esac
