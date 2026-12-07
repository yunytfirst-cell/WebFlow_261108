import 'package:flutter/material.dart';
import '../../models/design_theme.dart';
import 'trip_window.dart';

/// Trip 모드 (2026-12-07): Slim 모드 배치에서 카운터 숫자와 원 버튼 자리에
/// 비행기 창문(TripWindow)을 둔다. 창문을 누르면 카운트가 오른다.
/// 'CLICK TO COUNT' 문구와 사운드·리셋 버튼은 Slim과 같다.
class TripModeView extends StatelessWidget {
  final String videoPath;
  final VoidCallback onIncrement;
  final VoidCallback onReset;
  final AppThemeData theme;
  final double opacity;
  final bool isAlarmOn;
  final VoidCallback onToggleSound;

  const TripModeView({
    super.key,
    required this.videoPath,
    required this.onIncrement,
    required this.onReset,
    required this.theme,
    this.opacity = 1.0,
    required this.isAlarmOn,
    required this.onToggleSound,
  });

  static const double windowRefRatio = 0.6;
  static const double windowMinWidth = 160.0;
  static const double windowMaxWidth = 420.0;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final refSize = constraints.maxWidth < constraints.maxHeight
            ? constraints.maxWidth
            : constraints.maxHeight;
        final windowWidth = (refSize * windowRefRatio).clamp(
          windowMinWidth,
          windowMaxWidth,
        );
        final controlBtnSize = (refSize * 0.1).clamp(30.0, 60.0);

        return Opacity(
          opacity: opacity,
          child: Center(
            child: FittedBox(
              fit: BoxFit.contain,
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    GestureDetector(
                      onTap: onIncrement,
                      child: TripWindow(videoPath: videoPath, width: windowWidth),
                    ),
                    const SizedBox(height: 15),
                    Text(
                      "CLICK TO COUNT",
                      style: TextStyle(
                        color: theme.textColor.withValues(alpha: 0.4),
                        letterSpacing: 5,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 40),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        IconButton(
                          icon: Icon(
                            isAlarmOn ? Icons.volume_up : Icons.volume_off,
                            color: isAlarmOn
                                ? theme.accentColor
                                : theme.textColor.withValues(alpha: 0.3),
                            size: controlBtnSize,
                          ),
                          onPressed: onToggleSound,
                          tooltip: "사운드 토글",
                        ),
                        const SizedBox(width: 40),
                        IconButton(
                          icon: Icon(
                            Icons.refresh,
                            size: controlBtnSize,
                            color: Colors.redAccent,
                          ),
                          onPressed: onReset,
                          tooltip: "카운터 초기화",
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
