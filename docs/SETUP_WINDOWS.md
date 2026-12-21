# Setup Lingkungan Development Windows — My-Lib

Panduan ini berisi perintah PowerShell yang **telah diverifikasi terhadap mesin ini** (Windows PowerShell 5.1, `winget` v1.30.320, `choco` 2.7.4) untuk menyiapkan tooling build **Flutter native Android (`.apk`) & Windows (`.exe`)**, **Supabase**, dan **Price Worker**.

> [!IMPORTANT]
> **Peringatan Ruang Disk!** Hasil inspeksi mesin ini menunjukkan:
> - **`C:\` hanya tersisa `13.25 GB`** (dari 122.24 GB; 108.99 GB terpakai)
> - **`D:\` tersisa `226.67 GB`** (125.8 GB terpakai)
>
> Flutter SDK, Android SDK, emulator, Gradle/Pub cache, dan Visual Studio Build Tools C++ membutuhkan **~15–30+ GB**. **Arahkan SDK & cache ke `D:\dev\`** seperti perintah di bawah agar drive `C:\` tidak penuh.

---

## 1. Status Tooling Mesin Ini (Hasil Audit)

| Komponen | Status | Detail Terverifikasi |
| :--- | :--- | :--- |
| `winget` | ✅ Ada | `v1.30.320` (`C:\Users\Blu\AppData\Local\Microsoft\WindowsApps\winget.exe`) |
| `choco` | ✅ Ada | `2.7.4` (`C:\ProgramData\chocolatey\bin\choco.exe`) |
| `scoop` | ❌ Belum ada | Opsional (tidak wajib) |
| `git` | ✅ Ada | `git version 2.55.0.windows.5` |
| `node` / `npm` | ✅ Ada | `node v24.20.0` / `npm 11.19.0` |
| `python` / `py` | ✅ Ada | `Python 3.14.7` (`C:\Python314\python.exe`) — siap untuk `price-worker` |
| `code` (VS Code) | ✅ Ada | `C:\Users\Blu\AppData\Local\Programs\Microsoft VS Code\bin\code.cmd` |
| `flutter` / `dart` | ❌ Belum ada | Install ke `D:\dev\flutter` (bagian 3) |
| `java` / `javac` | ❌ Belum ada | Install Temurin OpenJDK 17 (bagian 4) |
| `adb` / Android SDK | ❌ Belum ada | Install Android Studio + SDK di `D:\dev\Android\Sdk` (bagian 5) |
| `cl` (MSVC C++) | ❌ Belum ada | Install VS Build Tools 2022 + workload C++ (bagian 6) |
| Visual Studio Installer | ⚠️ Parsial | Terdeteksi **Visual Studio Build Tools 2026 (`18.9.2+12120.119`)** di `C:\Program Files (x86)\Microsoft Visual Studio\18\BuildTools` dalam status **tidak lengkap / dibatalkan** (`state: 13`, `isComplete: false`, `isLaunchable: false`, `canceled: 1`). Lihat catatan bagian 6. |
| `deno` | ❌ Belum ada | Opsional — untuk uji lokal Supabase Edge Functions (bagian 9) |
| `supabase` CLI | ❌ Belum ada | Tidak ada di `winget`; gunakan `npx supabase` (`3.7.0` tersedia di npm) |

---

## 2. Siapkan Folder & Cache di Drive `D:\`

Jalankan di PowerShell (tidak perlu Admin untuk langkah ini):

```powershell
$dirs = @(
  'D:\dev',
  'D:\dev\Android\Sdk',
  'D:\dev\cache\pub',
  'D:\dev\cache\gradle',
  'D:\dev\temp'
)
foreach ($d in $dirs) { New-Item -ItemType Directory -Force -Path $d | Out-Null }

# Set environment variables level User agar cache tidak memenuhi drive C:\
[Environment]::SetEnvironmentVariable('PUB_CACHE', 'D:\dev\cache\pub', 'User')
[Environment]::SetEnvironmentVariable('GRADLE_USER_HOME', 'D:\dev\cache\gradle', 'User')
[Environment]::SetEnvironmentVariable('ANDROID_HOME', 'D:\dev\Android\Sdk', 'User')
[Environment]::SetEnvironmentVariable('ANDROID_SDK_ROOT', 'D:\dev\Android\Sdk', 'User')
```

> Tutup dan buka ulang terminal PowerShell setelah mengubah variabel environment agar terbaca.

---

## 3. Install Flutter SDK (ke `D:\dev\flutter`)

Paket `Google.Flutter` **tidak tersedia** di `winget`. Gunakan zip resmi dari Google (terverifikasi saat audit: **Flutter `3.50.3`**, Dart `3.14.3`):

```powershell
# Opsi A (Direkomendasikan): Unduh otomatis rilis stable terbaru dari manifest resmi Google
$rel = Invoke-RestMethod -Uri 'https://storage.googleapis.com/flutter_infra_release/releases/releases_windows.json'
$stableHash = $rel.current_release.stable
$latest = $rel.releases | Where-Object { $_.hash -eq $stableHash } | Select-Object -First 1
$zipUrl = "$($rel.base_url)/$($latest.archive)"
$zipPath = "D:\dev\temp\flutter_windows_$($latest.version)-stable.zip"

Write-Host "Mengunduh Flutter $($latest.version) dari $zipUrl ..."
Invoke-WebRequest -Uri $zipUrl -OutFile $zipPath

Write-Host "Mengekstrak ke D:\dev\flutter ..."
Expand-Archive -Path $zipPath -DestinationPath 'D:\dev' -Force
Remove-Item $zipPath -Force

# Tambahkan D:\dev\flutter\bin ke User PATH
$userPath = [Environment]::GetEnvironmentVariable('Path', 'User')
if ($userPath -notlike '*D:\dev\flutter\bin*') {
  [Environment]::SetEnvironmentVariable('Path', "$userPath;D:\dev\flutter\bin", 'User')
}
$env:Path = "$env:Path;D:\dev\flutter\bin"

flutter --version
```

*Alternatif versi tetap saat audit:* `https://storage.googleapis.com/flutter_infra_release/releases/stable/windows/flutter_windows_3.50.3-stable.zip`

*Alternatif Chocolatey (membutuhkan PowerShell Admin; versi terverifikasi `3.47.9`):*
```powershell
choco install flutter -y
```

---

## 4. Install OpenJDK 17 (Eclipse Temurin)

Terverifikasi di `winget`: `EclipseAdoptium.Temurin.17.JDK` (`17.0.21.102`).

```powershell
winget install --id EclipseAdoptium.Temurin.17.JDK --exact --accept-package-agreements --accept-source-agreements
```

Setelah selesai, buka ulang PowerShell lalu verifikasi & set `JAVA_HOME`:

```powershell
$jdkDir = Get-ChildItem 'C:\Program Files\Eclipse Adoptium' -Directory -Filter 'jdk-17*' |
  Sort-Object Name -Descending | Select-Object -First 1
if ($jdkDir) {
  [Environment]::SetEnvironmentVariable('JAVA_HOME', $jdkDir.FullName, 'User')
  $env:JAVA_HOME = $jdkDir.FullName
  Write-Host "JAVA_HOME = $($jdkDir.FullName)"
}
java -version
javac -version
```

---

## 5. Install Android Studio + Android SDK

Terverifikasi di `winget`: `Google.AndroidStudio` (`2026.2.3.7`).

```powershell
winget install --id Google.AndroidStudio --exact --accept-package-agreements --accept-source-agreements
```

Konfigurasi pertama kali di Android Studio:
1. Buka **Android Studio** → Wizard Setup → pilih **Custom**.
2. Pada **Android SDK Location**, **ubah ke `D:\dev\Android\Sdk`** (bukan `C:\Users\Blu\AppData\Local\Android\Sdk`) supaya `C:\` tidak penuh.
3. Centang:
   - **Android SDK** (API terbaru yang diminta Flutter / minimal API 34+)
   - **Android SDK Command-line Tools (latest)** *(wajib untuk `flutter doctor --android-licenses`)*
   - **Android SDK Platform-Tools** (`adb`)
   - **Android SDK Build-Tools**
   - *(Opsional)* Android Emulator — atau gunakan HP Android fisik dengan USB Debugging untuk menghemat ~5–8 GB ruang disk.
4. Arahkan Flutter ke folder SDK & tambahkan `platform-tools` + `cmdline-tools\latest\bin` ke PATH:

```powershell
flutter config --android-sdk 'D:\dev\Android\Sdk'

$userPath = [Environment]::GetEnvironmentVariable('Path', 'User')
foreach ($p in @('D:\dev\Android\Sdk\platform-tools', 'D:\dev\Android\Sdk\cmdline-tools\latest\bin')) {
  if ($userPath -notlike "*$p*") {
    $userPath = "$userPath;$p"
  }
}
[Environment]::SetEnvironmentVariable('Path', $userPath, 'User')
```

---

## 6. Install Visual Studio Build Tools 2022 (Desktop C++)

Terverifikasi di `winget`: `Microsoft.VisualStudio.2022.BuildTools` (`17.14.47`).

> [!WARNING]
> Mesin ini saat ini memiliki sisa instalasi **Visual Studio Build Tools 2026** (`18.9.2+12120.119`) yang **dibatalkan/tidak lengkap** (`state: 13`, `canceled: 1`). Sebelum memasang VS 2022 Build Tools:
> - Buka **Visual Studio Installer** dari Start Menu, lalu **hapus (Uninstall) / batalkan** entri **Visual Studio Build Tools 2026** yang gagal agar tidak bentrok dan menghemat disk, **atau** selesaikan instalasi workload **Desktop development with C++** di dalamnya bila memang ingin memakai Build Tools 2026.
> - Untuk kompatibilitas paling stabil dengan Flutter Windows, direkomendasikan **VS Build Tools 2022** di bawah ini.

Jalankan dari **PowerShell Administrator** (disarankan arahkan `--installPath` ke `D:\dev\VS2022BuildTools` agar drive `C:\` tetap lega):

```powershell
winget install --id Microsoft.VisualStudio.2022.BuildTools --exact `
  --accept-package-agreements --accept-source-agreements `
  --override "--wait --passive --norestart --installPath D:\dev\VS2022BuildTools --add Microsoft.VisualStudio.Workload.VCTools --includeRecommended"
```

*Alternatif jika ingin memilih komponen lewat GUI Visual Studio Installer:*
- Centang workload **Desktop development with C++**.
- Pastikan komponen wajib Flutter terpilih:
  - **MSVC v143 - VS 2022 C++ x64/x86 build tools**
  - **Windows 10/11 SDK**
  - **C++ CMake tools for Windows**

Catatan: `C:\Program Files (x86)` tetap menyimpan sedikit file shared Windows SDK/Installer (~1–2 GB), sedangkan mayoritas toolchain compiler berada di `D:\dev\VS2022BuildTools`.

---

## 7. Verifikasi dengan `flutter doctor`

Buka **PowerShell baru**, lalu jalankan:

```powershell
flutter config --enable-windows-desktop
flutter doctor --android-licenses
flutter doctor -v
```

Target minimum untuk build My-Lib:
- `[✓] Flutter` (channel stable)
- `[✓] Windows Version`
- `[✓] Android toolchain` (API terpasang & semua lisensi diterima)
- `[✓] Visual Studio - develop Windows apps`
- `[✓] Connected device` (Windows desktop, plus HP Android / emulator jika ingin build & run Android)

*(Checklist Chrome/Web boleh diabaikan karena My-Lib fokus native Android `.apk` & Windows `.exe`.)*

---

## 8. Generate Platform Native & Jalankan Aplikasi (`app/`)

Masuk ke folder `app/` di repositori:

```powershell
cd 'D:\Projek\01 - Coding\My-Lib\app'

# Generate folder native android/ dan windows/ (aman dijalankan bila belum ada)
flutter create --platforms=android,windows --project-name my_lib --org com.mylib .

# Unduh seluruh dependency Dart/Flutter
flutter pub get

# Analisis kode
flutter analyze
```

### Menjalankan dalam Mode Local-Only (tanpa akun / Supabase)
```powershell
flutter run -d windows
# atau di HP Android / emulator:
flutter run -d android
```

### Menjalankan dengan Supabase Sync (Cloud)
```powershell
flutter run -d windows `
  --dart-define=SUPABASE_URL=https://<PROJECT_REF>.supabase.co `
  --dart-define=SUPABASE_ANON_KEY=<YOUR_ANON_KEY>
```

### Build Binary Native Release
```powershell
# Windows (.exe -> build\windows\x64\runner\Release\)
flutter build windows --release

# Android (.apk -> build\app\outputs\flutter-apk\app-release.apk)
flutter build apk --release --split-per-abi
```

---

## 9. Setup Project Supabase (Database & Edge Functions)

> [!CAUTION]
> **Jangan** link atau push migration ke project Supabase lain yang sudah ada (mis. `HotSpot` atau `portoweb`). Buat **project Supabase baru khusus `my-lib`**.

### A. Buat Project Baru di Dashboard Supabase
1. Buka https://supabase.com/dashboard → **New Project** (beri nama `my-lib`, pilih region terdekat seperti `ap-southeast-1` Singapore).
2. Catat **Project Ref**, **Project URL**, dan **Anon Public Key** (Menu **Project Settings → API**).
3. *(Opsional)* Aktifkan **Google Auth Provider** di **Authentication → Providers → Google** jika ingin login Google di layar Login & Sync.

### B. Terapkan Skema Database (`0001_initial_schema.sql`)
**Opsi 1 — Via Supabase CLI (`npx supabase`, terverifikasi v`3.7.0` di npm):**
```powershell
cd 'D:\Projek\01 - Coding\My-Lib'

npx supabase login
npx supabase link --project-ref <PROJECT_REF_MY_LIB>
npx supabase db push
```

**Opsi 2 — Manual lewat SQL Editor di Dashboard Supabase:**
- Buka **SQL Editor** di project `my-lib`, salin isi `supabase/migrations/0001_initial_schema.sql`, lalu klik **Run**.

### C. Deploy Edge Functions (`lookup-isbn` & `gramedia-promos`)
```powershell
cd 'D:\Projek\01 - Coding\My-Lib'

npx supabase functions deploy lookup-isbn --no-verify-jwt
npx supabase functions deploy gramedia-promos --no-verify-jwt
```
*(Hapus flag `--no-verify-jwt` jika Anda ingin mewajibkan JWT login untuk memanggil Edge Function.)*

### D. Opsional: Install Deno untuk Cek Sintaks / Uji Lokal Edge Functions
Terverifikasi di `winget`: `DenoLand.Deno` (`2.9.9`).
```powershell
winget install --id DenoLand.Deno --exact --accept-package-agreements --accept-source-agreements
```
Setelah terpasang:
```powershell
deno check supabase\functions\lookup-isbn\index.ts
deno check supabase\functions\gramedia-promos\index.ts
```

---

## 10. Uji Price Worker (Python 3.14, Zero Dependencies)

Python `3.14.7` sudah terpasang di mesin ini, sehingga `price-worker/price_check.py` dapat langsung diuji tanpa `pip install`:

```powershell
cd 'D:\Projek\01 - Coding\My-Lib'
python price-worker\price_check.py --dry-run
```

Untuk mode sinkronisasi ke Supabase (menyimpan `price_history`, update `wishlist_links`, membuat `notifications`):
```powershell
$env:SUPABASE_URL = 'https://<PROJECT_REF_MY_LIB>.supabase.co'
$env:SUPABASE_SERVICE_ROLE_KEY = '<SERVICE_ROLE_KEY>'
python price-worker\price_check.py
```
> **Jangan pernah** menaruh `SUPABASE_SERVICE_ROLE_KEY` di kode Flutter atau commit ke git.

---

## 11. Troubleshooting Cepat

- **`flutter` tidak dikenali setelah install:** tutup & buka ulang terminal PowerShell, lalu cek `$env:Path -split ';' | Select-String flutter`.
- **Error `Unable to find bundled Java version` / Gradle JDK mismatch:** pastikan `JAVA_HOME` menunjuk ke Temurin JDK 17 dan jalankan `flutter config --jdk-dir="$env:JAVA_HOME"`.
- **Error lisensi Android (`Android license status unknown`):** pastikan **Android SDK Command-line Tools (latest)** terpasang di Android Studio SDK Manager, lalu jalankan ulang `flutter doctor --android-licenses`.
- **Error C++ / MSVC saat `flutter build windows`:** cek status Visual Studio dengan:
  ```powershell
  & "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe" -all -products * -format json
  ```
  Pastikan tidak ada entri `isComplete: false` yang dipakai oleh CMake, dan workload `Microsoft.VisualStudio.Workload.VCTools` sudah terpasang lengkap.
- **Ruang disk `C:\` menipis:** verifikasi bahwa `PUB_CACHE`, `GRADLE_USER_HOME`, `ANDROID_HOME`, dan `ANDROID_SDK_ROOT` semuanya menunjuk ke `D:\dev\...`.
