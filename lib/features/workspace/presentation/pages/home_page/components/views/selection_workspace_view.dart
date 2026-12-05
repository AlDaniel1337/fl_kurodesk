import 'package:flutter/material.dart';
import 'package:kurodesk/features/workspace/presentation/bloc/workspace_state.dart';
import 'package:kurodesk/features/workspace/presentation/pages/home_page/components/components.index.dart';

class SelectionWorkspaceView extends StatelessWidget {
  final WorkspaceState state;
  final VoidCallback onAddGroup;
  final VoidCallback onDeleteGroup;
  final VoidCallback onToggleSelector;
  final VoidCallback onMinimizeActive;
  final VoidCallback onToggleMediumSize;
  final ValueChanged<dynamic> onToggleWindow;
  final VoidCallback onRefresh;
  final Function(int value) onToggleMute;
  final void Function(int? vkCode, String? label) onShortcutChanged;

  const SelectionWorkspaceView({
    super.key,
    required this.state,
    required this.onAddGroup,
    required this.onDeleteGroup,
    required this.onToggleSelector,
    required this.onMinimizeActive,
    required this.onToggleMediumSize,
    required this.onToggleWindow,
    required this.onRefresh,
    required this.onToggleMute,
    required this.onShortcutChanged,
  });

  @override
  Widget build(BuildContext context) {
    final activeGroup = state.activeGroup;
    final mutedHwnds = (activeGroup?.windows ?? [])
      .where((w) => w.muteWhenInactive)
      .map((w) => w.hwnd)
      .toSet();

    return ViewWithTopBarLayout(
      isSelecting: true,
      isMediumSize: false,
      onAddGroup: onAddGroup,
      onToggleSelector: onToggleSelector,
      onMinimizeActive: onMinimizeActive,
      onToggleMediumSize: onToggleMediumSize,
      children: [
        if (activeGroup != null)
          WindowSelectorView(
            groupName: activeGroup.name,
            availableWindows: state.openWindows,
            selectedHwnds: activeGroup.windows.map((w) => w.hwnd).toSet(),
            onToggleWindow: onToggleWindow,
            onRefresh: onRefresh,
            onDone: onToggleSelector,
            mutedHwnds: mutedHwnds,
            onToggleMute: onToggleMute,
            shortcutLabel: activeGroup.shortcutLabel,
            onShortcutChanged: onShortcutChanged,
          )
        else
          Center(
            child: Text(
              'Selecciona o crea un grupo primero',
              style: TextStyle(color: Colors.white54),
            ),
          ),
      ],
    );
  }
}