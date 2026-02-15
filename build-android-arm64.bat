@echo off
rem Cross-compile sepurku_core ke Android arm64-v8a.
rem Prasyarat:
rem   - Android NDK 27 di ANDROID_NDK_HOME (mis. C:\Android\Sdk\ndk\27.0.12077973)
rem   - rustup target add aarch64-linux-android
rem Setelah selesai, salin .so ke android/app/src/main/jniLibs/arm64-v8a/.

if "%ANDROID_NDK_HOME%"=="" (
  echo ANDROID_NDK_HOME tidak di-set.
  echo Install NDK via Android Studio atau choco install android-sdk
  exit /b 1
)

set NDK_LINKER=%ANDROID_NDK_HOME%\toolchains\llvm\prebuilt\windows-x86_64\bin

set CC_aarch64_linux_android=%NDK_LINKER%\aarch64-linux-android21-clang.cmd
set AR_aarch64_linux_android=%NDK_LINKER%\llvm-ar
set RUSTFLAGS=-C linker=%CC_aarch64_linux_android% -L %NDK_LINKER%

cd /d "%~dp0native\core"
cargo build --release --target aarch64-linux-android
if errorlevel 1 exit /b 1

mkdir "%~dp0android\app\src\main\jniLibs\arm64-v8a" 2>nul
copy /Y "%~dp0native\core\target\aarch64-linux-android\release\libsepurku_core.so" ^
       "%~dp0android\app\src\main\jniLibs\arm64-v8a\"
echo Selesai. Jalankan `flutter build apk --release`.
