import 'package:flutter/material.dart';
import 'package:kurodesk/features/workspace/presentation/bloc/workspace_state.dart';
import 'package:kurodesk/features/workspace/presentation/pages/home_page/components/components.index.dart';
import 'package:kurodesk/features/workspace/presentation/pages/home_page/components/views/view_with_buttons_layout.dart';

class SelectionWorkspaceView extends StatelessWidget {
  final WorkspaceState state;
  final VoidCallback onAddGroup;
  final VoidCallback onDeleteGroup;
  final VoidCallback onToggleSelector;
  final VoidCallback onMinimizeActive;
  final VoidCallback onToggleMediumSize;
  final ValueChanged<dynamic> onToggleWindow;
  final VoidCallback onRefresh;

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
  });

  @override
  Widget build(BuildContext context) {
    final activeGroup = state.activeGroup;

    return ViewWithTopBarLayout(
      isSelecting: true,
      isMediumSize: false,
      onAddGroup: onAddGroup,
      onToggleSelector: onToggleSelector,
      onMinimizeActive: onMinimizeActive,
      onToggleMediumSize: onToggleMediumSize,
      children: [
        if (activeGroup != null)
          Expanded(
            child: WindowSelectorView(
              groupName: activeGroup.name,
              availableWindows: state.openWindows,
              selectedHwnds: activeGroup.windows.map((w) => w.hwnd).toSet(),
              onToggleWindow: onToggleWindow,
              onRefresh: onRefresh,
              onDone: onToggleSelector,
            ),
          )
        else
          const Expanded(
            child: Center(
              child: Text(
                'Selecciona o crea un grupo primero',
                style: TextStyle(color: Colors.white54),
              ),
            ),
          ),
      ],
    );
  }
}