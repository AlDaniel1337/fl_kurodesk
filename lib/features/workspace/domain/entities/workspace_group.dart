import 'package:equatable/equatable.dart';
import 'window_info.dart';

class WorkspaceGroup extends Equatable {
  final String id;
  final String name;
  final String? desktopId;
  final List<WindowInfo> windows;
  final int? shortcutVkCode;
  final String? shortcutLabel;
  final bool clearShortcut;

  const WorkspaceGroup({
    required this.id,
    required this.name,
    this.desktopId,
    this.windows = const [],
    this.shortcutVkCode,
    this.shortcutLabel,
    this.clearShortcut = false,
  });

  WorkspaceGroup copyWith({
    String? id,
    String? name,
    String? desktopId,
    List<WindowInfo>? windows,
    int? shortcutVkCode,
    String? shortcutLabel,
    bool? clearShortcut,
  }) {
    return WorkspaceGroup(
      id: id ?? this.id,
      name: name ?? this.name,
      desktopId: desktopId ?? this.desktopId,
      windows: windows ?? this.windows,
      shortcutVkCode: shortcutVkCode ?? this.shortcutVkCode,
      shortcutLabel: shortcutLabel ?? this.shortcutLabel,
      clearShortcut: clearShortcut ?? false,
    );
  }

  @override
  List<Object?> get props => [id, name, desktopId, windows, shortcutVkCode, shortcutLabel, clearShortcut];
}