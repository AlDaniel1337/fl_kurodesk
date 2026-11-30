import 'package:equatable/equatable.dart';
import 'window_info.dart';

class WorkspaceGroup extends Equatable {
  final String id;
  final String name;
  final String? desktopId;
  final List<WindowInfo> windows;

  const WorkspaceGroup({
    required this.id,
    required this.name,
    this.desktopId,
    this.windows = const [],
  });

  WorkspaceGroup copyWith({
    String? id,
    String? name,
    String? desktopId,
    List<WindowInfo>? windows,
  }) {
    return WorkspaceGroup(
      id: id ?? this.id,
      name: name ?? this.name,
      desktopId: desktopId ?? this.desktopId,
      windows: windows ?? this.windows,
    );
  }

  @override
  List<Object?> get props => [id, name, desktopId, windows];
}