
import 'dart:ffi';

import 'package:ffi/ffi.dart';
import 'package:flutter/scheduler.dart';
import 'package:win32/win32.dart';

typedef HotkeyTriggeredCallback = void Function(String groupId);
typedef HotkeyErrorCallback = void Function(
  Object error,
  StackTrace stackTrace,
);

class Win32GlobalHotkeyDatasource {
  static Win32GlobalHotkeyDatasource? _instance;
  static const int _cooldownMs = 220;

  HWND? _messageHwnd;
  NativeCallable<WNDPROC>? _wndProcCallable;

  final Map<int, String> _idToGroupId = {};
  int _lastTriggerMs = 0;
  HotkeyTriggeredCallback? onHotkeyTriggered;
  final HotkeyErrorCallback? onError;

  late final String _className;

  bool _isDisposed = false;

  Win32GlobalHotkeyDatasource({
    this.onHotkeyTriggered,
    this.onError,
  }) {
    if (_instance != null) {
      throw StateError(
        'Ya existe una instancia de Win32GlobalHotkeyDatasource.',
      );
    }

    _instance = this;

    try {
      _initMessageWindow();
    } catch (_) {
      _wndProcCallable?.close();
      _wndProcCallable = null;
      _instance = null;
      rethrow;
    }
  }

  // ---------------------------------------------------------------------------
  // Manejo de errores
  // ---------------------------------------------------------------------------

  void _reportError(Object error, StackTrace stackTrace) {
    try {
      onError?.call(error, stackTrace);
    } catch (_) {
      // Los errores del callback no deben propagarse.
    }
  }

  // ---------------------------------------------------------------------------
  // Inicialización de la ventana de mensajes
  // ---------------------------------------------------------------------------

  void _initMessageWindow() {
    _className =
        'KurodeskHotkeyListener_${identityHashCode(this)}';

    final classNamePtr = _className.toNativeUtf16();

    final callable = NativeCallable<WNDPROC>.isolateLocal(
      _wndProc,
      exceptionalReturn: 0,
    );

    _wndProcCallable = callable;

    final wc = calloc<WNDCLASSEX>();

    try {
      final moduleResult = GetModuleHandle(null);

      if (moduleResult.value.isNull) {
        throw WindowsException(
          moduleResult.error.toHRESULT(),
        );
      }

      final hInstance = HINSTANCE(moduleResult.value);

      wc.ref
        ..cbSize = sizeOf<WNDCLASSEX>()
        ..lpfnWndProc = callable.nativeFunction
        ..hInstance = hInstance
        ..lpszClassName = PWSTR(classNamePtr);

      final classResult = RegisterClassEx(wc);

      if (classResult.value == 0) {
        throw WindowsException(
          classResult.error.toHRESULT(),
        );
      }

      final windowResult = CreateWindowEx(
        WINDOW_EX_STYLE(0),
        PCWSTR(classNamePtr),
        PCWSTR(classNamePtr),
        WINDOW_STYLE(0),
        0,
        0,
        0,
        0,
        HWND_MESSAGE,
        HMENU(nullptr),
        hInstance,
        nullptr,
      );

      if (windowResult.value.isNull) {
        throw WindowsException(
          windowResult.error.toHRESULT(),
        );
      }

      _messageHwnd = windowResult.value;

      if (windowResult.value.isNull) {
        throw WindowsException(
          windowResult.error.toHRESULT(),
        );
      }

      _messageHwnd = windowResult.value;
    } finally {
      free(wc);
      free(classNamePtr);
    }
  }

  // ---------------------------------------------------------------------------
  // Procedimiento de ventana
  // ---------------------------------------------------------------------------

  static int _wndProc(
    Pointer<NativeType> hwnd,
    int uMsg,
    int wParam,
    int lParam,
  ) {
    final instance = _instance;

    if (uMsg == WM_HOTKEY && instance != null) {
      if (!instance._isDisposed) {
        final nowMs = DateTime.now().millisecondsSinceEpoch;
        if (nowMs - instance._lastTriggerMs < _cooldownMs) {
          return 0;
        }

        final groupId = instance._idToGroupId[wParam];
        if (groupId != null) {
          try {
            instance._lastTriggerMs = nowMs;
            instance.onHotkeyTriggered?.call(groupId);
            SchedulerBinding.instance.scheduleFrame();
          } catch (error, stackTrace) {
            instance._reportError(error, stackTrace);
          }
        }
      }

      return 0;
    }

    return DefWindowProc(
      HWND(hwnd),
      uMsg,
      WPARAM(wParam),
      LPARAM(lParam),
    );
  }

  // ---------------------------------------------------------------------------
  // Sincronización de atajos
  // ---------------------------------------------------------------------------

  void syncHotkeys({
    required bool enabled,
    required Map<String, int> groupIdToVkCode,
  }) {
    _ensureNotDisposed();

    unregisterAll();

    if (_idToGroupId.isNotEmpty) {
      throw StateError(
        'No se pudieron liberar todos los atajos anteriores.',
      );
    }

    if (!enabled || _messageHwnd == null) return;

    var hotkeyId = 1;

    for (final entry in groupIdToVkCode.entries) {
      final currentId = hotkeyId++;

      try {
        final result = RegisterHotKey(
          _messageHwnd!,
          currentId,
          MOD_NOREPEAT,
          entry.value,
        );

        if (!result.value) {
          _reportError(
            WindowsException(result.error.toHRESULT()),
            StackTrace.current,
          );

          continue;
        }

        _idToGroupId[currentId] = entry.key;
      } catch (error, stackTrace) {
        _reportError(error, stackTrace);
      }
    }
  }

  // ---------------------------------------------------------------------------
  // Liberar atajos
  // ---------------------------------------------------------------------------

  void unregisterAll() {
    if (_messageHwnd == null) return;

    final registeredIds = _idToGroupId.keys.toList();

    for (final id in registeredIds) {
      try {
        final result = UnregisterHotKey(
          _messageHwnd!,
          id,
        );

        if (result.value) {
          _idToGroupId.remove(id);
        } else {
          _reportError(
            WindowsException(result.error.toHRESULT()),
            StackTrace.current,
          );
        }
      } catch (error, stackTrace) {
        _reportError(error, stackTrace);
      }
    }
  }

  // ---------------------------------------------------------------------------
  // Validación del ciclo de vida
  // ---------------------------------------------------------------------------

  void _ensureNotDisposed() {
    if (_isDisposed) {
      throw StateError(
        'Win32GlobalHotkeyDatasource ya fue liberado.',
      );
    }
  }

  // ---------------------------------------------------------------------------
  // Liberación de recursos
  // ---------------------------------------------------------------------------

  void dispose() {
    if (_isDisposed) return;

    unregisterAll();

    // Si no se pudieron liberar los atajos, no destruimos
    // la ventana que los tiene asociados.
    if (_idToGroupId.isNotEmpty) return;

    if (_messageHwnd != null) {
      try {
        final result = DestroyWindow(_messageHwnd!);

        if (!result.value) {
          _reportError(
            WindowsException(result.error.toHRESULT()),
            StackTrace.current,
          );

          return;
        }

        _messageHwnd = null;
      } catch (error, stackTrace) {
        _reportError(error, stackTrace);
        return;
      }
    }

    _isDisposed = true;

    _wndProcCallable?.close();
    _wndProcCallable = null;

    if (_instance == this) {
      _instance = null;
    }
  }
}
