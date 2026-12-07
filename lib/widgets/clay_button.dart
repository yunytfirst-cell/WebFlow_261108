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
  // 유리 효과 수치 (흰색 알파·테두리·그림자)
  static const double glassTop = 0.30;
  static const double glassTopPressed = 0.15;
  static const double glassMid = 0.08;
  static const double glassBorderAlpha = 0.35;
  static const double glassBorderWidth = 1.0;
  static const double glassShadowAlpha = 0.30;
  static const double glassShadowDy = 3.0;
  static const double glassShadowBlur = 8.0;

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

    final Color base = widget.baseColor.withValues(
      alpha: _isPressed ? pressedAlpha : normalAlpha,
    );

    Widget content = AnimatedContainer(
      duration: const Duration(milliseconds: 100),
      width: widget.isCircle ? widget.size : null,
      height: widget.size,
      padding: EdgeInsets.symmetric(horizontal: widget.isCircle ? 0 : 22, vertical: 5),
      decoration: BoxDecoration(
        // 2026-12-07 사용자 지시 "모든 버튼에 글래스 효과" (v1.14.2, 반투명 유리):
        // 버튼 색 위에 위쪽이 밝은 하이라이트 + 얇은 흰 테두리 + 옅은 그림자.
        // (v1.14.1의 단색, 그 전의 하얀 번짐 클레이 효과 대신)
        // 누르면 버튼 색이 진해지고 하이라이트·그림자가 약해진다.
        shape: widget.isCircle ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: widget.isCircle ? null : BorderRadius.circular(widget.borderRadius),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: const [0.0, 0.5, 1.0],
          colors: [
            Color.alphaBlend(Colors.white.withValues(alpha: _isPressed ? glassTopPressed : glassTop), base),
            Color.alphaBlend(Colors.white.withValues(alpha: glassMid), base),
            base,
          ],
        ),
        border: Border.all(
          color: Colors.white.withValues(alpha: glassBorderAlpha),
          width: glassBorderWidth,
        ),
        boxShadow: _isPressed
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: glassShadowAlpha),
                  offset: const Offset(0, glassShadowDy),
                  blurRadius: glassShadowBlur,
                ),
              ],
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
