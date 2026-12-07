import 'dart:io';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

/// Trip 모드의 비행기 창문 (2026-12-07 사용자 첨부 사진 기준).
/// 짙은 갈색 벽 → 밝은 회색 테두리 → 세로로 긴 둥근 창(위쪽 블라인드 손잡이).
/// 창 안에는 설정 '여행배경' 영상을 소리 없이 반복 재생하고, 없으면 노을 하늘을 그린다.
/// 영상 재생기는 이 위젯이 직접 만들고 정리한다(Trip 모드가 아니면 재생하지 않음).
class TripWindow extends StatefulWidget {
  final String videoPath;
  final double width;

  /// 값이 바뀌면 영상 재생기를 새로 만들고 보던 위치부터 잇는다
  /// (다른 모니터로 옮기면 video_player_win 영상이 멈추는 문제, MonitorTracker).
  final int reloadToken;

  const TripWindow({
    super.key,
    required this.videoPath,
    required this.width,
    this.reloadToken = 0,
  });

  /// 창 전체 가로:세로 비율 (사진 517×625).
  static const double aspectRatio = 517 / 625;
  static const double wallRadiusRatio = 0.16;
  static const double bezelInsetRatio = 0.07;
  static const double glassInsetRatio = 0.06;
  static const double glassRadiusRatio = 0.42;
  static const double shadeHandleWidthRatio = 0.28;
  static const double shadeHandleHeightRatio = 0.03;

  static const Color wallColor = Color(0xFF2B2620);
  static const Color bezelLight = Color(0xFFE4E0D8);
  static const Color bezelDark = Color(0xFF6E6A63);
  static const Color skyTop = Color(0xFFB9C6CC);
  static const Color skyBottom = Color(0xFFF0C6A0);

  static const List<String> videoExtensions = [
    '.mp4',
    '.mov',
    '.avi',
    '.wmv',
    '.mkv',
  ];

  static bool isVideo(String path) =>
      videoExtensions.any((ext) => path.toLowerCase().endsWith(ext));

  @override
  State<TripWindow> createState() => _TripWindowState();
}

class _TripWindowState extends State<TripWindow> {
  VideoPlayerController? _controller;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(TripWindow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.videoPath != widget.videoPath) {
      _load();
    } else if (oldWidget.reloadToken != widget.reloadToken) {
      _load(resume: true);
    }
  }

  Future<void> _load({bool resume = false}) async {
    final old = _controller;
    final Duration? resumeAt = resume ? old?.value.position : null;
    _controller = null;
    if (mounted) setState(() {});
    await old?.dispose();
    final path = widget.videoPath;
    if (path.isEmpty || !TripWindow.isVideo(path)) return;
    final file = File(path);
    if (!await file.exists()) return;
    final c = VideoPlayerController.file(file);
    try {
      await c.initialize();
      await c.setLooping(true);
      await c.setVolume(0.0);
      if (resumeAt != null) await c.seekTo(resumeAt);
      if (!mounted || widget.videoPath != path) {
        await c.dispose();
        return;
      }
      setState(() => _controller = c);
      await c.play();
    } catch (e) {
      debugPrint('여행배경 영상 로드 에러: $e');
      await c.dispose();
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Widget _view() {
    final c = _controller;
    if (c != null && c.value.isInitialized) {
      return FittedBox(
        fit: BoxFit.cover,
        clipBehavior: Clip.hardEdge,
        child: SizedBox(
          width: c.value.size.width,
          height: c.value.size.height,
          child: VideoPlayer(c),
        ),
      );
    }
    return const DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [TripWindow.skyTop, TripWindow.skyBottom],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.width;
    final h = w / TripWindow.aspectRatio;
    final bezelInset = w * TripWindow.bezelInsetRatio;
    final glassInset = w * TripWindow.glassInsetRatio;
    final innerW = w - 2 * (bezelInset + glassInset);
    return SizedBox(
      key: const ValueKey('tripWindow'),
      width: w,
      height: h,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: TripWindow.wallColor,
          borderRadius: BorderRadius.circular(w * TripWindow.wallRadiusRatio),
        ),
        child: Padding(
          padding: EdgeInsets.all(bezelInset),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(innerW * 0.5),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [TripWindow.bezelLight, TripWindow.bezelDark],
              ),
              boxShadow: const [
                BoxShadow(color: Colors.black54, blurRadius: 18, spreadRadius: 2),
              ],
            ),
            child: Padding(
              padding: EdgeInsets.all(glassInset),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(
                      innerW * TripWindow.glassRadiusRatio,
                    ),
                    child: _view(),
                  ),
                  Align(
                    alignment: Alignment.topCenter,
                    child: Container(
                      width: w * TripWindow.shadeHandleWidthRatio,
                      height: w * TripWindow.shadeHandleHeightRatio,
                      decoration: BoxDecoration(
                        color: TripWindow.bezelDark,
                        borderRadius: BorderRadius.circular(w),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
