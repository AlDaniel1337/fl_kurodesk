import 'dart:ffi';
import 'package:ffi/ffi.dart';
import 'package:win32/win32.dart';



typedef AudioErrorCallback = void Function(
  Object error,
  StackTrace stackTrace,
);



class _SavedSessionVolume {
  final int pid;
  final double volume;

  const _SavedSessionVolume({
    required this.pid,
    required this.volume,
  });
}



class Win32AudioDataSource {
  Win32AudioDataSource({this.onError});

  /// Callback opcional para recibir errores sin utilizar print.
  final AudioErrorCallback? onError;

  /// Volumen original de cada sesión modificada.
  final Map<String, _SavedSessionVolume> _savedVolumes = {};

  /// Procesos que actualmente deben tener volumen cero.
  Set<int> _desiredPids = {};

  bool _initializeCom() {
    if (isComInitialized) return false;

    final result = CoInitializeEx(COINIT_MULTITHREADED);

    if (FAILED(result)) {
      throw StateError(
        'No se pudo inicializar COM. HRESULT: $result',
      );
    }

    // S_OK y S_FALSE requieren CoUninitialize.
    return true;
  }

  void _reportError(Object error, StackTrace stackTrace) {
    try {
      onError?.call(error, stackTrace);
    } catch (_) {
      // Un error del callback no debe interrumpir
      // el procesamiento de las sesiones.
    }
  }

  int getProcessId(int rawHwnd) {
    if (rawHwnd == 0) return 0;

    final hwnd = HWND(Pointer.fromAddress(rawHwnd));

    if (!IsWindow(hwnd)) return 0;

    final pidPtr = calloc<DWORD>();

    try {
      GetWindowThreadProcessId(hwnd, pidPtr);
      return pidPtr.value;
    } finally {
      free(pidPtr);
    }
  }

  /// Actualiza los procesos que deben tener volumen cero.
  void syncMutedProcesses(Set<int> desiredPids) {
    _desiredPids = desiredPids.where((pid) => pid != 0).toSet();

    _syncSessionVolumes();
  }

  /// Permite controlar individualmente un proceso.
  void setProcessMute(int pid, bool mute) {
    if (pid == 0) return;

    if (mute) {
      _desiredPids.add(pid);
    } else {
      _desiredPids.remove(pid);
    }

    _syncSessionVolumes();
  }

  /// Restaura todas las sesiones controladas.
  void unmuteAllTracked() {
    _desiredPids.clear();
    _syncSessionVolumes();
  }

  void _syncSessionVolumes() {
    final initializedCom = _initializeCom();

    IMMDeviceEnumerator? enumerator;
    IMMDeviceCollection? devices;

    try {
      enumerator = createInstance<IMMDeviceEnumerator>(
        MMDeviceEnumerator,
      );

      devices = enumerator.enumAudioEndpoints(
        eRender,
        DEVICE_STATE_ACTIVE,
      );

      if (devices == null) {
        throw StateError(
          'No se pudieron enumerar los dispositivos de salida.',
        );
      }

      final deviceCount = devices.getCount();

      for (var deviceIndex = 0;
          deviceIndex < deviceCount;
          deviceIndex++) {
        IMMDevice? device;
        IAudioSessionManager2? manager;
        IAudioSessionEnumerator? sessions;

        try {
          device = devices.item(deviceIndex);

          if (device == null) continue;

          manager = device.activate<IAudioSessionManager2>(
            CLSCTX_ALL,
            nullptr,
          );

          sessions = manager.getSessionEnumerator();

          if (sessions == null) continue;

          final sessionCount = sessions.getCount();

          for (var sessionIndex = 0;
              sessionIndex < sessionCount;
              sessionIndex++) {
            IAudioSessionControl? control;
            IAudioSessionControl2? control2;
            ISimpleAudioVolume? volume;

            Pointer<Utf16>? sessionId;

            try {
              control = sessions.getSession(sessionIndex);

              if (control == null) continue;
              control2 = control.queryInterface<IAudioSessionControl2>();
              final pid = control2.getProcessId();
              if (pid == 0) continue;

              sessionId = control2.getSessionInstanceIdentifier();

              if (sessionId == null || sessionId.address == 0) {
                continue;
              }

              final sessionKey = sessionId.toDartString();

              if (sessionKey.isEmpty) continue;

              volume = control.queryInterface<ISimpleAudioVolume>();

              // Evita reutilizar el volumen guardado si el PID
              // asociado al identificador de sesión es diferente.
              var saved = _savedVolumes[sessionKey];

              if (saved != null && saved.pid != pid) {
                _savedVolumes.remove(sessionKey);
                saved = null;
              }

              if (_desiredPids.contains(pid)) {
                if (saved == null) {
                  final originalVolume = volume.getMasterVolume();

                  saved = _SavedSessionVolume(
                    pid: pid,
                    volume: originalVolume,
                  );

                  _savedVolumes[sessionKey] = saved;
                }

                volume.setMasterVolume(0.0, nullptr);
              } else if (saved != null) {
                volume.setMasterVolume(saved.volume, nullptr);

                _savedVolumes.remove(sessionKey);
              }
            } catch (error, stackTrace) {
              _reportError(error, stackTrace);
            } finally {
              if (sessionId != null && sessionId.address != 0) {
                CoTaskMemFree(sessionId.cast());
              }

              volume?.release();
              control2?.release();
              control?.release();
            }
          }
        } catch (error, stackTrace) {
          _reportError(error, stackTrace);
        } finally {
          sessions?.release();
          manager?.release();
          device?.release();
        }
      }
    } finally {
      devices?.release();
      enumerator?.release();

      if (initializedCom) {
        CoUninitialize();
      }
    }
  }

  void dispose() {
    unmuteAllTracked();
  }
}