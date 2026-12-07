# دعم جهاز LG GAPM-7500E في OpenWrt

مستودع يحتوي على ما يلزم لإضافة دعم جهاز **LG GAPM-7500E** (منصة MediaTek MT7621)
إلى شجرة مصادر OpenWrt 24.10. تم استخراج المعلومات من صور OpenWrt 24.10.4
الجاهزة للجهاز (`r28959-29397011cc`) وتحويل شجرة الجهاز (DTB) المضمّنة فيها
إلى ملف مصدر DTS نظيف.

## مواصفات الجهاز

| العنصر | القيمة |
| --- | --- |
| المعالج | MediaTek MT7621A (MIPS 1004Kc, `mipsel_24kc`) |
| الواي فاي | MediaTek MT7915 (2.4GHz + 5GHz) عبر `pcie1` |
| التخزين | NAND بمساحة 128MiB مع دعم NMBM |
| المنافذ | WAN + LAN2 + LAN3 + LAN4 (المنفذ LAN1 معطّل على مستوى الـ switch) |
| الأزرار | Reset (GPIO8) و WPS (GPIO6) |
| المؤشرات | Status (GPIO0)، WLAN 2.4G (GPIO18)، WLAN 5G (GPIO7) |

## محتويات المستودع

```
.
├── apply.sh
├── patches/
│   └── 0001-ramips-mt7621-add-support-for-LG-GAPM-7500E.patch
├── dts/
│   └── mt7621_lg_gapm-7500e.dts
├── extras/
│   └── mt7621_lg_gapm-7500e.orig-decompiled.dts
└── README.md
```

- **`patches/...patch`**: الباتش الكامل (DTS + تعريف الصورة + تعديلات base-files).
- **`dts/`**: نسخة مستقلة من ملف شجرة الجهاز المصدر للمراجعة.
- **`extras/`**: شجرة الجهاز الأصلية بعد فكّها من صورة الشركة، للمقارنة والتحقق.

## المتطلبات

- شجرة مصادر OpenWrt فرع `openwrt-24.10` (تم التحقق على الوسم `v24.10.4`).
- أدوات البناء المعتادة في OpenWrt (Linux، مساحة قرص كافية، اتصال بالإنترنت).

## طريقة التطبيق

```bash
git clone https://git.openwrt.org/openwrt/openwrt.git -b openwrt-24.10 openwrt
cd openwrt
git checkout v24.10.4

/path/to/openwrt-lg-gapm-7500e/apply.sh /path/to/openwrt
```

أو يدويًا:

```bash
cd /path/to/openwrt
git apply /path/to/openwrt-lg-gapm-7500e/patches/0001-ramips-mt7621-add-support-for-LG-GAPM-7500E.patch
```

## البناء

### عبر menuconfig

```bash
cd /path/to/openwrt
make menuconfig
```

اختر:

- **Target System**: `MediaTek Ralink MIPS`
- **Subtarget**: `MT7621 based boards`
- **Target Profile**: `LG GAPM-7500E`

ثم:

```bash
make -j"$(nproc)" download
make -j"$(nproc)"
```

### بناء غير تفاعلي

```bash
cd /path/to/openwrt
cat > .config <<'EOF'
CONFIG_TARGET_ramips=y
CONFIG_TARGET_ramips_mt7621=y
CONFIG_TARGET_ramips_mt7621_DEVICE_lg_gapm-7500e=y
EOF
make defconfig
make -j"$(nproc)"
```

### الصور الناتجة

داخل `bin/targets/ramips/mt7621/`:

- `openwrt-ramips-mt7621-lg_gapm-7500e-squashfs-factory.bin`
  (للتفليش الأول من نظام الشركة الأصلي)
- `openwrt-ramips-mt7621-lg_gapm-7500e-squashfs-sysupgrade.bin`
  (للتحديث من OpenWrt)

## التفليش

> **تحذير:** التفليش قد يؤدي إلى فقدان الجهاز عند الخطأ. خذ نسخة احتياطية
> من أقسام الفلاش الأصلية إن أمكن (عبر Serial أو SSH قبل التفليش).

1. **التثبيت الأول**: استخدم صورة `factory.bin` عبر آلية الاسترداد/التحديث
   في نظام الشركة الأصلي.
2. **التحديثات اللاحقة**: استخدم صورة `sysupgrade.bin` عبر:
   ```bash
   sysupgrade -n /tmp/openwrt-ramips-mt7621-lg_gapm-7500e-squashfs-sysupgrade.bin
   ```
   استخدم `-n` عند الانتقال من إعدادات قديمة أو عند وجود مشاكل، مع العلم
   أنه يحذف الإعدادات.

## ملاحظات تقنية

- **تخطيط الفلاش**: `u-boot` (0x0, 512KiB)، `u-boot-env` (0x80000, 512KiB)،
  `Factory` (0x100000, 512KiB)، ثم `firmware` (0x180000) وينقسم إلى
  `kernel` (0x400000) و `ubi` (0x7280000).
- **NMBM**: يُفعّل مع `mediatek,bmt-remap-range = <0x0 0x580000>`، وهو نفس
  تخطيط أجهزة Netis N6 / ipTIME المشابهة.
- **عنوان تحميل النواة**: `0x82000000`، مع نواة مضغوطة LZMA داخل صورة FIT.
- **عنوان UBI**: يبدأ عند الإزاحة `0x400000`، لذلك تُبنى صورة المصنع كالتالي:
  `append-kernel | pad-to 4096k | append-ubi`.
- **بيانات Netis-N6**: صورة المصنع الأصلية تحتوي في نهايتها على بيانات
  `append-netis-n6-metadata` (الجهاز مشتق من عتاد Netis N6R)، لذلك يحافظ
  تعريف الصورة على هذه البيانات لضمان قبول صورة المصنع من قِبل الـ bootloader
  الأصلي.
- **عناوين MAC**: تُقرأ من قسم `Factory` عند الإزاحات `0x7ef20` و `0x7ef26`.
- **توافق الإصدار**: الجهاز يستخدم `DEVICE_COMPAT_VERSION := 1.1` عبر
  `Device/dsa-migration` (الانتقال من swconfig إلى DSA)، لذا لا يمكن ترحيل
  إعدادات قديمة تلقائيًا من إصدارات swconfig.

## التحقق من التوافق

الباتش مُشتق من صورة الشركة الرسمية، ويمكن مقارنة الملف:

```
extras/mt7621_lg_gapm-7500e.orig-decompiled.dts
```

مع الملف `dts/mt7621_lg_gapm-7500e.dts` بعد التجميع لفهم أي فروق. الفروق
الطبيعية محصورة في تنظيم العقد، والقيم الافتراضية الموروثة من `mt7621.dtsi`،
وعقد الـ MMC المعطّلة غير المستخدمة.

## استكشاف الأخطاء

- **الجهاز لا يظهر في menuconfig**: تأكد من نجاح تطبيق الباتش ومن أن الفرع
  هو `openwrt-24.10`.
- **فشل تطبيق الباتش**: تأكد من نظافة شجرة المصادر (`git status`) ومن
  الإصدار `v24.10.4`.
- **رفض صورة المصنع**: تأكد من استخدام `factory.bin` وليس `sysupgrade.bin`،
  ومن أن الـ bootloader الأصلي لم يُستبدل.
- **عدم ظهور الواي فاي**: تأكد من تضمين `kmod-mt7915-firmware` (مضمّن افتراضيًا
  في تعريف الجهاز).

## الترخيص

ملفات DTS والباتش مرخّصة تحت `GPL-2.0-or-later OR MIT` بما يتوافق مع نواة
Linux و OpenWrt.
