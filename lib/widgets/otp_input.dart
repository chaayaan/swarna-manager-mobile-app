import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme.dart';

/// Row of [length] digit boxes.
///
/// One invisible text field sits on top of the boxes and holds the whole code.
/// The keyboard, backspace, paste and SMS/email autofill work the same on
/// every device, and the boxes show the digits and which one is next.
/// Use a `GlobalKey<OtpInputState>` to call [OtpInputState.clear].
class OtpInput extends StatefulWidget {
  final int length;
  final bool enabled;
  final bool hasError;
  final ValueChanged<String> onCompleted;
  final ValueChanged<String>? onChanged;

  const OtpInput({
    super.key,
    this.length = 6,
    this.enabled = true,
    this.hasError = false,
    required this.onCompleted,
    this.onChanged,
  });

  @override
  State<OtpInput> createState() => OtpInputState();
}

class OtpInputState extends State<OtpInput> {
  final _controller = TextEditingController();
  final _focus = FocusNode();

  String get code => _controller.text;

  /// Empties every box and focuses the first one.
  void clear() {
    _controller.clear();
    setState(() {});
    focus();
  }

  void focus() {
    if (widget.enabled) _focus.requestFocus();
  }

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() {}));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) focus();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _changed(String v) {
    setState(() {});
    widget.onChanged?.call(v);
    if (v.length == widget.length) widget.onCompleted(v);
  }

  @override
  Widget build(BuildContext context) {
    final text = _controller.text;
    final active = _focus.hasFocus ? text.length.clamp(0, widget.length - 1) : -1;
    return Semantics(
      label: 'Verification code, ${widget.length} digits',
      child: Stack(
        children: [
          Row(
            children: [
              for (var i = 0; i < widget.length; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(child: _box(i < text.length ? text[i] : '', i == active)),
              ],
            ],
          ),
          Positioned.fill(
            child: Theme(
              data: Theme.of(context).copyWith(
                textSelectionTheme: const TextSelectionThemeData(
                  selectionColor: Colors.transparent,
                  cursorColor: Colors.transparent,
                ),
              ),
              child: TextField(
                controller: _controller,
                focusNode: _focus,
                enabled: widget.enabled,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.oneTimeCode],
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(widget.length),
                ],
                showCursor: false,
                autocorrect: false,
                enableSuggestions: false,
                style: const TextStyle(color: Colors.transparent, fontSize: 1),
                decoration: const InputDecoration(
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  disabledBorder: InputBorder.none,
                  filled: false,
                  counterText: '',
                  contentPadding: EdgeInsets.zero,
                ),
                onChanged: _changed,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _box(String digit, bool isActive) {
    final Color border;
    if (widget.hasError) {
      border = AppColors.danger;
    } else if (isActive) {
      border = AppColors.primary;
    } else {
      border = Colors.black12;
    }
    return AspectRatio(
      aspectRatio: 0.85,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: widget.enabled ? Colors.white : Colors.white70,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: border, width: isActive || widget.hasError ? 2 : 1),
        ),
        child: Text(
          digit,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}
