# android

بناء APK موقّع لألعاب [Vrovik](https://vrovik.itch.io) من غير Gradle ومن غير Android Studio:
`aapt2` → `javac` → `d8` → `zipalign` → `apksigner`، كله من سطر أوامر واحد.

الريبو ده فيه **الأداة بس** — مش فيه تطبيقات ولا مفاتيح.

## اللي جواه

| الملف | بيعمل إيه |
|---|---|
| `scripts/setup-android.sh` | ينزّل build-tools 34 + `android.jar` + JDK 17 (~٧٠٠ ميجا، دقيقتين). مرة واحدة. |
| `scripts/build-apk.sh <appdir> <out.apk>` | يبني APK ويوقّعه ويطبع شهادة التوقيع وبيانات الحزمة. |
| `.github/workflows/build-apk.yml` | يشغّل الاتنين على GitHub Actions ويطلع الـAPK كـartifact، ويرفعه على الـRelease. |

## شكل مجلد التطبيق

```
apps/<name>/
  AndroidManifest.xml
  res/            # resources
  src/            # *.java
  assets/         # اختياري — بيتحط في الـAPK زي ما هو
```

مفيش Gradle ومفيش `build.gradle`: المشروع HTML5 متغلّف في `WebView`، فالمحتوى كله في
`assets/` والـJava سطرين.

## على GitHub Actions

**Actions → build-apk → Run workflow.** سيب خانة اسم التطبيق فاضية يبني **كل** مجلد في `apps/`
(كل واحد في job لوحده، وأرتيفاكت باسم `apk-<name>`)، أو اكتب اسم مجلد واحد يبني هو بس.
وعلى أي **Release** جديد كل الـAPKs بتترفع معاه تلقائيًا.

**لو تطبيق واحد فشل، الـrun كله بيفشل** — مش خمسة ناجحين وواحد صامت. والباقي بيكمّل عشان
تشوف كل الأخطاء مرة واحدة.

**كل تطبيق غير `smoke` لازم يكون فيه `android:versionCode` و`android:versionName` في
`AndroidManifest.xml`** — من غيرهم المتاجر بترفض التحديثات بعدين. الـworkflow بيقف ويقول كده.

### المفاتيح — الـsecrets المطلوبة

| Secret | إيه هو |
|---|---|
| `KEYSTORE_B64` | ملف الـkeystore (`.jks`) بترميز base64: `base64 -w0 vrovik.jks` |
| `KEYSTORE_PASS` | كلمة سر الـkeystore وكلمة سر المفتاح (نفس الكلمة) |

اختياري: `vars.KEYSTORE_ALIAS` لو اسم المفتاح جوه الـkeystore مش `vrovik`.

**لو الـsecrets مش موجودة، الـworkflow بيفشل ويقول السبب** — مش بيطلع APK غير موقّع ويكمّل.
ده مقصود: APK غير موقّع مش بيتثبّت على أندرويد أصلًا، وفشل واضح أرخص من ملف بيوصل لناس ومش شغال.

**الاسترجاع:** المفتاح الوحيد في `KEYSTORE_B64` (الـsecret مش مقروء من GitHub). لو محتاج ملف
الـ`.jks` نفسه — Actions → **export-keystore** → Run workflow، بينزّل `keystore` artifact فيه
`vrovik.jks` و`SHA256.txt`. **اللوج بيطبع البصمة بس، مش المفتاح.** قارن البصمة بالملف اللي عندك.

**مفيش أي مفتاح أو كلمة سر في الريبو** — لا في الملفات ولا في تاريخ الكوميتات. المفاتيح في
Secrets بس، والـworkflow بيفكّها في `$RUNNER_TEMP` وبتموت مع الـjob.

## محليًا

```bash
bash scripts/setup-android.sh
KEYSTORE_FILE=~/.keys/vrovik.jks KEYSTORE_PASS=... \
  bash scripts/build-apk.sh apps/holdstill dist/holdstill.apk
```

من غير `KEYSTORE_FILE`/`KEYSTORE_PASS` السكربت بيدوّر على `.keys/vrovik.jks` و`.keys/pass.txt`
جوه الريبو — والمجلد ده في `.gitignore`، ومينفعش يتكوميت.

## المتطلبات

Linux x86_64 · `curl` · `unzip` · `zip` · `java` مش لازم (الـJDK بييجي مع الـtoolchain).
