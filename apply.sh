#!/usr/bin/env bash
#
# تطبيق باتش دعم جهاز LG GAPM-7500E على شجرة مصادر OpenWrt.
#
# الاستخدام:
#   ./apply.sh /path/to/openwrt
#
set -euo pipefail

src="${1:-}"
if [ -z "$src" ]; then
	echo "الاستخدام: $0 /path/to/openwrt" >&2
	exit 1
fi

if [ ! -d "$src/target/linux/ramips" ]; then
	echo "خطأ: المسار '$src' لا يبدو شجرة مصادر OpenWrt صحيحة." >&2
	exit 1
fi

here="$(cd "$(dirname "$0")" && pwd)"
patch_file="$here/patches/0001-ramips-mt7621-add-support-for-LG-GAPM-7500E.patch"

if [ ! -f "$patch_file" ]; then
	echo "خطأ: لم يتم العثور على ملف الباتش: $patch_file" >&2
	exit 1
fi

# تحذير إرشادي فقط: الدعم مبني ومُختبر على فرع openwrt-24.10.
if [ -f "$src/include/version.mk" ]; then
	ver="$(sed -n 's/^VERSION_NUMBER:=//p' "$src/include/version.mk" | head -n1)"
	case "$ver" in
	24.10.*) ;;
	"") ;;
	*) echo "تنبيه: إصدار المصادر هو '$ver' وليس 24.10.x. قد يفشل الباتش." >&2 ;;
	esac
fi

if git -C "$src" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
	git -C "$src" apply --check "$patch_file"
	git -C "$src" apply "$patch_file"
else
	patch -p1 --dry-run -d "$src" < "$patch_file"
	patch -p1 -d "$src" < "$patch_file"
fi

echo "تم تطبيق الباتش بنجاح على: $src"
echo "الخطوة التالية: make menuconfig ثم اختيار Target Profile -> LG GAPM-7500E"
