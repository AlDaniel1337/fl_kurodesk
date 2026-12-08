import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kurodesk/features/workspace/presentation/bloc/workspace_bloc.dart';
import 'package:kurodesk/features/workspace/presentation/bloc/workspace_event.dart';
import 'package:kurodesk/features/workspace/presentation/bloc/workspace_state.dart';
import 'package:kurodesk/features/workspace/presentation/pages/home_page/components/group_pill_selector.dart';
import 'package:kurodesk/features/workspace/presentation/pages/home_page/components/views/view_with_buttons_layout.dart';

class MediumWorkspaceView extends StatelessWidget {
  final WorkspaceState state;
  final VoidCallback onAddGroup;
  final VoidCallback onDeleteGroup;
  final VoidCallback onToggleSelector;
  final VoidCallback onMinimizeActive;
  final VoidCallback onToggleMediumSize;
  final ValueChanged<String> onSelectGroup;
  final ValueChanged<String> onTogglePin;
  final VoidCallback? onQuickSwitch;
  final String? quckGroupName;

  const MediumWorkspaceView({
    super.key,
    required this.state,
    required this.onAddGroup,
    required this.onDeleteGroup,
    required this.onToggleSelector,
    required this.onMinimizeActive,
    required this.onToggleMediumSize,
    required this.onSelectGroup,
    required this.onTogglePin,
    this.onQuickSwitch,
    this.quckGroupName,
  });

  @override
  Widget build(BuildContext context) {
    
    final activeGroup = state.activeGroup;

    return ViewWithTopBarLayout(
      isSelecting: false,
      isMediumSize: true,
      onAddGroup: onAddGroup,
      onToggleSelector: onToggleSelector,
      onMinimizeActive: onMinimizeActive,
      onToggleMediumSize: onToggleMediumSize,
      groupCount: state.groups.length,    
      onQuickSwitch: onQuickSwitch,
      quckGroupName: quckGroupName,
      children: [
        GroupPillSelector(
          isMediumSize: true,
          groups: state.groups,
          activeGroupId: activeGroup?.id,
          onSelectGroup: onSelectGroup,
          onTogglePin: onTogglePin,
          pinnedGroupId: state.pinnedGroup?.id,
          hasQuickSwitchTarget: state.quickSwitchTarget != null,
          onReorder: (oldIndex, newIndex) => context.read<WorkspaceBloc>().add(
            ReorderWorkspaceGroupsEvent(oldIndex: oldIndex, newIndex: newIndex),
          ),
          showAllGroupInMediumMode: state.showAllGroupInMediumMode,
        ),
      ],
    );
  }
}