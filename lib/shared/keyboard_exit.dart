import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Supplies a way to dismiss keyboards that omit a native Done key.
class KeyboardExit extends StatefulWidget {
  final InputDecoration decoration;
  final bool enabled;
  final Widget Function(FocusNode focus, InputDecoration decoration) builder;

  const KeyboardExit({
    super.key,
    required this.decoration,
    required this.builder,
    this.enabled = true,
  });

  @override
  State<KeyboardExit> createState() => _KeyboardExitState();
}

class _KeyboardExitState extends State<KeyboardExit> {
  final focus = FocusNode();

  @override
  void dispose() {
    focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CallbackShortcuts(
    bindings: {const SingleActivator(LogicalKeyboardKey.escape): focus.unfocus},
    child: ListenableBuilder(
      listenable: focus,
      builder: (_, _) => widget.builder(
        focus,
        focus.hasFocus && widget.enabled
            ? widget.decoration.copyWith(
                suffixIcon: IconButton(
                  tooltip: 'Listo',
                  onPressed: focus.unfocus,
                  icon: const Icon(Icons.keyboard_hide_outlined),
                ),
              )
            : widget.decoration,
      ),
    ),
  );
}

class AppSearchField extends StatelessWidget {
  final String hint;
  final ValueChanged<String> onChanged;

  const AppSearchField({
    super.key,
    required this.hint,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) => KeyboardExit(
    decoration: InputDecoration(
      hintText: hint,
      prefixIcon: const Icon(Icons.search_rounded),
    ),
    builder: (focus, decoration) => TextField(
      focusNode: focus,
      onChanged: onChanged,
      onTapOutside: (_) => focus.unfocus(),
      textInputAction: TextInputAction.search,
      decoration: decoration,
    ),
  );
}
