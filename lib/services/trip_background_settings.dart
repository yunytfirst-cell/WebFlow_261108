import 'dart:convert';
import 'dart:io';
import 'dart:ui' show Offset;
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../widgets/modes/trip_frame.dart';

/// Trip 모드 창문 안 영상 목록 (설정 '여행배경').
/// v1.17.0 사용자 지시 "폴더만 설정하면 폴더 안의 모든 동영상을 연속해서, 파일 선택이면 선택한 파일만 연속해서".
/// [folder]가 있으면 폴더 안 영상 전부(이름순, 하위 폴더 제외), 없으면 [files]를 고른 순서대로.
/// 마지막 영상이 끝나면 처음으로 돌아간다(1개면 반복).
/// v1.18.0 사용자 지시 "영상설정 URL·파일 모드 2개, 선택해서 사용": [mode]가 [TripSource.url]이면
/// [urls](위→아래 순서)를 lib/trip_url/의 TripUrlWindow가 재생한다. 파일 목록과 URL 목록은 따로 기억한다.
enum TripSource { file, url }

@immutable
class TripBackground {
  final String folder;
  final List<String> files;
  final TripSource mode;
  final List<String> urls;

  /// 액자 종류·볼록 렌즈·액자 안 영상 위치(가로·세로 -1~1, 0 = 가운데) (v1.19.0)
  final TripFrame frame;
  final bool lens;
  final Offset pan;

  const TripBackground({
    this.folder = '',
    this.files = const [],
    this.mode = TripSource.file,
    this.urls = const [],
    this.frame = TripFrame.airplane,
    this.lens = false,
    this.pan = Offset.zero,
  });

  /// URL 모드이고 주소가 있으면 URL로 재생
  bool get useUrl => mode == TripSource.url && urls.isNotEmpty;

  TripBackground copyWith({
    String? folder,
    List<String>? files,
    TripSource? mode,
    List<String>? urls,
    TripFrame? frame,
    bool? lens,
    Offset? pan,
  }) => TripBackground(
    folder: folder ?? this.folder,
    files: files ?? this.files,
    mode: mode ?? this.mode,
    urls: urls ?? this.urls,
    frame: frame ?? this.frame,
    lens: lens ?? this.lens,
    pan: pan ?? this.pan,
  );

  static const TripBackground none = TripBackground();

  /// 영상으로 보는 확장자 (TripWindow.videoExtensions와 같음)
  static const List<String> videoExtensions = [
    '.mp4',
    '.mov',
    '.avi',
    '.wmv',
    '.mkv',
  ];

  static bool isVideo(String path) =>
      videoExtensions.contains(p.extension(path).toLowerCase());

  bool get isEmpty => folder.isEmpty && files.isEmpty && urls.isEmpty;

  /// 지금 재생할 영상 경로 목록. 폴더는 부를 때마다 다시 읽는다(영상을 넣고 빼도 반영).
  List<String> playlist() {
    if (folder.isNotEmpty) {
      try {
        final dir = Directory(folder);
        if (!dir.existsSync()) return const [];
        final list =
            dir
                .listSync(followLinks: false)
                .whereType<File>()
                .map((f) => f.path)
                .where(isVideo)
                .toList()
              ..sort(
                (a, b) => p
                    .basename(a)
                    .toLowerCase()
                    .compareTo(p.basename(b).toLowerCase()),
              );
        return list;
      } catch (e) {
        debugPrint('여행배경 폴더 읽기 에러: $e');
        return const [];
      }
    }
    return files.where(isVideo).toList();
  }

  /// 설정 창에 보일 한 줄
  String get label {
    if (mode == TripSource.url) {
      if (urls.isEmpty) return 'URL 없음';
      return urls.length == 1 ? urls.first : '${urls.first} 외 ${urls.length - 1}개';
    }
    if (folder.isNotEmpty) return '폴더: ${p.basename(folder)}';
    if (files.isEmpty) return '';
    final first = p.basename(files.first);
    return files.length == 1 ? first : '$first 외 ${files.length - 1}개';
  }

  @override
  bool operator ==(Object other) =>
      other is TripBackground &&
      other.folder == folder &&
      listEquals(other.files, files) &&
      other.mode == mode &&
      listEquals(other.urls, urls) &&
      other.frame == frame &&
      other.lens == lens &&
      other.pan == pan;

  @override
  int get hashCode =>
      Object.hash(folder, Object.hashAll(files), mode, Object.hashAll(urls), frame, lens, pan);
}

/// [TripBackground]를 문서 폴더의 FlowSettings/trip_background.json에 저장한다. 없거나 깨졌으면 빈 값.
/// 예전(1.16.x 이하) 파일은 `videoPath` 한 개 → 파일 1개 선택으로 읽는다.
class TripBackgroundSettings {
  static const String folderName = 'FlowSettings';
  static const String fileName = 'trip_background.json';
  static const String pathKey = 'videoPath'; // 예전 한 파일 (읽기만)
  static const String folderKey = 'folder';
  static const String filesKey = 'files';
  static const String modeKey = 'mode'; // 'file' | 'url' (v1.18.0, 없으면 file)
  static const String urlsKey = 'urls';
  // v1.19.0 (없으면 비행기 창문·렌즈 끔·가운데)
  static const String frameKey = 'frame', lensKey = 'lens';
  static const String panXKey = 'panX', panYKey = 'panY';

  /// 테스트에서 저장 위치를 바꿀 때 쓴다.
  static Directory? overrideDirectory;

  static Future<File> _file() async {
    final base = overrideDirectory ?? await getApplicationDocumentsDirectory();
    final dir = Directory('${base.path}/$folderName');
    if (!await dir.exists()) await dir.create(recursive: true);
    return File('${dir.path}/$fileName');
  }

  static Future<TripBackground> load() async {
    try {
      final file = await _file();
      if (!await file.exists()) return TripBackground.none;
      final data = jsonDecode(await file.readAsString());
      if (data is! Map) return TripBackground.none;
      final folder = data[folderKey];
      final files = data[filesKey];
      final legacy = data[pathKey];
      final urls = data[urlsKey];
      double pan(String key) =>
          data[key] is num ? (data[key] as num).toDouble() : 0;
      return TripBackground(
        mode: data[modeKey] == TripSource.url.name
            ? TripSource.url
            : TripSource.file,
        urls: urls is List ? urls.whereType<String>().toList() : const [],
        frame: TripFrame.byName(data[frameKey]),
        lens: data[lensKey] == true,
        pan: TripPan.clamp(Offset(pan(panXKey), pan(panYKey))),
        folder: folder is String ? folder : '',
        files: files is List
            ? files.whereType<String>().toList()
            : (legacy is String && legacy.isNotEmpty ? [legacy] : const []),
      );
    } catch (e) {
      debugPrint('여행배경 설정 로드 에러: $e');
      return TripBackground.none;
    }
  }

  static Future<void> save(TripBackground value) async {
    try {
      final file = await _file();
      await file.writeAsString(
        jsonEncode({
          folderKey: value.folder,
          filesKey: value.files,
          modeKey: value.mode.name,
          urlsKey: value.urls,
          frameKey: value.frame.name,
          lensKey: value.lens,
          panXKey: value.pan.dx,
          panYKey: value.pan.dy,
        }),
      );
    } catch (e) {
      debugPrint('여행배경 설정 저장 에러: $e');
    }
  }
}
