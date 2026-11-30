import 'package:flutter_bloc/flutter_bloc.dart';
import '../../data/datasources/win32_window_datasource.dart';
import '../../domain/entities/workspace_group.dart';
import 'workspace_event.dart';
import 'workspace_state.dart';

class WorkspaceBloc extends Bloc<WorkspaceEvent, WorkspaceState> {
  final Win32WindowDatasource _win32;

  WorkspaceBloc(this._win32)
      : super(const WorkspaceState(
          groups: [
            WorkspaceGroup(id: '1', name: 'A'),
          ],
          activeGroupId: '1',
        )) {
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
  }

  void _onRefreshWindows(RefreshOpenWindowsEvent event, Emitter<WorkspaceState> emit) {
    final cleanedGroups = _purgeClosedWindows(state.groups);
    final windows = _win32.getOpenWindows();
    emit(state.copyWith(
      groups: cleanedGroups,
      openWindows: windows,
    ));
  }

  void _onCreateGroup(CreateWorkspaceGroupEvent event, Emitter<WorkspaceState> emit) {
    final nextLetter = String.fromCharCode(65 + state.groups.length);
    final currentDesktopId = _win32.getWindowDesktopId(_win32.getSelfWindowHandle());

    final newGroup = WorkspaceGroup(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      name: nextLetter,
      desktopId: currentDesktopId,
    );

    final updatedGroups = [...state.groups, newGroup];
    emit(state.copyWith(groups: updatedGroups, activeGroupId: newGroup.id));
  }

  void _onActivateGroup(
    ActivateWorkspaceGroupEvent event,
    Emitter<WorkspaceState> emit,
  ) {
    // 1. Limpiar ventanas que el usuario haya cerrado manualmente
    final cleanedGroups = state.groups.map((g) {
      final aliveWindows = g.windows.where((w) => _win32.isWindowValid(w.hwnd)).toList();
      return aliveWindows.length == g.windows.length ? g : g.copyWith(windows: aliveWindows);
    }).toList();

    final targetIndex = cleanedGroups.indexWhere((g) => g.id == event.groupId);
    if (targetIndex == -1) return;

    // 2. Minimizar ventanas de otros grupos (que no estén en el grupo destino)
    final targetGroup = cleanedGroups[targetIndex];
    final targetHwnds = targetGroup.windows.map((w) => w.hwnd).toSet();

    for (final group in cleanedGroups) {
      if (group.id == targetGroup.id) continue;
      for (final win in group.windows) {
        if (!targetHwnds.contains(win.hwnd)) {
          _win32.minimizeWindow(win.hwnd);
        }
      }
    }

    // 3. Mover las ventanas del grupo destino a su escritorio virtual original y restaurarlas
    for (final win in targetGroup.windows) {
      if (targetGroup.desktopId != null) {
        _win32.moveWindowToDesktop(win.hwnd, targetGroup.desktopId!);
      }
      _win32.restoreAndFocusWindow(win.hwnd);
    }

    emit(state.copyWith(
      groups: cleanedGroups,
      activeGroupId: targetGroup.id,
      clearPrevious: state.previousGroupId == targetGroup.id,
    ));
  }

  void _onToggleWindow(ToggleWindowInGroupEvent event, Emitter<WorkspaceState> emit) {
    final active = state.activeGroup;
    if (active == null) return;

    final exists = active.windows.any((w) => w.hwnd == event.window.hwnd);
    final updatedWindows = exists
        ? active.windows.where((w) => w.hwnd != event.window.hwnd).toList()
        : [...active.windows, event.window];

    final updatedGroups = state.groups
        .map((g) => g.id == active.id ? g.copyWith(windows: updatedWindows) : g)
        .toList();

    emit(state.copyWith(groups: updatedGroups));
  }

  void _onMinimizeActive(MinimizeActiveGroupEvent event, Emitter<WorkspaceState> emit) {
    final cleanedGroups = _purgeClosedWindows(state.groups);
    final active = cleanedGroups.where((g) => g.id == state.activeGroupId).firstOrNull;
    if (active == null) return;

    for (final win in active.windows) {
      _win32.minimizeWindow(win.hwnd);
    }
    emit(state.copyWith(groups: cleanedGroups));
  }

  void _onRestoreActive(RestoreActiveGroupEvent event, Emitter<WorkspaceState> emit) {
    final cleanedGroups = _purgeClosedWindows(state.groups);
    final active = cleanedGroups.where((g) => g.id == state.activeGroupId).firstOrNull;
    if (active == null) return;

    for (final win in active.windows) {
      _win32.restoreAndFocusWindow(win.hwnd);
    }
    emit(state.copyWith(groups: cleanedGroups));
  }

  List<WorkspaceGroup> _purgeClosedWindows(List<WorkspaceGroup> groups) {
    return groups.map((g) {
      final valid = g.windows.where((w) => _win32.isWindowValid(w.hwnd)).toList();
      return g.copyWith(windows: valid);
    }).toList();
  }

  void _onRenameGroup(RenameWorkspaceGroupEvent event, Emitter<WorkspaceState> emit) {
    final trimmed = event.newName.trim();
    if (trimmed.isEmpty) return;

    final updatedGroups = state.groups.map((g) {
      return g.id == event.groupId ? g.copyWith(name: trimmed) : g;
    }).toList();

    emit(state.copyWith(groups: updatedGroups));
  }

  void _onDeleteGroup(DeleteWorkspaceGroupEvent event, Emitter<WorkspaceState> emit) {
    if (state.groups.length <= 1) return; // Siempre conservamos al menos 1 grupo

    final index = state.groups.indexWhere((g) => g.id == event.groupId);
    if (index == -1) return;

    final updatedGroups = List<WorkspaceGroup>.from(state.groups)..removeAt(index);
    final nextActiveId = state.activeGroupId == event.groupId
        ? updatedGroups[(index - 1).clamp(0, updatedGroups.length - 1)].id
        : state.activeGroupId;

    emit(state.copyWith(
      groups: updatedGroups, 
      activeGroupId: nextActiveId,
      clearPinned: state.pinnedGroupId == event.groupId,
      clearPrevious: state.previousGroupId == event.groupId,
    ));
  }

  void _onReorderGroups(ReorderWorkspaceGroupsEvent event, Emitter<WorkspaceState> emit) {
    var newIndex = event.newIndex;
    if (event.oldIndex < newIndex) {
      newIndex -= 1;
    }
    final updatedGroups = List<WorkspaceGroup>.from(state.groups);
    final item = updatedGroups.removeAt(event.oldIndex);
    updatedGroups.insert(newIndex, item);

    emit(state.copyWith(groups: updatedGroups));
  }

  void _onTogglePinGroup(TogglePinWorkspaceGroupEvent event, Emitter<WorkspaceState> emit) {
    final isAlreadyPinned = state.pinnedGroupId == event.groupId;
    emit(state.copyWith(
      pinnedGroupId: isAlreadyPinned ? null : event.groupId,
      clearPinned: isAlreadyPinned,
    ));
  }

  void _onToggleQuickSwitch(
    ToggleQuickSwitchEvent event,
    Emitter<WorkspaceState> emit,
  ) {
    final targetInfo = state.quickSwitchTarget;
    if (targetInfo == null) return;

    final currentId = state.activeGroupId;
    final nextId = targetInfo.group.id;

    // Si saltamos hacia el grupo fijado, recordamos dónde estábamos;
    // si estamos regresando al grupo anterior, limpiamos previousGroupId.
    final nextPreviousId = targetInfo.isReturning ? null : currentId;

    add(ActivateWorkspaceGroupEvent(nextId));
    emit(state.copyWith(
      previousGroupId: nextPreviousId,
      clearPrevious: targetInfo.isReturning,
    ));
  }
}