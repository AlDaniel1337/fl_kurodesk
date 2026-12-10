
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kurodesk/features/hotkeys/data/datasources/win32_global_hotkey_datasource.dart';
import 'package:kurodesk/features/workspace/data/datasources/win32_audio_datasource.dart';

import '../../data/datasources/win32_window_datasource.dart';
import '../../domain/entities/workspace_group.dart';
import 'workspace_event.dart';
import 'workspace_state.dart';

class WorkspaceBloc extends Bloc<WorkspaceEvent, WorkspaceState> {
  final Win32WindowDatasource _win32;
  final Win32AudioDataSource _audio;
  final Win32GlobalHotkeyDatasource _hotkeys;

  WorkspaceBloc(this._win32, this._audio, this._hotkeys)
      : super(
          const WorkspaceState(
            groups: [
              WorkspaceGroup(id: '1', name: 'A'),
            ],
            activeGroupId: '1',
          ),
        ) {

    // _hotkeys.onHotkeyTriggered = (groupId) => add(ActivateWorkspaceGroupEvent(groupId));
    _hotkeys.onHotkeyTriggered = (groupId) => add(TriggerGroupHotkeyEvent(groupId));
    
    on<RefreshOpenWindowsEvent>(_onRefreshWindows);
    on<CreateWorkspaceGroupEvent>(_onCreateGroup);
    on<ActivateWorkspaceGroupEvent>(_onActivateGroup);
    on<ToggleWindowInGroupEvent>(_onToggleWindow);
    on<MinimizeActiveGroupEvent>(_onMinimizeActive);
    on<RestoreActiveGroupEvent>(_onRestoreActive);
    on<RenameWorkspaceGroupEvent>(_onRenameGroup);
    on<DeleteWorkspaceGroupEvent>(_onDeleteGroup);
    on<ReorderWorkspaceGroupsEvent>(_onReorderGroups);
    on<TogglePinWorkspaceGroupEvent>(_onTogglePinGroup);
    on<ToggleQuickSwitchEvent>(_onToggleQuickSwitch);
    on<ToggleWindowMuteRuleEvent>(_onToggleWindowMuteRule);
    on<ToggleHotkeysEnabledEvent>(_onToggleHotkeysEnabled);
    on<SetGroupShortcutEvent>(_onSetGroupShortcut);
    on<ToggleShowAllGroupInMediumModeEvent>(_onToggleShowAllGroupInMediumMode);
    on<TriggerGroupHotkeyEvent>(_onTriggerGroupHotkey);
  }



  //: Manejo de errores

  /// Reporta un error al BLoC, que puede ser manejado por el `BlocObserver`.
  void _reportError(Object error, StackTrace stackTrace) {
    addError(error, stackTrace);
  }

  /// Ejecuta una acción que puede lanzar excepciones, reportando cualquier error al BLoC.
  void _runWindowAction(void Function() action) {
    try {
      action();
    } catch (error, stackTrace) {
      _reportError(error, stackTrace);
    }
  }

  /// Verifica si una ventana es válida, reportando cualquier error al BLoC.
  bool _isWindowValid(int hwnd) {
    try {
      return _win32.isWindowValid(hwnd);
    } catch (error, stackTrace) {
      _reportError(error, stackTrace);

      // Si no podemos comprobar la ventana, la conservamos.
      return true;
    }
  }



  //: Utilidades

  /// Elimina de cada grupo las ventanas que ya no existen.
  List<WorkspaceGroup> _purgeClosedWindows(
    List<WorkspaceGroup> groups,
  ) {
    return groups.map((group) {
      final validWindows = group.windows
          .where((window) => _isWindowValid(window.hwnd))
          .toList();

      if (validWindows.length == group.windows.length) {
        return group;
      }

      return group.copyWith(windows: validWindows);
    }).toList();
  }

  /// Genera un nombre único para un nuevo grupo de trabajo, basado en letras A-Z.
  String _nextGroupName() {
    final existingNames = state.groups
        .map((group) => group.name)
        .toSet();

    for (var i = 0; i < 26; i++) {
      final name = String.fromCharCode(65 + i);

      if (!existingNames.contains(name)) {
        return name;
      }
    }

    return 'Group ${state.groups.length + 1}';
  }

  /// Intenta obtener un valor de una acción, reportando cualquier error al BLoC.
  T? _tryGetValue<T>(T Function() action) {
    try {
      return action();
    } catch (error, stackTrace) {
      _reportError(error, stackTrace);
      return null;
    }
  }

  //: Activación de ventanas

  /// Activa las ventanas de un grupo de trabajo, minimizando las demás.
  void _activateGroupWindows(
    List<WorkspaceGroup> groups,
    WorkspaceGroup targetGroup,
  ) {
    final targetHwnds = targetGroup.windows
        .map((window) => window.hwnd)
        .toSet();

    // Minimizar ventanas de los demás grupos.
    for (final group in groups) {
      if (group.id == targetGroup.id) continue;

      for (final window in group.windows) {
        if (targetHwnds.contains(window.hwnd)) continue;

        _runWindowAction(
          () => _win32.minimizeWindow(window.hwnd),
        );
      }
    }

    // Restaurar y enfocar ventanas del grupo destino.
    for (final window in targetGroup.windows) {
      if (targetGroup.desktopId != null) {
        _runWindowAction(
          () => _win32.moveWindowToDesktop(
            window.hwnd,
            targetGroup.desktopId!,
          ),
        );
      }

      _runWindowAction(
        () => _win32.restoreAndFocusWindow(window.hwnd),
      );
    }
  }

  //: Actualizar ventanas abiertas

  /// Actualiza la lista de ventanas abiertas y sincroniza el audio según el grupo activo.
  void _onRefreshWindows(
    RefreshOpenWindowsEvent event,
    Emitter<WorkspaceState> emit,
  ) {
    try {
      final cleanedGroups = _purgeClosedWindows(state.groups);
      final windows = _win32.getOpenWindows();

      _syncAudioForActiveGroup(
        cleanedGroups,
        state.activeGroupId,
      );

      emit(
        state.copyWith(
          groups: cleanedGroups,
          openWindows: windows,
        ),
      );
    } catch (error, stackTrace) {
      _reportError(error, stackTrace);
    }
  }



  //: Crear grupo

  /// Crea un nuevo grupo de trabajo y actualiza el estado del BLoC.
  void _onCreateGroup(
    CreateWorkspaceGroupEvent event,
    Emitter<WorkspaceState> emit,
  ) {
    final currentDesktopId = _tryGetValue(
      () => _win32.getWindowDesktopId(
        _win32.getSelfWindowHandle(),
      ),
    );

    final newGroup = WorkspaceGroup(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      name: _nextGroupName(),
      desktopId: currentDesktopId,
    );

    final updatedGroups = [
      ...state.groups,
      newGroup,
    ];

    _activateGroupWindows(
      updatedGroups,
      newGroup,
    );

    _syncAudioForActiveGroup(
      updatedGroups,
      newGroup.id,
    );

    emit(
      state.copyWith(
        groups: updatedGroups,
        activeGroupId: newGroup.id,
      ),
    );
  }



  //: Activar grupo

  /// Activa un grupo de trabajo específico y actualiza el estado del BLoC.
  void _onActivateGroup(
    ActivateWorkspaceGroupEvent event,
    Emitter<WorkspaceState> emit,
  ) {
    
    final cleanedGroups = _purgeClosedWindows(state.groups);
    final targetIndex = cleanedGroups.indexWhere(
      (group) => group.id == event.groupId,
    );
    if (targetIndex == -1) return;

    final targetGroup = cleanedGroups[targetIndex];

    _activateGroupWindows(
      cleanedGroups,
      targetGroup,
    );

    _syncAudioForActiveGroup(
      cleanedGroups,
      targetGroup.id,
    );

    emit(
      state.copyWith(
        groups: cleanedGroups,
        activeGroupId: targetGroup.id,
        clearPrevious: state.previousGroupId == targetGroup.id,
      ),
    );
  }



  //: Eliminar grupo

  /// Elimina un grupo de trabajo y actualiza el estado del BLoC.
  void _onDeleteGroup(
    DeleteWorkspaceGroupEvent event,
    Emitter<WorkspaceState> emit,
  ) {
    if (state.groups.length <= 1) return;

    final index = state.groups.indexWhere(
      (group) => group.id == event.groupId,
    );

    if (index == -1) return;

    // final deletedGroup = state.groups[index];
    final wasActive = state.activeGroupId == event.groupId;

    final updatedGroups = List<WorkspaceGroup>.from(state.groups)
      ..removeAt(index);

    final nextActiveId = wasActive
        ? updatedGroups[
            (index - 1).clamp(0, updatedGroups.length - 1)
          ].id
        : state.activeGroupId;

    // if (wasActive) {
    //   // Minimizar las ventanas del grupo eliminado.
    //   for (final window in deletedGroup.windows) {
    //     _runWindowAction(
    //       () => _win32.minimizeWindow(window.hwnd),
    //     );
    //   }

    //   // Activar las ventanas del nuevo grupo activo.
    //   final nextActiveGroup = updatedGroups.firstWhere(
    //     (group) => group.id == nextActiveId,
    //   );

    //   // Si el grupo activo cambia, activar sus ventanas.
    //   _activateGroupWindows(
    //     updatedGroups,
    //     nextActiveGroup,
    //   );
    // }

    _syncAudioForActiveGroup(
      updatedGroups,
      nextActiveId,
    );

    _syncHotkeys(
      updatedGroups,
      state.isHotkeysEnabled,
    );

    emit(
      state.copyWith(
        groups: updatedGroups,
        activeGroupId: nextActiveId,
        clearPinned: state.pinnedGroupId == event.groupId,
        clearPrevious: state.previousGroupId == event.groupId,
      ),
    );
  }



  //: Renombrar grupo

  /// Renombra un grupo de trabajo y actualiza el estado del BLoC.
  void _onRenameGroup(
    RenameWorkspaceGroupEvent event,
    Emitter<WorkspaceState> emit,
  ) {
    final trimmedName = event.newName.trim();

    if (trimmedName.isEmpty) return;

    final groupExists = state.groups.any(
      (group) => group.id == event.groupId,
    );

    if (!groupExists) return;

    final updatedGroups = state.groups.map((group) {
      if (group.id != event.groupId) return group;

      return group.copyWith(name: trimmedName);
    }).toList();

    emit(
      state.copyWith(groups: updatedGroups),
    );
  }



  //: Reordenar grupos

  /// Reordena los grupos de trabajo y actualiza el estado del BLoC.
  void _onReorderGroups(
    ReorderWorkspaceGroupsEvent event,
    Emitter<WorkspaceState> emit,
  ) {
    final updatedGroups = List<WorkspaceGroup>.from(state.groups);

    if (event.oldIndex < 0 ||
        event.oldIndex >= updatedGroups.length ||
        event.newIndex < 0 ||
        event.newIndex > updatedGroups.length) {
      return;
    }

    var newIndex = event.newIndex;

    if (event.oldIndex < newIndex) {
      newIndex--;
    }

    if (event.oldIndex == newIndex) return;

    final item = updatedGroups.removeAt(event.oldIndex);
    updatedGroups.insert(newIndex, item);

    emit(
      state.copyWith(groups: updatedGroups),
    );
  }



  //: Agregar o quitar ventanas

  /// Agrega o quita una ventana de un grupo de trabajo activo y actualiza el estado del BLoC.
  void _onToggleWindow(
    ToggleWindowInGroupEvent event,
    Emitter<WorkspaceState> emit,
  ) {
    final activeGroup = state.activeGroup;

    if (activeGroup == null) return;

    if (!_isWindowValid(event.window.hwnd)) return;

    final exists = activeGroup.windows.any(
      (window) => window.hwnd == event.window.hwnd,
    );

    final updatedWindows = exists
        ? activeGroup.windows
            .where((window) => window.hwnd != event.window.hwnd)
            .toList()
        : [
            ...activeGroup.windows,
            event.window,
          ];

    final updatedGroups = state.groups.map((group) {
      if (group.id != activeGroup.id) return group;

      return group.copyWith(windows: updatedWindows);
    }).toList();

    _syncAudioForActiveGroup(
      updatedGroups,
      activeGroup.id,
    );

    emit(
      state.copyWith(groups: updatedGroups),
    );
  }



  //: Minimizar grupo activo

  /// Minimiza todas las ventanas del grupo de trabajo activo y actualiza el estado del BLoC.
  void _onMinimizeActive(
    MinimizeActiveGroupEvent event,
    Emitter<WorkspaceState> emit,
  ) {
    final cleanedGroups = _purgeClosedWindows(state.groups);

    final activeGroup = cleanedGroups
        .where((group) => group.id == state.activeGroupId)
        .firstOrNull;

    if (activeGroup == null) return;

    for (final window in activeGroup.windows) {
      _runWindowAction(
        () => _win32.minimizeWindow(window.hwnd),
      );
    }

    emit(
      state.copyWith(groups: cleanedGroups),
    );
  }



  //: Restaurar grupo activo

  /// Restaura todas las ventanas del grupo de trabajo activo y actualiza el estado del BLoC.
  void _onRestoreActive(
    RestoreActiveGroupEvent event,
    Emitter<WorkspaceState> emit,
  ) {
    final cleanedGroups = _purgeClosedWindows(state.groups);

    final activeGroup = cleanedGroups
        .where((group) => group.id == state.activeGroupId)
        .firstOrNull;

    if (activeGroup == null) return;

    for (final window in activeGroup.windows) {
      _runWindowAction(
        () => _win32.restoreAndFocusWindow(window.hwnd),
      );
    }

    emit(
      state.copyWith(groups: cleanedGroups),
    );
  }



  //: Fijar grupo

  /// Fija o des-fija un grupo de trabajo y actualiza el estado del BLoC.
  void _onTogglePinGroup(
    TogglePinWorkspaceGroupEvent event,
    Emitter<WorkspaceState> emit,
  ) {
    final groupExists = state.groups.any(
      (group) => group.id == event.groupId,
    );

    if (!groupExists) return;

    final isAlreadyPinned = state.pinnedGroupId == event.groupId;

    emit(
      state.copyWith(
        pinnedGroupId: isAlreadyPinned ? null : event.groupId,
        clearPinned: isAlreadyPinned,
      ),
    );
  }



  //: Cambio rápido de grupo

  /// Cambia rápidamente a un grupo de trabajo objetivo y actualiza el estado del BLoC.
  void _onToggleQuickSwitch(
    ToggleQuickSwitchEvent event,
    Emitter<WorkspaceState> emit,
  ) {
    final targetInfo = state.quickSwitchTarget;

    if (targetInfo == null) return;

    final currentId = state.activeGroupId;
    final nextId = targetInfo.group.id;

    final nextPreviousId = targetInfo.isReturning
        ? null
        : currentId;

    emit(
      state.copyWith(
        previousGroupId: nextPreviousId,
        clearPrevious: targetInfo.isReturning,
      ),
    );

    add(
      ActivateWorkspaceGroupEvent(nextId),
    );
  }



  //: Regla de silencio por ventana

  /// Alterna la regla de silencio para una ventana específica y actualiza el estado del BLoC.
  void _onToggleWindowMuteRule(
    ToggleWindowMuteRuleEvent event,
    Emitter<WorkspaceState> emit,
  ) {
    final activeId = state.activeGroupId;

    if (activeId == null) return;

    var found = false;

    final updatedGroups = state.groups.map((group) {
      if (group.id != activeId) return group;

      final updatedWindows = group.windows.map((window) {
        if (window.hwnd != event.hwnd) return window;

        found = true;

        return window.copyWith(
          muteWhenInactive: !window.muteWhenInactive,
        );
      }).toList();

      return group.copyWith(windows: updatedWindows);
    }).toList();

    if (!found) return;

    _syncAudioForActiveGroup(
      updatedGroups,
      activeId,
    );

    emit(
      state.copyWith(groups: updatedGroups),
    );
  }



  //: Sincronización de audio

  /// Sincroniza el estado de silencio de los procesos según el grupo activo.
  void _syncAudioForActiveGroup(
    List<WorkspaceGroup> groups,
    String? activeId,
  ) {
    final activePids = <int>{};
    final shouldMutePids = <int>{};

    var lookupFailed = false;

    for (final group in groups) {
      for (final window in group.windows) {
        int pid;

        try {
          pid = _audio.getProcessId(window.hwnd);
        } catch (error, stackTrace) {
          _reportError(error, stackTrace);
          lookupFailed = true;
          continue;
        }

        if (pid == 0) continue;

        if (group.id == activeId) {
          activePids.add(pid);
        } else if (window.muteWhenInactive) {
          shouldMutePids.add(pid);
        }
      }
    }

    // No sincronizar con una consulta incompleta.
    if (lookupFailed) return;

    // Un PID con alguna ventana activa permanece audible.
    shouldMutePids.removeAll(activePids);

    try {
      _audio.syncMutedProcesses(shouldMutePids);
    } catch (error, stackTrace) {
      _reportError(error, stackTrace);
    }
  }



  //: Atajos globales de teclado

  /// Activa o desactiva la escucha global de teclas para los grupos.
  void _onToggleHotkeysEnabled(
    ToggleHotkeysEnabledEvent event,
    Emitter<WorkspaceState> emit,
  ) {
    final nextEnabled = !state.isHotkeysEnabled;

    _syncHotkeys(
      state.groups,
      nextEnabled,
    );

    emit(
      state.copyWith(isHotkeysEnabled: nextEnabled),
    );
  }

  /// Asigna o limpia la tecla de acceso rápido de un grupo (evitando duplicados).
  void _onSetGroupShortcut(
    SetGroupShortcutEvent event,
    Emitter<WorkspaceState> emit,
  ) {
    final updatedGroups = state.groups.map((group) {
      if (group.id == event.groupId) {
        return group.copyWith(
          shortcutVkCode: event.vkCode,
          shortcutLabel: event.label,
          clearShortcut: event.vkCode == null,
        );
      }

      // Si otro grupo tenía esa misma tecla, se la quitamos para evitar conflicto.
      if (event.vkCode != null && group.shortcutVkCode == event.vkCode) {
        return group.copyWith(clearShortcut: true);
      }

      return group;
    }).toList();

    _syncHotkeys(
      updatedGroups,
      state.isHotkeysEnabled,
    );

    emit(
      state.copyWith(groups: updatedGroups),
    );
  }

  /// Registra o libera en Windows las teclas asignadas según el estado activo.
  void _syncHotkeys(
    List<WorkspaceGroup> groups,
    bool enabled,
  ) {
    final map = <String, int>{};

    for (final group in groups) {
      if (group.shortcutVkCode != null) {
        map[group.id] = group.shortcutVkCode!;
      }
    }

    try {
      _hotkeys.syncHotkeys(
        enabled: enabled,
        groupIdToVkCode: map,
      );
    } catch (error, stackTrace) {
      _reportError(error, stackTrace);
    }
  }

  //: Mostrar todos los grupos en modo medio
  void _onToggleShowAllGroupInMediumMode(
    ToggleShowAllGroupInMediumModeEvent event,
    Emitter<WorkspaceState> emit,
  ) {
    emit(
      state.copyWith(
        showAllGroupInMediumMode: !state.showAllGroupInMediumMode,
      ),
    );
  }



  /// Maneja la activación de un atajo de grupo.
  void _onTriggerGroupHotkey(
      TriggerGroupHotkeyEvent event,
      Emitter<WorkspaceState> emit,
    ) {
      // Si no estamos en ese grupo, lo activamos normalmente
      if (state.activeGroupId != event.groupId) {
        add(ActivateWorkspaceGroupEvent(event.groupId));
        return;
      }

      // Si ya estamos en ese grupo, revisamos si tiene alguna ventana visible
      final cleanedGroups = _purgeClosedWindows(state.groups);
      final activeGroup = cleanedGroups
          .where((group) => group.id == event.groupId)
          .firstOrNull;

      if (activeGroup == null || activeGroup.windows.isEmpty) return;

      final hasVisibleWindows = activeGroup.windows.any(
        (window) => !_win32.isWindowMinimized(window.hwnd),
      );

      if (hasVisibleWindows) {
        // Están visibles -> las minimizamos
        for (final window in activeGroup.windows) {
          _runWindowAction(() => _win32.minimizeWindow(window.hwnd));
        }
        emit(state.copyWith(groups: cleanedGroups));
      } else {
        // Ya estaban minimizadas -> las restauramos y enfocamos
        add(ActivateWorkspaceGroupEvent(event.groupId));
      }
    }


  //: Cierre
  @override
  Future<void> close() async {
    try {
      _audio.unmuteAllTracked();
      _hotkeys.dispose();
    } catch (error, stackTrace) {
      _reportError(error, stackTrace);
    }

    await super.close();
  }
}
