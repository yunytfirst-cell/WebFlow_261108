import 'package:flutter/material.dart';

class ClayButton extends StatefulWidget {
  final IconData? icon;
  final String? label;
  final VoidCallback? onPressed;
  final Color baseColor;
  final double size;
  final bool isCircle;
  final double borderRadius;
  final String? tooltip;
  final Color? textColor;

  const ClayButton({
    super.key,
    this.icon,
    this.label,
    this.onPressed,
    required this.baseColor,
    this.size = 50,
    this.isCircle = false,
    this.borderRadius = 15,
    this.tooltip,
    this.textColor,
  });

  @override
  State<ClayButton> createState() => _ClayButtonState();
}

class _ClayButtonState extends State<ClayButton> {
  static const double normalAlpha = 220 / 255;
  static const double pressedAlpha = 1.0;

  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final Color preferredContentColor = widget.textColor ?? Colors.black;
    final Color fallbackContentColor =
        ThemeData.estimateBrightnessForColor(widget.baseColor) ==
            Brightness.dark
        ? Colors.white
        : Colors.black;
    final Color displayContentColor =
        _contrastRatio(widget.baseColor, preferredContentColor) >= 4.5
        ? preferredContentColor
        : fallbackContentColor;

    Widget content = AnimatedContainer(
      duration: const Duration(milliseconds: 100),
      width: widget.isCircle ? widget.size : null,
      height: widget.size,
      padding: EdgeInsets.symmetric(horizontal: widget.isCircle ? 0 : 22, vertical: 5),
      decoration: BoxDecoration(
        // 2026-12-07 사용자 지시 "글레스적용 빼기": 유리·빛(밝은 번짐 그림자, 그라데이션)을 없앤 단색.
        // 누르면 조금 진해진다.
        color: widget.baseColor.withValues(
          alpha: _isPressed ? pressedAlpha : normalAlpha,
        ),
        shape: widget.isCircle ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: widget.isCircle ? null : BorderRadius.circular(widget.borderRadius),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (widget.icon != null)
            Icon(
              widget.icon,
              size: widget.size * 0.45,
              color: displayContentColor,
            ),
          if (widget.icon != null && widget.label != null) const SizedBox(width: 10),
          if (widget.label != null)
            Text(
              widget.label!,
              style: TextStyle(
                color: displayContentColor,
                fontWeight: FontWeight.w900,
                fontSize: widget.size * 0.3,
              ),
            ),
        ],
      ),
    );

    if (widget.tooltip != null) {
      content = Tooltip(message: widget.tooltip!, child: content);
    }

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTapDown: (_) => setState(() => _isPressed = true),
        onTapUp: (_) => setState(() => _isPressed = false),
        onTapCancel: () => setState(() => _isPressed = false),
        onTap: widget.onPressed,
        child: content,
      ),
    );
  }

  double _contrastRatio(Color first, Color second) {
    final firstLuminance = first.computeLuminance();
    final secondLuminance = second.computeLuminance();
    final lighter = firstLuminance > secondLuminance
        ? firstLuminance
        : secondLuminance;
    final darker = firstLuminance > secondLuminance
        ? secondLuminance
        : firstLuminance;
    return (lighter + 0.05) / (darker + 0.05);
  }
}
