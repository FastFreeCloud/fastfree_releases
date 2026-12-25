# المعمارية: من الكود إلى ملف التنزيل

## الصورة العامة

- **الكود خاص**: كود تطبيقات FastFree يعيش في مستودع خاص واحد، ولا يُنشر هنا أبدًا.
- **النشر عام**: هذا المستودع (`fastfree_releases`) هو مكان التنزيل الرسمي، ويحتوي ملفات جاهزة ووثائق عامة فقط.

## كيف يولد إصدار جديد؟

```text
 تعديل في الكود الخاص (فرع master أو وسم vX.Y.Z)
        │
        ▼
 fastfree_release.yml هنا — وظيفة poll (كل 15 دقيقة: الدقائق 7، 22، 37، 52)
 يقرأ أحدث commit والوسوم من المستودع الخاص بتصريح قراءة فقط،
 ويُرسل حدث action=release لنفس السير فقط عند وجود جديد
 (علامات tags تمنع التكرار)؛ يمكن تشغيله يدويًا أيضًا بـ action=poll
        │
        ▼
 fastfree_release.yml هنا — وظيفة release (ذاتيًا أو يدويًا)
 1) تحقق صارم من رقم الإصدار ونوعه (ثابت أو ما قبل الإصدار) والمرجع
 2) بوابة الجودة fastfree_ci.yml (workflow_call) على Ubuntu + Windows:
    نسخ الكود الخاص قراءةً فقط إلى source/ بـ SOURCE_READ_TOKEN،
    ثم setup-pixi v0.87.0 (locked) وتشغيل pixi run ci
 3) بناء Android على Ubuntu ببيئة Pixi المعرّفة في المستودع الخاص
    (source/pixi.toml + source/pixi.lock) عبر setup-pixi،
    بعد نسخ الكود الخاص قراءةً فقط إلى فولدر source/
 4) بناء Windows على Windows Runner ببيئة Pixi نفسها (Python وuv) وInno Setup،
    من قوالب مثبّتات موجودة في هذا المستودع (tools/)
 5) نشر ملفات الإصدار القياسية في Releases هنا + بصمات SHA-256
    (صفحة الموقع تُنشر بشكل منفصل عبر fastfree_website.yml)
```

لا يوجد أي تشغيل تلقائي من داخل المستودع الخاص، ولا ملفات workflow هناك.
كل سير العمل ثلاثة ملفات في هذا المستودع العام فقط: `fastfree_ci.yml`
(بوابة جودة مشتركة)، `fastfree_release.yml` (poll + release)،
و`fastfree_website.yml` (الناشر الوحيد لصفحة GitHub Pages).

التشغيل اليدوي:

```bash
gh workflow run fastfree_release.yml -R FastFreeCloud/fastfree_releases -f action=poll
gh workflow run fastfree_release.yml -R FastFreeCloud/fastfree_releases -f action=release -f version=X.Y.Z -f source_ref=master
gh workflow run fastfree_ci.yml -R FastFreeCloud/fastfree_releases
```

## ملفات كل إصدار (8)

| الملف | المنصة |
|---|---|
| `fastfree_worckspass.apk` | Android |
| `fastfree_worckspass_installer.exe` | Windows |
| `fastfree_setup.apk` | Android |
| `fastfree_setup_installer.exe` | Windows |
| `fastfree_erp.apk` | Android |
| `fastfree_erp_installer.exe` | Windows |
| `SHA256SUMS.txt` | بصمات SHA-256 لكل الملفات |
| `checksums.json` | بصمة وحجم وإصدار كل ملف |

روابط التنزيل المباشر الثابتة على شكل
`releases/latest/download/<اسم الملف>` تشير دائمًا إلى أحدث إصدار **ثابت** —
إصدارات `build-*` التجريبية لا تظهر تحت رابط «latest».

## حالة التوقيع بصراحة

- إصدارات Android الثابتة تُوقّع بمفتاح إصدار مشترك مُعدّ في أسرار بيئة `fastfree` بهذا المستودع، ويفشل النشر الثابت (fail-closed) إذا غاب التوقيع بدل نشر ملف غير موقّع بصمت؛ إصدارات `build-*` التجريبية قد تكون غير موقّعة أو موقّعة بتصحيح التطوير.
- ملفات Windows **غير موقّعة رقميًا** حاليًا، فتحذير SmartScreen متوقع — والتحقق من البصمة قبل التشغيل هو خط الدفاع الصحيح (انظر صفحة التثبيت).