import 'package:flutter/services.dart';

class MappedHotkey {
  final int vkCode;
  final String label;

  const MappedHotkey({required this.vkCode, required this.label});
}

class HotkeyMapper {
  static MappedHotkey? fromLogicalKey(LogicalKeyboardKey key) {
    
    // Teclado numérico lateral (VK_NUMPAD0 = 0x60 .. VK_NUMPAD9 = 0x69)
    final numpadMap = <LogicalKeyboardKey, MappedHotkey>{
      LogicalKeyboardKey.numpad0: const MappedHotkey(vkCode: 0x60, label: 'Num 0'),
      LogicalKeyboardKey.numpad1: const MappedHotkey(vkCode: 0x61, label: 'Num 1'),
      LogicalKeyboardKey.numpad2: const MappedHotkey(vkCode: 0x62, label: 'Num 2'),
      LogicalKeyboardKey.numpad3: const MappedHotkey(vkCode: 0x63, label: 'Num 3'),
      LogicalKeyboardKey.numpad4: const MappedHotkey(vkCode: 0x64, label: 'Num 4'),
      LogicalKeyboardKey.numpad5: const MappedHotkey(vkCode: 0x65, label: 'Num 5'),
      LogicalKeyboardKey.numpad6: const MappedHotkey(vkCode: 0x66, label: 'Num 6'),
      LogicalKeyboardKey.numpad7: const MappedHotkey(vkCode: 0x67, label: 'Num 7'),
      LogicalKeyboardKey.numpad8: const MappedHotkey(vkCode: 0x68, label: 'Num 8'),
      LogicalKeyboardKey.numpad9: const MappedHotkey(vkCode: 0x69, label: 'Num 9'),
    };
    if (numpadMap.containsKey(key)) return numpadMap[key];

    // Fila superior de números (0x30 .. 0x39)
    final digitMap = <LogicalKeyboardKey, MappedHotkey>{
      LogicalKeyboardKey.digit0: const MappedHotkey(vkCode: 0x30, label: '0'),
      LogicalKeyboardKey.digit1: const MappedHotkey(vkCode: 0x31, label: '1'),
      LogicalKeyboardKey.digit2: const MappedHotkey(vkCode: 0x32, label: '2'),
      LogicalKeyboardKey.digit3: const MappedHotkey(vkCode: 0x33, label: '3'),
      LogicalKeyboardKey.digit4: const MappedHotkey(vkCode: 0x34, label: '4'),
      LogicalKeyboardKey.digit5: const MappedHotkey(vkCode: 0x35, label: '5'),
      LogicalKeyboardKey.digit6: const MappedHotkey(vkCode: 0x36, label: '6'),
      LogicalKeyboardKey.digit7: const MappedHotkey(vkCode: 0x37, label: '7'),
      LogicalKeyboardKey.digit8: const MappedHotkey(vkCode: 0x38, label: '8'),
      LogicalKeyboardKey.digit9: const MappedHotkey(vkCode: 0x39, label: '9'),
    };
    if (digitMap.containsKey(key)) return digitMap[key];

    // Teclas de función F1 - F12 (VK_F1 = 0x70 .. VK_F12 = 0x7B)
    final fKeys = [
      LogicalKeyboardKey.f1, LogicalKeyboardKey.f2, LogicalKeyboardKey.f3,
      LogicalKeyboardKey.f4, LogicalKeyboardKey.f5, LogicalKeyboardKey.f6,
      LogicalKeyboardKey.f7, LogicalKeyboardKey.f8, LogicalKeyboardKey.f9,
      LogicalKeyboardKey.f10, LogicalKeyboardKey.f11, LogicalKeyboardKey.f12,
    ];
    final fIndex = fKeys.indexOf(key);
    if (fIndex != -1) {
      return MappedHotkey(vkCode: 0x70 + fIndex, label: 'F${fIndex + 1}');
    }

    // Letras A - Z (0x41 .. 0x5A)
    final keyId = key.keyId;
    if (keyId >= 0x00000061 && keyId <= 0x0000007a) {
      final upper = String.fromCharCode(keyId).toUpperCase();
      return MappedHotkey(vkCode: upper.codeUnitAt(0), label: upper);
    }

    return null;
  }
}