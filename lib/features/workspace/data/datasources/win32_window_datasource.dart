
import 'dart:ffi';

import 'package:ffi/ffi.dart';
import 'package:win32/win32.dart';

import '../../domain/entities/window_info.dart';

typedef _NativeEnumWindowsProc = Bool Function(
  Pointer<Void> hwnd,
  IntPtr lParam,
);

class Win32WindowDatasource {

  static final List<WindowInfo> _buffer = [];

  static int _selfHwnd = 0;
  static bool _includeCloakedWindows = true;
  static bool _isEnumerating = false;

  IVirtualDesktopManager? _vdm;

  // Controla si esta instancia inicializó COM.
  bool _comInitialized = false;

  // ============================================================
  //: INICIALIZACIÓN COM
  // ============================================================

  /// Inicializa COM si no ha sido inicializado previamente.
  void _initializeCom() {
    if (_comInitialized) return;

    final result = CoInitializeEx(COINIT_APARTMENTTHREADED);

    if (result.isError) {
      throw WindowsException(result);
    }

    _comInitialized = true;
  }



  // ============================================================
  //: ENUMERACIÓN DE VENTANAS
  // ============================================================

  /// Callback utilizado por EnumWindows para enumerar ventanas.
  static bool _enumWindowsProc(
    Pointer<Void> rawPtr,
    int lParam,
  ) {
    try {
      final rawHwnd = rawPtr.address;

      // Ignorar nuestra propia ventana.
      if (rawHwnd == _selfHwnd) return true;

      final hwnd = HWND(rawPtr);

      // Ignorar ventanas no visibles.
      if (!IsWindowVisible(hwnd)) return true;

      // Ignorar ventanas de herramientas.
      final exStyle = GetWindowLongPtr(
        hwnd,
        GWL_EXSTYLE,
      );

      if ((exStyle.value & WS_EX_TOOLWINDOW) != 0) {
        return true;
      }

      // Obtener título.
      final length = GetWindowTextLength(hwnd).value;

      if (length == 0) return true;

      final titlePtr = wsalloc(length + 1);

      String title;

      try {
        GetWindowText(hwnd, titlePtr, length + 1);
        title = titlePtr.toDartString();
      } finally {
        free(titlePtr);
      }

      if (title.trim().isEmpty || title == 'Program Manager') {
        return true;
      }

      // Consultar estado CLOAKED.
      //
      // Las ventanas CLOAKED pueden pertenecer a otros
      // escritorios virtuales.
      if (!_includeCloakedWindows) {
        final cloakedPtr = calloc<DWORD>();

        try {
          DwmGetWindowAttribute(
            hwnd,
            DWMWA_CLOAKED,
            cloakedPtr,
            sizeOf<DWORD>(),
          );

          if (cloakedPtr.value != 0) return true;
        } catch (_) {
          // Si DWM no proporciona el atributo,
          // no descartamos la ventana.
        } finally {
          free(cloakedPtr);
        }
      }

      final processName = _getProcessName(hwnd);
      final isMinimized = IsIconic(hwnd);

      _buffer.add(
        WindowInfo(
          hwnd: rawHwnd,
          title: title,
          processName: processName,
          isMinimized: isMinimized,
        ),
      );
    } catch (_) {
      // No permitir que una excepción de Dart escape
      // hacia el callback nativo.
    }

    return true;
  }



  // ============================================================
  //: INFORMACIÓN DE PROCESOS
  // ============================================================

  /// Obtiene el nombre del proceso asociado a la ventana especificada.
  static String _getProcessName(HWND hwnd) {
    final pidPtr = calloc<DWORD>();

    try {
      GetWindowThreadProcessId(hwnd, pidPtr);

      final pid = pidPtr.value;

      if (pid == 0) return 'app.exe';

      final processResult = OpenProcess(
        PROCESS_QUERY_INFORMATION | PROCESS_VM_READ,
        false,
        pid,
      );

      final hProcess = processResult.value;

      if (hProcess.address == 0) {
        return 'app.exe';
      }

      final pathPtr = wsalloc(MAX_PATH);

      try {
        final len = GetModuleFileNameEx(
          hProcess,
          HMODULE(nullptr),
          pathPtr,
          MAX_PATH,
        ).value;

        if (len == 0) return 'app.exe';

        final fullPath = pathPtr.toDartString();

        return fullPath.split('\\').last;
      } finally {
        free(pathPtr);
        CloseHandle(hProcess);
      }
    } catch (_) {
      return 'app.exe';
    } finally {
      free(pidPtr);
    }
  }



  // ============================================================
  //: ENUMERACIÓN PÚBLICA
  // ============================================================

  /// Obtiene la lista de ventanas abiertas.
  /// 
  /// [showAllDesksWindows] 
  /// * True:  indica si se deben incluir las ventanas de todos los escritorios.
  /// * False: solo se incluyen las ventanas del escritorio actual.
  List<WindowInfo> getOpenWindows({
    bool showAllDesksWindows = false,
  }) {
    if (_isEnumerating) {
      return List<WindowInfo>.from(_buffer);
    }

    _buffer.clear();

    _includeCloakedWindows = showAllDesksWindows;

    // Identificar nuestra ventana si actualmente está
    // en primer plano.
    final foreground = GetForegroundWindow();

    if (foreground.address != 0) {
      final pidPtr = calloc<DWORD>();

      try {
        GetWindowThreadProcessId(foreground, pidPtr);

        if (pidPtr.value == GetCurrentProcessId()) {
          _selfHwnd = foreground.address;
        }
      } finally {
        free(pidPtr);
      }
    }

    _isEnumerating = true;

    try {
      final callback =
          Pointer.fromFunction<_NativeEnumWindowsProc>(
        _enumWindowsProc,
        false,
      );

      EnumWindows(callback.cast(), LPARAM(0));

      // Primero las ventanas no minimizadas.
      _buffer.sort((a, b) {
        if (a.isMinimized == b.isMinimized) return 0;

        return a.isMinimized ? 1 : -1;
      });

      return List<WindowInfo>.from(_buffer);
    } finally {
      _isEnumerating = false;
    }
  }



  // ============================================================
  //: VALIDACIÓN DE VENTANAS
  // ============================================================

  /// Verifica si la ventana especificada es válida.
  bool isWindowValid(int rawHwnd) {
    if (rawHwnd == 0) return false;

    return IsWindow(
      HWND(Pointer.fromAddress(rawHwnd)),
    );
  }



  // ============================================================
  //: ADMINISTRACIÓN DE VENTANAS
  // ============================================================

  /// Minimiza la ventana especificada.
  void minimizeWindow(int rawHwnd) {
    if (!isWindowValid(rawHwnd)) return;

    final hwnd = HWND(Pointer.fromAddress(rawHwnd));

    if (!IsIconic(hwnd)) {
      ShowWindow(hwnd, SW_MINIMIZE);
    }
  }

  /// Restaura y enfoca la ventana especificada.
  bool restoreAndFocusWindow(int rawHwnd) {
    if (rawHwnd == 0) return false;
    final hwnd = HWND(Pointer.fromAddress(rawHwnd));
    if (!IsWindow(hwnd)) return false;

    if (IsIconic(hwnd)) {
      ShowWindow(hwnd, SW_RESTORE);
    } else {
      ShowWindow(hwnd, SW_SHOW);
    }

    // Intento directo si Kurodesk ya posee el permiso de primer plano
    if (SetForegroundWindow(hwnd)) {
      return true;
    }

    final foregroundHwnd = GetForegroundWindow();
    final currentThreadId = GetCurrentThreadId();
    final foregroundThreadId = foregroundHwnd.address != 0
        ? GetWindowThreadProcessId(foregroundHwnd, nullptr)
        : 0;
    final targetThreadId = GetWindowThreadProcessId(hwnd, nullptr);

    var attachedForeground = false;
    var attachedTarget = false;

    try {
      if (foregroundThreadId != 0 && foregroundThreadId != currentThreadId) {
        attachedForeground = AttachThreadInput(
          foregroundThreadId,
          currentThreadId,
          true,
        );
      }

      if (targetThreadId != 0 &&
          targetThreadId != currentThreadId &&
          targetThreadId != foregroundThreadId) {
        attachedTarget = AttachThreadInput(
          targetThreadId,
          currentThreadId,
          true,
        );
      }

      if (SetForegroundWindow(hwnd)) {
        return true;
      }

      // Fallback si Windows bloquea SetForegroundWindow (ej. permisos elevados o bloqueo de foco):
      // eleva temporalmente el orden Z para hacer visible la ventana sin mentir sobre el foco.
      SetWindowPos(
        hwnd,
        HWND_TOP,
        0,
        0,
        0,
        0,
        SWP_NOMOVE |
        SWP_NOSIZE |
        SWP_SHOWWINDOW |
        SWP_NOACTIVATE,
      );

      return SetForegroundWindow(hwnd);
    } finally {
      if (attachedTarget) {
        AttachThreadInput(targetThreadId, currentThreadId, false);
      }
      if (attachedForeground) {
        AttachThreadInput(foregroundThreadId, currentThreadId, false);
      }
    }
  }

  /// Reinicia la instancia de IVirtualDesktopManager.
  void _resetVirtualDesktopManager() {
    final oldVdm = _vdm;
    _vdm = null;

    if (oldVdm != null) {
      try {
        oldVdm.release();
      } catch (_) {
        // La instancia anterior podría estar desconectada.
      }
    }
  }

  /// Verifica si la ventana especificada está minimizada.
  bool isWindowMinimized(int rawHwnd) {
    if (rawHwnd == 0) return false;
    final hwnd = HWND(Pointer.fromAddress(rawHwnd));
    if (!IsWindow(hwnd)) return false;
    return IsIconic(hwnd);
  }



  // ============================================================
  //: ESCRITORIOS VIRTUALES - COM
  // ============================================================

  /// Obtiene una instancia de IVirtualDesktopManager si está disponible.
  IVirtualDesktopManager? get _virtualDesktopManager {
    if (_vdm != null) return _vdm;

    try {
      _initializeCom();

      _vdm = createInstance<IVirtualDesktopManager>(
        VirtualDesktopManager,
      );
      return _vdm;

    } catch (_) {
      // COM no disponible o clase no registrada.
      return null;
    }
  }



  // ============================================================
  //: IDENTIFICACIÓN DE NUESTRA VENTANA
  // ============================================================

  /// Obtiene el handle de la ventana actual si es nuestra.
  int getSelfWindowHandle() {
    final foreground = GetForegroundWindow();

    if (foreground.address != 0) {
      final pidPtr = calloc<DWORD>();

      try {
        GetWindowThreadProcessId(foreground, pidPtr);

        final isSelf = pidPtr.value == GetCurrentProcessId();

        if (isSelf) {
          _selfHwnd = foreground.address;
          return foreground.address;
        }
      } finally {
        free(pidPtr);
      }
    }

    return _selfHwnd;
  }



  // ============================================================
  //: OBTENER ESCRITORIO DE UNA VENTANA
  // ============================================================

  /// Obtiene el ID del escritorio virtual al que pertenece la ventana especificada.
  String? getWindowDesktopId(int rawHwnd) {
    if (rawHwnd == 0 || !isWindowValid(rawHwnd)) {
      return null;
    }

    final vdm = _virtualDesktopManager;

    if (vdm == null) return null;

    Pointer<GUID>? guidPtr;

    try {
      guidPtr = vdm.getWindowDesktopId(
        HWND(Pointer.fromAddress(rawHwnd)),
      );

      if (guidPtr == nullptr) return null;

      return guidPtr.ref.toString();
    } catch (_) {
      _resetVirtualDesktopManager();
      return null;
    } finally {
      if (guidPtr != null && guidPtr != nullptr) {
        free(guidPtr);
      }
    }
  }



  // ============================================================
  //: MOVER VENTANA A OTRO ESCRITORIO
  // ============================================================

  /// Mueve la ventana especificada a otro escritorio virtual.
  bool moveWindowToDesktop( int rawHwnd, String desktopGuidString ) {
    if (rawHwnd == 0 || !isWindowValid(rawHwnd)) {
      return false;
    }

    final vdm = _virtualDesktopManager;
    if (vdm == null) return false;

    final guidPtr = calloc<GUID>();

    try {
      guidPtr.ref.setGUID(desktopGuidString);

      vdm.moveWindowToDesktop(
        HWND(Pointer.fromAddress(rawHwnd)),
        guidPtr,
      );

      return true;
    } catch (_) {
      _resetVirtualDesktopManager();
      return false;
    } finally {
      free(guidPtr);
    }
  }



  // ============================================================
  //: LIBERACIÓN DE RECURSOS
  // ============================================================

  /// Libera los recursos utilizados por el datasource, incluyendo la referencia COM y la inicialización de COM.
  void dispose() {
    // Liberar la referencia COM.
    if (_vdm != null) {
      _vdm!.release();
      _vdm = null;
    }

    // COM debe desinicializarse en el mismo hilo
    // en el que se inicializó.
    if (_comInitialized) {
      CoUninitialize();
      _comInitialized = false;
    }
  }
}
