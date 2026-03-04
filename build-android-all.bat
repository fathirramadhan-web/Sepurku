@echo off
rem Cross-compile sepurku_core untuk semua ABI Android.
rem Prasyarat:
rem   - Android NDK 27 di ANDROID_NDK_HOME
rem   - rustup target add aarch64-linux-android armv7-linux-androideabi i686-linux-android x86_64-linux-android
rem   - RUSTUP_HOME + CARGO_HOME menunjuk toolchain aktif (mis. H:\rustup / H:\cargo)
rem Setelah selesai, .so otomatis disalin ke jniLibs masing-masing.

if "%ANDROID_NDK_HOME%"=="" (
  echo ANDROID_NDK_HOME tidak di-set.
  exit /b 1
)

set NDK_LINKER=%ANDROID_NDK_HOME%\toolchains\llvm\prebuilt\windows-x86_64\bin

rem ===== arm64-v8a =====
set CC_aarch64_linux_android=%NDK_LINKER%\aarch64-linux-android21-clang.cmd
set AR_aarch64_linux_android=%NDK_LINKER%\llvm-ar
set RUSTFLAGS=-C linker=%CC_aarch64_linux_android% -L %NDK_LINKER%
pushd "%~dp0native\core"
cargo build --release --target aarch64-linux-android
if errorlevel 1 popd & exit /b 1
popd
call :copyso aarch64-linux-android arm64-v8a
if errorlevel 1 exit /b 1

rem ===== armeabi-v7a =====
set CC_armv7_linux_androideabi=%NDK_LINKER%\armv7a-linux-androideabi21-clang.cmd
set AR_armv7_linux_androideabi=%NDK_LINKER%\llvm-ar
set RUSTFLAGS=-C linker=%CC_armv7_linux_androideabi% -L %NDK_LINKER%
pushd "%~dp0native\core"
cargo build --release --target armv7-linux-androideabi
if errorlevel 1 popd & exit /b 1
popd
call :copyso armv7-linux-androideabi armeabi-v7a
if errorlevel 1 exit /b 1

rem ===== x86_64 =====
set CC_x86_64_linux_android=%NDK_LINKER%\x86_64-linux-android21-clang.cmd
set AR_x86_64_linux_android=%NDK_LINKER%\llvm-ar
set RUSTFLAGS=-C linker=%CC_x86_64_linux_android% -L %NDK_LINKER%
pushd "%~dp0native\core"
cargo build --release --target x86_64-linux-android
if errorlevel 1 popd & exit /b 1
popd
call :copyso x86_64-linux-android x86_64
if errorlevel 1 exit /b 1

rem ===== x86 (i686) =====
set CC_i686_linux_android=%NDK_LINKER%\i686-linux-android21-clang.cmd
set AR_i686_linux_android=%NDK_LINKER%\llvm-ar
set RUSTFLAGS=-C linker=%CC_i686_linux_android% -L %NDK_LINKER%
pushd "%~dp0native\core"
cargo build --release --target i686-linux-android
if errorlevel 1 popd & exit /b 1
popd
call :copyso i686-linux-android x86
if errorlevel 1 exit /b 1

echo.
echo Semua ABI selesai. Jalankan `flutter build apk --release`.
exit /b 0

:copyso
set SRC_TARGET=%~1
set DST_ABI=%~2
mkdir "%~dp0android\app\src\main\jniLibs\%DST_ABI%" 2>nul
copy /Y "%~dp0native\core\target\%SRC_TARGET%\release\libsepurku_core.so" ^
       "%~dp0android\app\src\main\jniLibs\%DST_ABI%\" >nul
if errorlevel 1 (echo Gagal salin %DST_ABI% & exit /b 1)
echo [OK] %DST_ABI%
exit /b 0
