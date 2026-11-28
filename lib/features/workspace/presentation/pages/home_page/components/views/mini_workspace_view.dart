import 'package:flutter/material.dart';
import 'package:kurodesk/features/workspace/presentation/pages/home_page/components/components.index.dart';

class MiniWorkspaceView extends StatelessWidget {
  final String groupName;
  final int windowCount;
  final dynamic quickTarget;
  final VoidCallback onExpand;
  final VoidCallback onQuickSwitch;

  const MiniWorkspaceView({
    super.key,
    required this.groupName,
    required this.windowCount,
    required this.quickTarget,
    required this.onExpand,
    required this.onQuickSwitch,
  });

  @override
  Widget build(BuildContext context) {
    return MiniGroupPill(
      groupName: groupName,
      windowCount: windowCount,
      onExpand: onExpand,
      onQuickSwitch: onQuickSwitch,
      quickTarget: quickTarget,
    );
  }
}