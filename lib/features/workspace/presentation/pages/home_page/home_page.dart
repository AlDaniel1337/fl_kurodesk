import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kurodesk/config/plugins/window_manager/window_manager.plugin.dart';
import 'package:kurodesk/features/workspace/presentation/bloc/workspace_bloc.dart';
import 'package:kurodesk/features/workspace/presentation/bloc/workspace_event.dart';
import 'package:kurodesk/features/workspace/presentation/bloc/workspace_state.dart';
import 'package:kurodesk/features/workspace/presentation/pages/home_page/components/components.index.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  
  WorkspaceViewMode _currentMode = WorkspaceViewMode.normal;
  String _groupName = 'A';


  /// Sets the window to mini mode.
  Future<void> _setMiniMode() async {
    setState(() => _currentMode = WorkspaceViewMode.mini);
    await WindowManagerPlugin.setMiniMode(_groupName);
  }


  /// Sets the window to normal mode.
  Future<void> _setNormalMode() async {
    setState(() => _currentMode = WorkspaceViewMode.normal);
    await _onGroupsChange(context.read<WorkspaceBloc>().state.groups.length);
  }


  /// Toggles the window between medium and normal mode.
  Future<void> _toggleMediumSize() async {
    if (_currentMode == WorkspaceViewMode.medium) {
      await _setNormalMode();
    } else {
      setState(() => _currentMode = WorkspaceViewMode.medium);
      await _onGroupsChange(
        context.read<WorkspaceBloc>().state.groups.length, 
        hasQuickSwitchTarget: context.read<WorkspaceBloc>().state.quickSwitchTarget != null,
        showAllGroupInMediumMode: context.read<WorkspaceBloc>().state.showAllGroupInMediumMode,
      );
    }
  }

  /// Toggles the window between selector and normal mode.
  Future<void> _toggleSelector() async {
    final isEnteringSelection = _currentMode != WorkspaceViewMode.selection;

    if (isEnteringSelection) {
      setState(() => _currentMode = WorkspaceViewMode.selection);
      context.read<WorkspaceBloc>().add(RefreshOpenWindowsEvent());
      await WindowManagerPlugin.setSelectorMode();
    } else {
      await _setNormalMode();
    }
  }

  Future<void> _onGroupsChange(
    int currentGroupCount, {
      bool hasQuickSwitchTarget = false,
      bool showAllGroupInMediumMode = false
  }) async {
    int groups = hasQuickSwitchTarget 
      ? currentGroupCount - 1
      : currentGroupCount;
    
    await WindowManagerPlugin.setSizeBasedOnGroupCount(
      groups, 
      isMediumMode: _currentMode == WorkspaceViewMode.medium,
      showAllGroupInMediumMode: showAllGroupInMediumMode,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isMini = _currentMode == WorkspaceViewMode.mini;

    return ClipRRect(
      borderRadius: BorderRadius.circular(20.0),
      child: Scaffold(
        backgroundColor: const Color.fromARGB(160, 0, 0, 0),
        body: AnimatedContainer(
          
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          decoration: BoxDecoration(
            color: const Color(0xFF0D0D0D),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isMini ? const Color(0xFF333333) : const Color(0xFF222222),
              width: 1,
            ),
          ),

          child: BlocBuilder<WorkspaceBloc, WorkspaceState>(
            builder: (context, state) {
              final bloc = context.read<WorkspaceBloc>();
              final groups = state.groups;
              final activeGroup = state.activeGroup;
              _groupName = activeGroup?.name ?? '';

              void handleAddGroup() {
                _onGroupsChange(groups.length + 1);
                bloc.add(CreateWorkspaceGroupEvent());
              }

              void handleDeleteGroup() {
                if (activeGroup != null && groups.length > 1) {
                  _onGroupsChange(groups.length - 1);
                  bloc.add(DeleteWorkspaceGroupEvent(activeGroup.id));
                }
              }


              switch (_currentMode) {
                case WorkspaceViewMode.mini:
                  return MiniWorkspaceView(
                    key: const ValueKey('mini'),
                    groupName: _groupName,
                    windowCount: activeGroup?.windows.length ?? 0,
                    quickTarget: state.quickSwitchTarget,
                    onExpand: _setNormalMode,
                    onQuickSwitch: () => bloc.add(ToggleQuickSwitchEvent()),
                  );

                case WorkspaceViewMode.normal:
                  return NormalWorkspaceView(
                    key: const ValueKey('expanded'),
                    state: state,
                    onAddGroup: handleAddGroup,
                    onDeleteGroup: handleDeleteGroup,
                    onToggleSelector: _toggleSelector,
                    onMinimizeActive: _setMiniMode,
                    onToggleMediumSize: _toggleMediumSize,
                    onSelectGroup: (id) => bloc.add(ActivateWorkspaceGroupEvent(id)),
                    onTogglePin: (id) => bloc.add(TogglePinWorkspaceGroupEvent(id)),
                  );

                case WorkspaceViewMode.selection:
                  return SelectionWorkspaceView(
                    key: const ValueKey('selection'),
                    state: state,
                    onAddGroup: handleAddGroup,
                    onDeleteGroup: handleDeleteGroup,
                    onToggleSelector: _toggleSelector,
                    onMinimizeActive: _setMiniMode,
                    onToggleMediumSize: _toggleMediumSize,
                    onToggleWindow: (win) => bloc.add(ToggleWindowInGroupEvent(win)),
                    onRefresh: () => bloc.add(RefreshOpenWindowsEvent()),
                    onToggleMute: (hwnd) => bloc.add(
                      ToggleWindowMuteRuleEvent(hwnd),
                    ),
                    onShortcutChanged: (vkCode, label) {
                      if (activeGroup == null) return;
                      bloc.add(
                        SetGroupShortcutEvent(
                          groupId: activeGroup.id,
                          vkCode: vkCode,
                          label: label,
                        ),
                      );
                    },
                  );

                case WorkspaceViewMode.medium:
                  return MediumWorkspaceView(
                    key: const ValueKey('medium'),
                    state: state,
                    onAddGroup: handleAddGroup,
                    onDeleteGroup: handleDeleteGroup,
                    onToggleSelector: _toggleSelector,
                    onMinimizeActive: _setMiniMode,
                    onToggleMediumSize: _toggleMediumSize,
                    onSelectGroup: (id) => bloc.add(ActivateWorkspaceGroupEvent(id)),
                    onTogglePin: (id) => bloc.add(TogglePinWorkspaceGroupEvent(id)),
                    onQuickSwitch: state.quickSwitchTarget != null
                      ? () => bloc.add(ToggleQuickSwitchEvent())
                      : null,
                    quckGroupName: state.quickSwitchTarget?.group.name,
                  );
              }
            },
          ),
        ),
      ),
    );
  }
}