import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// 배경으로 쓰는 영상·그림 파일
class MediaFiles {
  /// 영상으로 보는 확장자 (PC 배경·여행배경 공통. URL 영상은 TripUrlScripts에 따로)
  static const List<String> videoExtensions = [
    '.mp4',
    '.mov',
    '.avi',
    '.wmv',
    '.mkv',
  ];

  static bool isVideo(String path) =>
      videoExtensions.any((ext) => path.toLowerCase().endsWith(ext));

  /// 고른 파일을 앱 폴더 bg_media에 복사하고 복사본 경로를 돌려준다.
  static Future<String> copyToAppFolder(String originalPath) async {
    final directory = await getApplicationSupportDirectory();
    final bgFolder = Directory('${directory.path}/bg_media');
    if (!await bgFolder.exists()) await bgFolder.create(recursive: true);
    String newPath = '${bgFolder.path}/${p.basename(originalPath)}';
    await File(originalPath).copy(newPath);
    return newPath;
  }
}
