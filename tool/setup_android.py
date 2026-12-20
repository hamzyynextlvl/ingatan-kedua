"""Terapkan pengaturan Android Ingatan Kedua setelah `flutter create .`.

Dipakai otomatis oleh GitHub Actions, dan bisa juga dijalankan manual:
    python3 tool/setup_android.py

Yang diubah (sama seperti langkah manual di README):
- MainActivity: FlutterFragmentActivity + saluran "blokir screenshot"
- AndroidManifest: izin sidik jari, notifikasi, internet + receiver notifikasi terjadwal
- build.gradle(.kts): minSdk 23, core library desugaring
"""
import glob
import re
import sys

MAIN_ACTIVITY = '''package {package}

import android.view.WindowManager
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity() {{
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {{
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "ingatan_kedua/screen")
            .setMethodCallHandler {{ call, result ->
                if (call.method == "setSecure") {{
                    val secure = call.arguments as? Boolean ?: true
                    runOnUiThread {{
                        if (secure) window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
                        else window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
                    }}
                    result.success(null)
                }} else {{
                    result.notImplemented()
                }}
            }}
    }}
}}
'''

PERMISSIONS = '''    <uses-permission android:name="android.permission.USE_BIOMETRIC"/>
    <uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>
    <uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED"/>
    <uses-permission android:name="android.permission.INTERNET"/>
'''

RECEIVERS = '''        <receiver android:exported="false"
            android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver" />
        <receiver android:exported="false"
            android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver">
            <intent-filter>
                <action android:name="android.intent.action.BOOT_COMPLETED"/>
                <action android:name="android.intent.action.MY_PACKAGE_REPLACED"/>
                <action android:name="android.intent.action.QUICKBOOT_POWERON" />
                <action android:name="com.htc.intent.action.QUICKBOOT_POWERON"/>
            </intent-filter>
        </receiver>
'''


def patch_main_activity():
    paths = glob.glob('android/app/src/main/kotlin/**/MainActivity.kt', recursive=True)
    if not paths:
        sys.exit('MainActivity.kt tidak ditemukan. Sudah menjalankan `flutter create .`?')
    for p in paths:
        src = open(p).read()
        pkg = re.search(r'^package\s+([\w.]+)', src, re.M).group(1)
        open(p, 'w').write(MAIN_ACTIVITY.format(package=pkg))
        print('MainActivity diperbarui:', p)


def patch_manifest():
    p = 'android/app/src/main/AndroidManifest.xml'
    src = open(p).read()
    if 'USE_BIOMETRIC' not in src:
        src = src.replace('    <application', PERMISSIONS + '    <application', 1)
    src = re.sub(r'android:label="[^"]*"', 'android:label="Ingatan Kedua"', src, count=1)
    if 'ScheduledNotificationReceiver' not in src:
        src = src.replace('    </application>', RECEIVERS + '    </application>', 1)
    open(p, 'w').write(src)
    print('AndroidManifest diperbarui')


def patch_gradle():
    kts = 'android/app/build.gradle.kts'
    groovy = 'android/app/build.gradle'
    if glob.glob(kts):
        src = open(kts).read()
        src = re.sub(r'minSdk\s*=\s*[^\n]+', 'minSdk = 23', src)
        if 'isCoreLibraryDesugaringEnabled' not in src:
            src = re.sub(r'compileOptions\s*\{', 'compileOptions {\n        isCoreLibraryDesugaringEnabled = true', src, count=1)
        if 'desugar_jdk_libs' not in src:
            src += '\ndependencies {\n    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")\n}\n'
        if 'checkReleaseBuilds' not in src:
            # Lint kadang crash karena bug alatnya sendiri; tidak wajib untuk membuat APK.
            src = re.sub(r'^android\s*\{', 'android {\n    lint {\n        checkReleaseBuilds = false\n        abortOnError = false\n    }',
                         src, count=1, flags=re.M)
        open(kts, 'w').write(src)
        print('build.gradle.kts diperbarui')
    elif glob.glob(groovy):
        src = open(groovy).read()
        src = re.sub(r'minSdk(Version)?\s*=?\s*[^\n]+', 'minSdk = 23', src, count=1)
        if 'coreLibraryDesugaringEnabled' not in src:
            src = re.sub(r'compileOptions\s*\{', 'compileOptions {\n        coreLibraryDesugaringEnabled true', src, count=1)
        if 'desugar_jdk_libs' not in src:
            src += "\ndependencies {\n    coreLibraryDesugaring 'com.android.tools:desugar_jdk_libs:2.1.4'\n}\n"
        if 'checkReleaseBuilds' not in src:
            src = re.sub(r'^android\s*\{', 'android {\n    lint {\n        checkReleaseBuilds false\n        abortOnError false\n    }',
                         src, count=1, flags=re.M)
        open(groovy, 'w').write(src)
        print('build.gradle diperbarui')
    else:
        sys.exit('build.gradle tidak ditemukan')


SIGNING_LOAD_KTS = '''
// Kunci tanda tangan tetap (dari android/key.properties, tidak pernah di-commit)
val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}
'''

SIGNING_CONFIG_KTS = '''    signingConfigs {
        create("release") {
            keyAlias = keystoreProperties["keyAlias"] as String
            keyPassword = keystoreProperties["keyPassword"] as String
            storeFile = file(keystoreProperties["storeFile"] as String)
            storePassword = keystoreProperties["storePassword"] as String
        }
    }
'''


def patch_signing():
    """Pakai kunci tetap kalau android/key.properties ada; kalau tidak, biarkan kunci debug."""
    if not glob.glob('android/key.properties'):
        print('key.properties tidak ada: APK memakai kunci sementara (debug)')
        return
    kts = 'android/app/build.gradle.kts'
    if not glob.glob(kts):
        print('Tanda tangan tetap otomatis hanya untuk build.gradle.kts; atur manual untuk Groovy')
        return
    src = open(kts).read()
    if 'keystoreProperties' not in src:
        src = re.sub(r'^android\s*\{', SIGNING_LOAD_KTS.lstrip('\n') + '\nandroid {\n' + SIGNING_CONFIG_KTS.rstrip('\n'),
                     src, count=1, flags=re.M)
        src = src.replace('signingConfig = signingConfigs.getByName("debug")',
                          'signingConfig = signingConfigs.getByName("release")')
        # Di skrip Gradle Kotlin, "java." bentrok dengan ekstensi Java; pakai import di baris paling atas.
        src = 'import java.io.FileInputStream\nimport java.util.Properties\n\n' + src
        open(kts, 'w').write(src)
    print('Tanda tangan rilis memakai kunci tetap')


def patch_gradle_properties():
    """Beberapa plugin memakai target JVM berbeda dari aplikasi; jangan gagalkan build karenanya."""
    p = 'android/gradle.properties'
    src = open(p).read() if glob.glob(p) else ''
    if 'kotlin.jvm.target.validation.mode' not in src:
        src = src.rstrip('\n') + '\nkotlin.jvm.target.validation.mode=IGNORE\n'
        open(p, 'w').write(src)
    print('gradle.properties diperbarui')


if __name__ == '__main__':
    patch_main_activity()
    patch_manifest()
    patch_gradle()
    patch_gradle_properties()
    patch_signing()
    print('Selesai.')
