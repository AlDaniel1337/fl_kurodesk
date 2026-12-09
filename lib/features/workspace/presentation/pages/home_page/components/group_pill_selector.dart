import 'package:flutter/material.dart';
import 'package:kurodesk/features/workspace/domain/entities/workspace_group.dart';

class GroupPillSelector extends StatelessWidget {
  final List<WorkspaceGroup> groups;
  final String? activeGroupId;
  final String? pinnedGroupId;
  final ValueChanged<String> onSelectGroup;
  final ValueChanged<String> onTogglePin;
  final void Function(int oldIndex, int newIndex) onReorder;
  final bool isMediumSize;
  final bool hasQuickSwitchTarget;
  final bool showAllGroupInMediumMode;

  const GroupPillSelector({
    super.key,
    required this.groups,
    required this.activeGroupId,
    required this.pinnedGroupId,
    required this.onSelectGroup,
    required this.onTogglePin,
    required this.onReorder,
    required this.showAllGroupInMediumMode,
    this.isMediumSize = false,
    this.hasQuickSwitchTarget = false,
  });

  @override
  Widget build(BuildContext context) {

    final double height;
    final int count = groups.length;
    final double textHeight = showAllGroupInMediumMode ? 11 : 13;
    final double pillHeight = isMediumSize
        ? (showAllGroupInMediumMode ? 23 : 30)
        : 40;

    if (isMediumSize) {
      final int mediumMaxGroups = hasQuickSwitchTarget ? 4 : 3;

      if (!showAllGroupInMediumMode && count >= mediumMaxGroups) {
        height = 118;
      } else {
        final int visibleCount = hasQuickSwitchTarget ? (count - 1).clamp(0, count) : count;
        final double factor = showAllGroupInMediumMode ? 31 : 45;
        height = visibleCount * factor;
      }
    } else {
      const int normalMaxGroups = 5;
      const double normalExtraHeight = 40;

      height = count > 1
        ? normalExtraHeight * (1 + count.clamp(0, normalMaxGroups))
        : 48;
    }

    return SizedBox(
      height: height,
      child: ReorderableListView.builder(
        scrollDirection: Axis.vertical,
        shrinkWrap: true,
        buildDefaultDragHandles: false,
        padding: EdgeInsets.symmetric(horizontal: isMediumSize ? 8 : 0),
        itemCount: groups.length,
        onReorder: onReorder,
        proxyDecorator: (child, index, animation) => Material(
          color: Colors.transparent,
          child: child,
        ),
        itemBuilder: (context, index) {
          final group = groups[index];
          final isSelected = group.id == activeGroupId;
          final isPinned = group.id == pinnedGroupId;

          return ReorderableDragStartListener(
            key: ValueKey(group.id),
            index: index,
            child: (isPinned && isMediumSize)
              ? const SizedBox.shrink()
              : Padding(
                padding: EdgeInsets.symmetric(vertical: 4),
                child: GestureDetector(
                  onTap: () => onSelectGroup(group.id),
                  onSecondaryTap: () => onTogglePin(group.id),

                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    constraints: BoxConstraints(
                      minWidth: 68, 
                      minHeight: pillHeight,
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: isSelected ? const Color(0xFF1F1F1F) : const Color(0xFF141414),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isSelected ? Colors.white70 : const Color(0xFF2E2E2E),
                        width: 1.2,
                      ),
                    ),

                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [

                        //: Group name display
                        Flexible(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 6.0),
                            child: Text(
                              group.name,
                              style: TextStyle(
                                color: isSelected ? Colors.white : Colors.white60,
                                fontSize: textHeight,
                                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),

                        //: Window count and pinned indicator
                        if(!isMediumSize) ...[
                          const SizedBox(width: 6),
                          Text(
                            '${group.windows.length}',
                            style: TextStyle(
                              color: isSelected ? Colors.white70 : Colors.white30,
                              fontSize: 11,
                            ),
                          ),
                          if (group.id == pinnedGroupId) ...[
                            const SizedBox(width: 5),
                            const Icon(
                              Icons.push_pin_rounded,
                              size: 12,
                              color: Color(0xFF64B5F6),
                            ),
                          ],
                        ]

                      ],
                    ),
                  ),
                ),
            ),
          );
        },
      ),
    );
  }
}