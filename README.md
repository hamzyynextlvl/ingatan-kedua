# Ingatan Kedua · versi 2.0

Tempat aman untuk menyimpan hal-hal kecil yang sering terlupa. Tanpa akun dan tanpa
server: semua catatan hanya ada di HP, dengan cadangan terenkripsi opsional ke
Google Drive milik pengguna sendiri.

**Isi versi ini**
- Gaya liquid glass (latar gelap bercahaya, panel kaca, ikon duotone) + logo "Dua lapis"
- Perkenalan 3 slide → nama panggilan → buat PIN 6 angka
- 9 kategori, termasuk **Brankas** (AES-256-GCM) dan **Dokumen**/**Garansi** dengan tanggal habis
- **Pengingat** di catatan + bagian **Segera** di beranda (tombol "Sudah" untuk Terakhir kali)
- Notifikasi lokal di jam pilihan (07.00 / 08.00 / 19.00)
- Pengaturan: profil, cadangan Google Drive, sidik jari, blokir screenshot, kunci otomatis, ganti PIN
- Edit profil: foto/warna avatar, nama panggilan, sapaan di beranda
- Lupa PIN: buka dengan kunci layar HP, atau reset & pulihkan dari cadangan

> Kode ini ditulis tanpa bisa dijalankan di lingkungan pembuatnya. Kalau `flutter run`
> menampilkan error, salin pesan error-nya untuk diperbaiki.

---

## 0. Cara tercepat: unduh APK dari GitHub (tanpa laptop)

Setiap perubahan di branch `main` otomatis di-build oleh GitHub Actions
(`.github/workflows/build-apk.yml`). APK-nya muncul di halaman **Releases** →
**"Ingatan Kedua · versi terbaru"** → `ingatan-kedua.apk`. Buka dari HP Android,
unduh, lalu pasang.

Langkah manual di bawah hanya perlu kalau ingin build sendiri di laptop.
`tool/setup_android.py` bisa dipakai untuk menerapkan langkah 2a–2c secara otomatis.

## 1. Siapkan proyek

```bash
cd ingatan_kedua
flutter create . --org com.ingatankedua --platforms android,ios
flutter pub get
dart run flutter_launcher_icons      # pasang ikon aplikasi dari assets/icon
```

`flutter create .` hanya membuat folder `android/` dan `ios/`; file di `lib/` tidak ditimpa.

## 2. Android

### a. `android/app/src/main/kotlin/.../MainActivity.kt`

Ganti seluruh isinya (sesuaikan baris `package` dengan yang sudah tertulis di file itu):

```kotlin
package com.ingatankedua.ingatan_kedua

import android.view.WindowManager
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Sakelar "Blokir screenshot" di Pengaturan
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "ingatan_kedua/screen")
            .setMethodCallHandler { call, result ->
                if (call.method == "setSecure") {
                    val secure = call.arguments as? Boolean ?: true
                    runOnUiThread {
                        if (secure) window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
                        else window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
                    }
                    result.success(null)
                } else {
                    result.notImplemented()
                }
            }
    }
}
```

`FlutterFragmentActivity` wajib untuk sidik jari (`local_auth`).

### b. `android/app/src/main/AndroidManifest.xml`

Di atas tag `<application`:

```xml
<uses-permission android:name="android.permission.USE_BIOMETRIC"/>
<uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>
<uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED"/>
<uses-permission android:name="android.permission.INTERNET"/>
```

Di dalam `<application ...>` (sebelum `</application>`), untuk notifikasi terjadwal:

```xml
<receiver android:exported="false"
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
```

### c. `android/app/build.gradle.kts`

```kotlin
android {
    defaultConfig {
        minSdk = 23
    }
    compileOptions {
        isCoreLibraryDesugaringEnabled = true   // dibutuhkan flutter_local_notifications
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}
```

(Kalau proyekmu masih `build.gradle` versi Groovy: `coreLibraryDesugaringEnabled true` dan
`coreLibraryDesugaring 'com.android.tools:desugar_jdk_libs:2.1.4'`.)

## 3. iOS (`ios/Runner/Info.plist`)

```xml
<key>NSFaceIDUsageDescription</key>
<string>Untuk membuka Ingatan Kedua dengan Face ID</string>
<key>NSPhotoLibraryUsageDescription</key>
<string>Untuk memilih foto profil</string>
```

Untuk Google Sign-In di iOS, tambahkan juga `GIDClientID` dan URL scheme
(reversed client ID) sesuai panduan paket `google_sign_in`.

## 4. Cadangan Google Drive (sekali saja)

Tanpa langkah ini aplikasi tetap jalan; hanya fitur cadangan yang gagal login.

1. Buka [Google Cloud Console](https://console.cloud.google.com/), buat proyek baru.
2. **APIs & Services → Library** → aktifkan **Google Drive API**.
3. **OAuth consent screen** → isi nama aplikasi, tambahkan scope
   `.../auth/drive.appdata`. Selama masih "Testing", tambahkan emailmu sebagai test user.
4. **Credentials → Create credentials → OAuth client ID → Android**:
   - Package name: `com.ingatankedua.ingatan_kedua`
   - SHA-1: jalankan `cd android && ./gradlew signingReport`, salin SHA-1 varian `debug`
     (dan nanti tambahkan SHA-1 versi rilis/Play Store).

Cadangan disimpan di folder khusus aplikasi (`appDataFolder`): tidak terlihat di Drive
pengguna, dan isinya terenkripsi dengan sandi cadangan pengguna.

## 5. Jalankan

```bash
flutter run
```

---

## Struktur kode

```
lib/
├── main.dart                     # Alur: perkenalan → buat PIN → kunci → beranda, kunci otomatis
├── app_state.dart                # Tahap aplikasi (ValueNotifier)
├── theme/glass.dart              # Warna, GlassBackground, GlassCard, PillButton, dll.
├── models/
│   ├── category.dart             # 9 kategori + ikon duotone
│   └── note.dart                 # Catatan (tanggal habis, terakhir kali, pengingat)
├── data/
│   ├── note_db.dart              # SQLite versi 3 (migrasi otomatis dari versi lama)
│   ├── vault_crypto.dart         # Enkripsi Brankas
│   ├── auth_service.dart         # PIN (hash), sidik jari, kunci layar HP
│   ├── app_settings.dart         # Profil & pengaturan (SharedPreferences)
│   ├── reminders.dart            # Aturan pengingat & teks "Segera"
│   ├── notification_service.dart # Notifikasi lokal terjadwal
│   ├── backup_service.dart       # Cadangan terenkripsi ke Google Drive
│   └── sync.dart                 # Jadwal ulang notifikasi & cadangan otomatis
├── screens/
│   ├── onboarding_screen.dart    # 3 slide + nama panggilan
│   ├── lock_screen.dart          # Buat PIN / buka aplikasi
│   ├── forgot_pin_screen.dart    # Lupa PIN
│   ├── home_screen.dart          # Beranda
│   ├── note_list_screen.dart     # Daftar per kategori
│   ├── note_form_screen.dart     # Tambah/ubah catatan + pengingat
│   ├── settings_screen.dart      # Pengaturan
│   └── profile_screen.dart       # Edit profil
└── widgets/
    ├── app_logo.dart             # Logo "Dua lapis" (digambar dengan CustomPainter)
    ├── category_icon.dart        # Ikon duotone
    ├── note_tile.dart            # Baris catatan + format tanggal
    └── profile_avatar.dart       # Avatar foto/inisial
```

## Membuat APK rilis (untuk dibagikan)

1. Buat kunci tanda tangan **sekali saja**, simpan di LUAR folder proyek:
   ```bash
   keytool -genkey -v -keystore ~/kunci/ingatan-kedua.jks -keyalg RSA -keysize 2048 -validity 10000 -alias ingatan
   ```
2. Buat `android/key.properties` (sudah diabaikan oleh `.gitignore`, jangan di-commit):
   ```
   storePassword=SANDI_KAMU
   keyPassword=SANDI_KAMU
   keyAlias=ingatan
   storeFile=/home/kamu/kunci/ingatan-kedua.jks
   ```
3. Hubungkan di `android/app/build.gradle.kts` sesuai panduan resmi Flutter
   ("Build and release an Android app"), lalu:
   ```bash
   flutter build apk --release
   ```
   Hasilnya di `build/app/outputs/flutter-apk/app-release.apk`. Unggah file ini ke
   **GitHub Releases**, bukan ke dalam repo.

**Jaga file `.jks` baik-baik.** Kalau bocor, orang lain bisa membuat "update palsu"
yang diterima HP pengguna. Kalau hilang, kamu tidak bisa lagi mengirim update.
Simpan cadangannya di tempat aman (misalnya flashdisk), jangan di GitHub.

## Catatan keamanan

- PIN disimpan sebagai hash + salt di Android Keystore / iOS Keychain.
- Isi Brankas dienkripsi AES-256-GCM; kuncinya di Keystore/Keychain, bukan di database.
- Cadangan dienkripsi dengan kunci dari sandi cadangan (PBKDF2-SHA256, 150.000 putaran).
  Kalau sandi cadangan lupa, cadangan tidak bisa dibuka oleh siapa pun.
- Reset karena lupa PIN menghapus database, kunci Brankas, dan PIN di HP.
