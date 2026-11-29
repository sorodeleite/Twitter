import 'dart:io';

import 'package:gal/gal.dart';
import 'package:path_provider/path_provider.dart';

class ExternalMediaDownloadService {
  static Future<void> saveImage(String source) async {
    if (source.startsWith('http://') || source.startsWith('https://')) {
      final file = await _download(source, '.jpg');
      try {
        await Gal.putImage(file.path, album: 'Twitter');
      } finally {
        if (await file.exists()) await file.delete();
      }
      return;
    }
    final file = File(source);
    if (!await file.exists()) throw Exception('Arquivo de imagem não encontrado.');
    await Gal.putImage(file.path, album: 'Twitter');
  }

  static Future<void> saveVideo(String source) async {
    final file = await _download(source, '.mp4');
    try {
      await Gal.putVideo(file.path, album: 'Twitter');
    } finally {
      if (await file.exists()) await file.delete();
    }
  }

  static Future<File> _download(String source, String fallbackExtension) async {
    final uri = Uri.parse(source);
    final extension = _extension(uri.path, fallbackExtension);
    final directory = await getTemporaryDirectory();
    final file = File('${directory.path}/twitter_${DateTime.now().microsecondsSinceEpoch}$extension');
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
    try {
      final request = await client.getUrl(uri);
      request.headers.set(
        HttpHeaders.userAgentHeader,
        'Mozilla/5.0 (Linux; Android 14) AppleWebKit/537.36 Chrome/124 Mobile Safari/537.36',
      );
      final response = await request.close().timeout(const Duration(minutes: 2));
      if (response.statusCode != HttpStatus.ok) {
        throw HttpException('Não foi possível baixar o arquivo (${response.statusCode}).');
      }
      final sink = file.openWrite();
      await response.pipe(sink).timeout(const Duration(minutes: 3));
      if (await file.length() == 0) {
        await file.delete();
        throw Exception('O arquivo recebido está vazio.');
      }
      return file;
    } catch (_) {
      if (await file.exists()) await file.delete();
      rethrow;
    } finally {
      client.close(force: true);
    }
  }

  static String _extension(String path, String fallback) {
    final match = RegExp(r'\.(jpg|jpeg|png|webp|gif|mp4|mov)$', caseSensitive: false)
        .firstMatch(path);
    return match == null ? fallback : '.${match.group(1)!.toLowerCase()}';
  }
}
