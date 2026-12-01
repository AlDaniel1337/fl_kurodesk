import 'package:equatable/equatable.dart';

class WindowInfo extends Equatable {
  final int hwnd;
  final String title;
  final String processName;
  final bool isMinimized;
  final bool muteWhenInactive;

  const WindowInfo({
    required this.hwnd,
    required this.title,
    required this.processName,
    this.isMinimized = false,
    this.muteWhenInactive = false,
  });

  WindowInfo copyWith({
    int? hwnd,
    String? title,
    String? processName,
    bool? isMinimized,
    bool? muteWhenInactive,
  }) {
    return WindowInfo(
      hwnd: hwnd ?? this.hwnd,
      title: title ?? this.title,
      processName: processName ?? this.processName,
      isMinimized: isMinimized ?? this.isMinimized,
      muteWhenInactive: muteWhenInactive ?? this.muteWhenInactive,
    );
  }

  @override
  List<Object?> get props => [hwnd, title, processName, isMinimized, muteWhenInactive];
}