import 'package:flutter/material.dart';
import 'package:kurodesk/config/plugins/window_manager/widgets/custom_drag_to_move_area.dart';
import 'package:kurodesk/features/workspace/presentation/pages/home_page/components/components.index.dart';
import 'package:kurodesk/features/workspace/presentation/pages/home_page/components/top_icon.dart';

class ViewWithButtonsLayout extends StatelessWidget {
  final List<Widget> children;
  final VoidCallback onDeleteGroup;
  final VoidCallback onAddGroup;
  final String countText;
  final bool isSelecting;
  final VoidCallback onToggleSelector;
  final VoidCallback onMinimizeActive;
  final VoidCallback onToggleMediumSize;
  final bool isMediumSize;
  final bool? isHotkeysEnabled;
  final VoidCallback? onToggleHotkeys;
  final bool? showAllGroupInMediumMode;
  final VoidCallback? onToggleShowAllGroupInMediumMode;

  const ViewWithButtonsLayout({
    super.key,
    required this.children,
    required this.onDeleteGroup,
    required this.onAddGroup,
    required this.countText,
    required this.isSelecting,
    required this.onToggleSelector,
    required this.onMinimizeActive,
    required this.onToggleMediumSize,
    required this.isMediumSize,
    this.isHotkeysEnabled,
    this.onToggleHotkeys,
    this.showAllGroupInMediumMode,
    this.onToggleShowAllGroupInMediumMode,
  });

  @override
  Widget build(BuildContext context) {
    return Localizations.override(
      context: context,
      delegates: const [
        DefaultMaterialLocalizations.delegate,
        DefaultWidgetsLocalizations.delegate,
      ],
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
        child: Column(
          children: [
            KuroTopBar(
              isSelecting: isSelecting,
              onOpenSelector: onToggleSelector,
              onAddGroup: onAddGroup,
              onMinimizeActive: onMinimizeActive,
              onToggleMediumSize: onToggleMediumSize,
              isMediumSize: isMediumSize,
              isHotkeysEnabled: isHotkeysEnabled,
              onToggleHotkeys: onToggleHotkeys,
              showAllGroupInMediumMode: showAllGroupInMediumMode,
              onToggleShowAllGroupInMediumMode: onToggleShowAllGroupInMediumMode,
            ),
            ...children,
            const Spacer(),
            _BottomControls(
              countText: countText,
              onDeleteGroup: onDeleteGroup,
              onAddGroup: onAddGroup,
            ),
          ],
        ),
      ),
    );
  }
}



class ViewWithTopBarLayout extends StatelessWidget {
  final List<Widget> children;
  final VoidCallback onAddGroup;
  final bool isSelecting;
  final VoidCallback onToggleSelector;
  final VoidCallback onMinimizeActive;
  final VoidCallback onToggleMediumSize;
  final bool isMediumSize;
  final int? groupCount;
  final VoidCallback? onQuickSwitch;
  final String? quckGroupName;
  final bool? isHotkeysEnabled;
  final VoidCallback? onToggleHotkeys;

  const ViewWithTopBarLayout({
    super.key,
    required this.children,
    required this.onAddGroup,
    required this.isSelecting,
    required this.onToggleSelector,
    required this.onMinimizeActive,
    required this.onToggleMediumSize,
    required this.isMediumSize,
    this.groupCount,
    this.onQuickSwitch,
    this.quckGroupName,
    this.isHotkeysEnabled,
    this.onToggleHotkeys,
  });

  @override
  Widget build(BuildContext context) {
    return Localizations.override(
      context: context,
      delegates: const [
        DefaultMaterialLocalizations.delegate,
        DefaultWidgetsLocalizations.delegate,
      ],
      child: Container(
        padding: const EdgeInsets.fromLTRB(6, 6, 6, 4),
        child: Column(
          children: [

            if(isSelecting)
            KuroTopBar(
              isSelecting: isSelecting,
              onOpenSelector: onToggleSelector,
              onAddGroup: onAddGroup,
              onMinimizeActive: onMinimizeActive,
              onToggleMediumSize: onToggleMediumSize,
              isMediumSize: isMediumSize,
              isHotkeysEnabled: isHotkeysEnabled,
              onToggleHotkeys: onToggleHotkeys,
            ),

            if(isMediumSize)
            CustomDragToMoveArea(
              child: Row(
                children: [
                  TopIcon(
                    icon: Icons.exit_to_app,
                    tooltip: 'Salir del modo medio',
                    onTap: () => onToggleMediumSize(),
                  ),
                  const SizedBox(width: 5),

                  if (onQuickSwitch != null)
                  TopIcon(
                    icon: Icons.swap_horiz,
                    tooltip: 'Cambiar a ${quckGroupName ?? 'grupo rápido'}',
                    onTap: () => onQuickSwitch!(),
                  ),

                  const Spacer(),
                  Text(
                    groupCount != null ? '$groupCount grupos' : '',
                    style: const TextStyle(color: Colors.white54, fontSize: 13),
                  ),
                  const SizedBox(width: 8),
                ],
              ),
            ),

            ...children,
          ],
        ),
      ),
    );
  }
}

class _BottomControls extends StatelessWidget {
  final String countText;
  final VoidCallback onDeleteGroup;
  final VoidCallback onAddGroup;

  const _BottomControls({
    required this.countText,
    required this.onDeleteGroup,
    required this.onAddGroup,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _CircleBtn(
            tooltip: 'Eliminar grupo',
            icon: Icons.delete,
            onTap: onDeleteGroup,
          ),
          Text(
            countText,
            style: const TextStyle(color: Colors.white54, fontSize: 13),
          ),
          _CircleBtn(
            tooltip: 'Agregar grupo',
            icon: Icons.add_box_outlined,
            onTap: onAddGroup,
          ),
        ],
      ),
    );
  }
}

class _CircleBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final String? tooltip;

  const _CircleBtn({
    required this.icon,
    required this.onTap,
    this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip ?? '',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          width: 36,
          height: 36,
          decoration: const BoxDecoration(
            color: Color(0xFF1C1C1C),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: Colors.white, size: 18),
        ),
      ),
    );
  }
}