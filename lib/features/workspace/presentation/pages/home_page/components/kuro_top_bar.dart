import 'package:kurodesk/features/workspace/presentation/pages/home_page/components/top_icon.dart';
import 'package:material_ui/material_ui.dart';
import 'package:kurodesk/config/plugins/window_manager/window_manager.plugin.dart';
import 'package:kurodesk/config/plugins/window_manager/widgets/custom_drag_to_move_area.dart';

class KuroTopBar extends StatefulWidget {
  final VoidCallback onAddGroup;
  final VoidCallback onOpenSelector;
  final VoidCallback onMinimizeActive;
  final VoidCallback onToggleMediumSize;
  final bool isSelecting;
  final bool isMediumSize;
  final bool? isHotkeysEnabled;
  final VoidCallback? onToggleHotkeys;

  const KuroTopBar({
    super.key,
    required this.onOpenSelector,
    required this.isSelecting,
    required this.onAddGroup,
    required this.onMinimizeActive,
    required this.onToggleMediumSize,
    required this.isMediumSize,
    this.isHotkeysEnabled,
    this.onToggleHotkeys,
  });

  @override
  State<KuroTopBar> createState() => _KuroTopBarState();
}

class _KuroTopBarState extends State<KuroTopBar> {

  @override
  Widget build(BuildContext context) {

    double iconSpacing = 5;

    return CustomDragToMoveArea(
      child: Row(
        children: [
          TopIcon(
            icon: Icons.fullscreen_exit,
            tooltip: 'Modo Mini',
            onTap: () => widget.onMinimizeActive(),
          ),
          SizedBox(width: iconSpacing),
          TopIcon(
            icon: Icons.fullscreen,
            tooltip: 'Modo Medio',
            onTap: () => widget.onToggleMediumSize(),
          ),
          SizedBox(width: iconSpacing),
          TopIcon(
            icon: Icons.tune_rounded,
            isActive: widget.isSelecting,
            tooltip: 'Asignar ventanas al grupo',
            onTap: widget.onOpenSelector,
          ),
          SizedBox(width: iconSpacing),

          if(widget.isHotkeysEnabled != null && widget.onToggleHotkeys != null) ...[
            TopIcon(
              icon: Icons.keyboard_rounded,
              isActive: widget.isHotkeysEnabled!,
              tooltip: widget.isHotkeysEnabled! 
                ? 'Desactivar accesos rápidos' 
                : 'Activar accesos rápidos',
              onTap: widget.onToggleHotkeys!,
            ),
            SizedBox(width: iconSpacing),
          ],

          const Spacer(),
          TopIcon(
            icon: Icons.remove,
            tooltip: 'Minimizar',
            onTap: () => WindowManagerPlugin.minimize(),
          ),
          const SizedBox(width: 12),
          TopIcon(
            icon: Icons.close,
            tooltip: 'Cerrar',
            onTap: () => WindowManagerPlugin.close(),
          ),
        ],
      ),
    );
  }
}
