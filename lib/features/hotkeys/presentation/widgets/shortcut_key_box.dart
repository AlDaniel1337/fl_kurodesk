import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kurodesk/features/hotkeys/domain/utils/hotkey_mapper.dart';

class ShortcutKeyBox extends StatefulWidget {
  final String? shortcutLabel;
  final void Function(int? vkCode, String? label) onShortcutChanged;

  const ShortcutKeyBox({
    super.key,
    required this.shortcutLabel,
    required this.onShortcutChanged,
  });

  @override
  State<ShortcutKeyBox> createState() => _ShortcutKeyBoxState();
}

class _ShortcutKeyBoxState extends State<ShortcutKeyBox> {
  final FocusNode _focusNode = FocusNode();
  bool _isListening = false;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(() {
      if (!_focusNode.hasFocus && _isListening) {
        setState(() => _isListening = false);
      }
    });
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  void _handleKeyEvent(KeyEvent event) {
    if (!_isListening || event is! KeyDownEvent) return;

    if (event.logicalKey == LogicalKeyboardKey.backspace ||
        event.logicalKey == LogicalKeyboardKey.delete ||
        event.logicalKey == LogicalKeyboardKey.escape) {
      widget.onShortcutChanged(null, null);
      setState(() => _isListening = false);
      _focusNode.unfocus();
      return;
    }

    final mapped = HotkeyMapper.fromLogicalKey(event.logicalKey);
    if (mapped != null) {
      widget.onShortcutChanged(mapped.vkCode, mapped.label);
      setState(() => _isListening = false);
      _focusNode.unfocus();
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasKey = widget.shortcutLabel != null && widget.shortcutLabel!.isNotEmpty;

    return KeyboardListener(
      focusNode: _focusNode,
      onKeyEvent: _handleKeyEvent,
      child: GestureDetector(
        onTap: () {
          setState(() => _isListening = true);
          _focusNode.requestFocus();
        },
        child: Container(
          height: 24,
          width: 80,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            color: _isListening ? const Color(0xFF2A2A2A) : const Color(0xFF171717),
            borderRadius: BorderRadius.circular(7),
            border: Border.all(
              color: _isListening
                  ? Colors.white70
                  : (hasKey ? Colors.white38 : const Color(0xFF2C2C2C)),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.keyboard_outlined,
                size: 13,
                color: hasKey || _isListening ? Colors.white70 : Colors.white30,
              ),
              const SizedBox(width: 5),

              Text(
                _isListening ? 'Tecla...' : (widget.shortcutLabel ?? 'Sin tecla'),
                style: TextStyle(
                  color: _isListening
                      ? Colors.white
                      : (hasKey ? Colors.white : Colors.white38),
                  fontSize: 11,
                  fontWeight: hasKey ? FontWeight.w600 : FontWeight.normal,
                ),
              ),
              const Spacer(),

              if (hasKey && !_isListening) ...[
                const SizedBox(width: 5),
                GestureDetector(
                  onTap: () => widget.onShortcutChanged(null, null),
                  child: const Icon(Icons.close, size: 12, color: Colors.white54),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}