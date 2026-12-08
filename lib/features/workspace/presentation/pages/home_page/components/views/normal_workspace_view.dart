import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kurodesk/features/workspace/presentation/bloc/workspace_bloc.dart';
import 'package:kurodesk/features/workspace/presentation/bloc/workspace_event.dart';
import 'package:kurodesk/features/workspace/presentation/bloc/workspace_state.dart';
import 'package:kurodesk/features/workspace/presentation/pages/home_page/components/components.index.dart';
import 'package:kurodesk/features/workspace/presentation/widgets/editable_group_title.dart';

class NormalWorkspaceView extends StatelessWidget {
  final WorkspaceState state;
  final VoidCallback onAddGroup;
  final VoidCallback onDeleteGroup;
  final VoidCallback onToggleSelector;
  final VoidCallback onMinimizeActive;
  final VoidCallback onToggleMediumSize;
  final ValueChanged<String> onSelectGroup;
  final ValueChanged<String> onTogglePin;
  final String? shortcutLabel;
  final Function(int? vkCode, String? label)? onShortcutChanged;

  const NormalWorkspaceView({
    super.key,
    required this.state,
    required this.onAddGroup,
    required this.onDeleteGroup,
    required this.onToggleSelector,
    required this.onMinimizeActive,
    required this.onToggleMediumSize,
    required this.onSelectGroup,
    required this.onTogglePin,
    this.shortcutLabel,
    this.onShortcutChanged,
  });

  @override
  Widget build(BuildContext context) {
    final activeGroup = state.activeGroup;

    return ViewWithButtonsLayout(
      countText: '${state.activeIndex + 1} / ${state.groups.length}',
      isSelecting: false,
      isMediumSize: false,
      onAddGroup: onAddGroup,
      onDeleteGroup: onDeleteGroup,
      onToggleSelector: onToggleSelector,
      onMinimizeActive: onMinimizeActive,
      onToggleMediumSize: onToggleMediumSize,
      showAllGroupInMediumMode: state.showAllGroupInMediumMode,
      onToggleShowAllGroupInMediumMode: () => context.read<WorkspaceBloc>().add(ToggleShowAllGroupInMediumModeEvent()),
      isHotkeysEnabled: state.isHotkeysEnabled,
      onToggleHotkeys: () => context.read<WorkspaceBloc>().add(ToggleHotkeysEnabledEvent()),
      children: [
        const Spacer(),
        if (activeGroup != null)
          EditableGroupTitle(
            title: activeGroup.name,
            onSubmitted: (newName) => context.read<WorkspaceBloc>().add(
              RenameWorkspaceGroupEvent(
                groupId: activeGroup.id,
                newName: newName,
              ),
            ),
          )
        else
          const Text(
            'SIN GRUPO',
            style: TextStyle(
              color: Colors.white,
              fontSize: 34,
              fontWeight: FontWeight.w600,
            ),
          ),
        const SizedBox(height: 14),

        GroupPillSelector(
          groups: state.groups,
          activeGroupId: activeGroup?.id,
          onSelectGroup: onSelectGroup,
          onReorder: (oldIndex, newIndex) => context.read<WorkspaceBloc>().add(
            ReorderWorkspaceGroupsEvent(oldIndex: oldIndex, newIndex: newIndex),
          ),
          onTogglePin: onTogglePin,
          pinnedGroupId: state.pinnedGroup?.id,
          showAllGroupInMediumMode: state.showAllGroupInMediumMode,
        ),
      ],
    );
  }
}