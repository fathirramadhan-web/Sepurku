import 'dart:convert';
import 'dart:ffi';
import 'dart:io';
import 'dart:typed_data';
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
  /// pakai nama file langsung). [overridePath] dipakai test host.
  static TkCore instance([String? overridePath]) {
    if (_instance != null) return _instance!;
    final DynamicLibrary lib;
    if (overridePath != null) {
      lib = DynamicLibrary.open(overridePath);
    } else if (Platform.isAndroid || Platform.isIOS) {
      lib = DynamicLibrary.open('libsepurku_core.so');
    } else if (Platform.isWindows) {
      lib = DynamicLibrary.open('sepurku_core.dll');
    } else if (Platform.isMacOS) {
      lib = DynamicLibrary.open('libsepurku_core.dylib');
    } else {
      lib = DynamicLibrary.open('libsepurku_core.so');
    }
    _instance = TkCore._(lib);
    return _instance!;
  }

  /// Panggil operasi core. Aman: hasil Rust di-CString lalu di-free sebelum parse.
  Map<String, dynamic> call(String op, Map<String, dynamic> args) {
    final request = utf8.encode(jsonEncode({'op': op, 'args': args}));
    final reqBuf = callocAndWrite(request);
    final resultPtr = _call(reqBuf);
    final resultBytes = _readCString(resultPtr);
    _free(resultPtr);
    callocFree(reqBuf);
    final response = jsonDecode(utf8.decode(resultBytes)) as Map<String, dynamic>;
    if (response['ok'] == true) {
      return (response['data'] as Map<String, dynamic>?) ?? {};
    }
    throw TkCoreError((response['error'] as String?) ?? 'unknown error');
  }

  Pointer<Char> callocAndWrite(List<int> bytes) {
    final mem = malloc.allocate<Char>(bytes.length + 1);
    final view = Uint8List.fromList(bytes);
    for (var i = 0; i < view.length; i++) {
      mem[i] = view[i];
    }
    mem[view.length] = 0;
    return mem;
  }

  List<int> _readCString(Pointer<Char> p) {
    final list = <int>[];
    var i = 0;
    while (true) {
      final b = p[i];
      if (b == 0) break;
      list.add(b);
      i++;
    }
    return list;
  }

  void callocFree(Pointer<Char> p) => malloc.free(p);
}

class TkCoreError implements Exception {
  TkCoreError(this.message);
  final String message;
  @override
  String toString() => 'TkCoreError: $message';
}
