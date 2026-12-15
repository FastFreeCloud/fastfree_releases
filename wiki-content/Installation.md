# التثبيت والتحقق

## Android (ملف APK)

1. نزّل ملف APK من الرابط الرسمي في صفحة الإصدارات، مثل:
   [fastfree_worckspass.apk](https://github.com/FastFreeCloud/fastfree_releases/releases/latest/download/fastfree_worckspass.apk)
2. قارن بصمة SHA-256 للملف مع جدول البصمات في نفس الإصدار (`SHA256SUMS.txt` أو `checksums.json`) قبل التثبيت.
3. افتح الملف من مدير الملفات. إذا طلب Android إذن التثبيت من هذا المصدر تحديدًا، ففعّله لذلك المصدر فقط، ثم تابع التثبيت، وبعد الانتهاء يمكنك إيقاف الإذن من المصدر نفسه.

نفس الأسماء الثابتة لباقي التطبيقات:
[fastfree_setup.apk](https://github.com/FastFreeCloud/fastfree_releases/releases/latest/download/fastfree_setup.apk) ·
[fastfree_erp.apk](https://github.com/FastFreeCloud/fastfree_releases/releases/latest/download/fastfree_erp.apk)

## Windows (ملف تثبيت EXE)

1. نزّل ملف التثبيت من الرابط الرسمي، مثل:
   [fastfree_worckspass_installer.exe](https://github.com/FastFreeCloud/fastfree_releases/releases/latest/download/fastfree_worckspass_installer.exe)

   نفس الأسماء الثابتة لباقي التطبيقات:
   [fastfree_setup_installer.exe](https://github.com/FastFreeCloud/fastfree_releases/releases/latest/download/fastfree_setup_installer.exe) ·
   [fastfree_erp_installer.exe](https://github.com/FastFreeCloud/fastfree_releases/releases/latest/download/fastfree_erp_installer.exe)
2. تحقق من البصمة قبل أي تشغيل. في PowerShell:
   `Get-FileHash .\fastfree_worckspass_installer.exe -Algorithm SHA256`
   ثم قارن الناتج مع `checksums.json` الخاص بنفس الإصدار. على Linux/macOS: `sha256sum -c SHA256SUMS.txt`.
3. إذا اختلفت البصمة فلا تشغّل الملف، وبلّغ عن المشكلة في المستودع العام.

### تحذير SmartScreen — بصراحة

- ملفات Windows هنا **غير موقّعة رقميًا**، لذا قد يعرض SmartScreen تحذير «الناشر غير معروف» عند أول تشغيل. هذا متوقع لملف غير موقّع، وليس دليل سلامة أو خطر بحد ذاته.
- لا تُعطّل حماية Windows ولا تضف استثناءات عامة. الطريقة المقصودة هي مسار Windows نفسه: بعد مطابقة البصمة فقط، اختر «مزيد من المعلومات» ثم «التشغيل على أي حال».

## الروابط الرسمية فقط

نزّل دائمًا من:
[github.com/FastFreeCloud/fastfree_releases/releases](https://github.com/FastFreeCloud/fastfree_releases/releases)
ولا تنزّل نسخًا من روابط أخرى.