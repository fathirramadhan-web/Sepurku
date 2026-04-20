import 'dart:convert';
import 'dart:ffi';
import 'dart:io';
import 'package:ffi/ffi.dart';

/// Bridge Rust core. Satu fungsi FFI: tk_call(json) -> json, tk_free(ptr).
class TkCore {
  TkCore._(DynamicLibrary lib)
      : _call = lib.lookupFunction<Pointer<Char> Function(Pointer<Char>),
            Pointer<Char> Function(Pointer<Char>)>('tk_call'),
        _free = lib
            .lookupFunction<Void Function(Pointer<Char>), void Function(Pointer<Char>)>(
                'tk_free');

  final Pointer<Char> Function(Pointer<Char>) _call;
  final void Function(Pointer<Char>) _free;

  static TkCore? _instance;

  /// Load library yang sudah di-bundle (Android pakai loader jniLibs; host dev
  /// pakai nama file langsung atau fallback ke target/release). [overridePath] dipakai test host.
  static TkCore instance([String? overridePath]) {
    if (_instance != null) return _instance!;
    final DynamicLibrary lib;
    if (overridePath != null) {
      lib = DynamicLibrary.open(overridePath);
    } else if (Platform.isAndroid || Platform.isIOS) {
      lib = DynamicLibrary.open('libsepurku_core.so');
    } else if (Platform.isWindows) {
      lib = _openDesktopLib('sepurku_core.dll');
    } else if (Platform.isMacOS) {
      lib = _openDesktopLib('libsepurku_core.dylib');
    } else {
      lib = _openDesktopLib('libsepurku_core.so');
    }
    _instance = TkCore._(lib);
    return _instance!;
  }

  static DynamicLibrary _openDesktopLib(String fileName) {
    try {
      return DynamicLibrary.open(fileName);
    } catch (_) {
      final candidate = File('native/core/target/release/$fileName');
      if (candidate.existsSync()) {
        return DynamicLibrary.open(candidate.absolute.path);
      }
      rethrow;
    }
  }

  /// Panggil operasi core. Aman terhadap byte UTF-8 multi-byte di semua ABI (signed/unsigned char).
  Map<String, dynamic> call(String op, Map<String, dynamic> args) {
    final reqPtr = jsonEncode({'op': op, 'args': args}).toNativeUtf8();
    try {
      final resultPtr = _call(reqPtr.cast<Char>());
      if (resultPtr == nullptr) {
        throw TkCoreError('null response from native core');
      }
      final String resultJson;
      try {
        resultJson = resultPtr.cast<Utf8>().toDartString();
      } finally {
        _free(resultPtr);
      }
      final response = jsonDecode(resultJson) as Map<String, dynamic>;
      if (response['ok'] == true) {
        return (response['data'] as Map<String, dynamic>?) ?? {};
      }
      throw TkCoreError((response['error'] as String?) ?? 'unknown error');
    } finally {
      malloc.free(reqPtr);
    }
  }
}

class TkCoreError implements Exception {
  TkCoreError(this.message);
  final String message;
  @override
  String toString() => 'TkCoreError: $message';
}
