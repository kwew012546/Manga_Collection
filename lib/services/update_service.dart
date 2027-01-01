import 'dart:async';
import 'dart:convert';
import 'dart:io';

enum UpdateStatus { upToDate, updateAvailable, error }

class UpdateInfo {
  final UpdateStatus status;
  final String latestVersion;
  final String downloadUrl;
  final String releaseNotes;
  final String errorMessage;

  const UpdateInfo({
    required this.status,
    required this.latestVersion,
    required this.downloadUrl,
    this.releaseNotes = '',
    this.errorMessage = '',
  });
}

class UpdateService {
  static const String currentVersion = '1.4.0';
  static const String repoOwner = 'kwew012546';
  static const String repoName = 'Manga_Collection';
  static const String releasesPageUrl = 'https://github.com/$repoOwner/$repoName/releases';
  static const String latestReleaseApiUrl = 'https://api.github.com/repos/$repoOwner/$repoName/releases/latest';

  /// Strips leading 'v'/'V', '+build', and '-prerelease', returning numeric segments.
  static List<int>? _parseVersionSegments(String raw) {
    final cleaned = raw.trim().replaceFirst(RegExp(r'^[vV]'), '').split('+').first.split('-').first.trim();
    if (cleaned.isEmpty) return null;
    final parts = cleaned.split('.');
    final nums = <int>[];
    for (final part in parts) {
      final value = int.tryParse(part);
      if (value == null || value < 0) return null;
      nums.add(value);
    }
    return nums.isEmpty ? null : nums;
  }

  /// Numerically compares two semver strings (e.g., "v1.10.0" > "1.9.0").
  static bool isNewerVersion(String latest, String current) {
    final latestSegs = _parseVersionSegments(latest);
    final currentSegs = _parseVersionSegments(current);
    if (latestSegs == null || currentSegs == null) return false;

    final maxLen = latestSegs.length > currentSegs.length ? latestSegs.length : currentSegs.length;
    for (int i = 0; i < maxLen; i++) {
      final l = i < latestSegs.length ? latestSegs[i] : 0;
      final c = i < currentSegs.length ? currentSegs[i] : 0;
      if (l != c) return l > c;
    }
    return false;
  }

  /// Pure parser for GitHub Releases `/releases/latest` JSON payload (easily unit-testable).
  static UpdateInfo parseReleaseJson(String responseBody, {String current = currentVersion}) {
    try {
      final decoded = jsonDecode(responseBody);
      if (decoded is! Map<String, dynamic>) {
        return const UpdateInfo(
          status: UpdateStatus.error,
          latestVersion: currentVersion,
          downloadUrl: releasesPageUrl,
          errorMessage: 'ข้อมูลเวอร์ชันจาก GitHub ไม่ถูกต้อง',
        );
      }

      final tag = decoded['tag_name']?.toString().trim() ?? '';
      if (tag.isEmpty) {
        return UpdateInfo(
          status: UpdateStatus.upToDate,
          latestVersion: current,
          downloadUrl: releasesPageUrl,
        );
      }

      String downloadUrl = decoded['html_url']?.toString().trim() ?? releasesPageUrl;
      final assets = decoded['assets'];
      if (assets is List) {
        for (final asset in assets) {
          if (asset is Map) {
            final name = asset['name']?.toString().toLowerCase() ?? '';
            final url = asset['browser_download_url']?.toString().trim() ?? '';
            if (name.endsWith('.apk') && url.isNotEmpty) {
              downloadUrl = url;
              break;
            }
          }
        }
      }

      final notes = decoded['body']?.toString().trim() ?? '';
      final normalizedLatest = tag.replaceFirst(RegExp(r'^[vV]'), '');

      if (isNewerVersion(tag, current)) {
        return UpdateInfo(
          status: UpdateStatus.updateAvailable,
          latestVersion: normalizedLatest,
          downloadUrl: downloadUrl,
          releaseNotes: notes,
        );
      }

      return UpdateInfo(
        status: UpdateStatus.upToDate,
        latestVersion: normalizedLatest,
        downloadUrl: downloadUrl,
        releaseNotes: notes,
      );
    } catch (_) {
      return const UpdateInfo(
        status: UpdateStatus.error,
        latestVersion: currentVersion,
        downloadUrl: releasesPageUrl,
        errorMessage: 'ไม่สามารถอ่านข้อมูลอัปเดตได้',
      );
    }
  }

  /// Fetches latest GitHub Release using dart:io HttpClient (zero extra HTTP dependencies).
  static Future<UpdateInfo> checkForUpdate({String current = currentVersion}) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 6);
    try {
      final request = await client
          .getUrl(Uri.parse(latestReleaseApiUrl))
          .timeout(const Duration(seconds: 8));
      request.headers.set(HttpHeaders.userAgentHeader, 'KOMA-MangaApp/$current');
      request.headers.set(HttpHeaders.acceptHeader, 'application/vnd.github+json');

      final response = await request.close().timeout(const Duration(seconds: 8));

      if (response.statusCode == 404) {
        // Repo has no published Release yet — treat cleanly as up-to-date
        return UpdateInfo(
          status: UpdateStatus.upToDate,
          latestVersion: current,
          downloadUrl: releasesPageUrl,
        );
      }

      if (response.statusCode == 403) {
        return UpdateInfo(
          status: UpdateStatus.error,
          latestVersion: current,
          downloadUrl: releasesPageUrl,
          errorMessage: 'เกินโควต้าเช็กอัปเดตชั่วคราว กรุณาลองใหม่ภายหลัง',
        );
      }

      if (response.statusCode != 200) {
        return UpdateInfo(
          status: UpdateStatus.error,
          latestVersion: current,
          downloadUrl: releasesPageUrl,
          errorMessage: 'เซิร์ฟเวอร์ตอบกลับสถานะ ${response.statusCode}',
        );
      }

      final body = await response.transform(utf8.decoder).join().timeout(const Duration(seconds: 8));
      return parseReleaseJson(body, current: current);
    } on SocketException {
      return UpdateInfo(
        status: UpdateStatus.error,
        latestVersion: current,
        downloadUrl: releasesPageUrl,
        errorMessage: 'ไม่สามารถเชื่อมต่ออินเทอร์เน็ตได้',
      );
    } on TimeoutException {
      return UpdateInfo(
        status: UpdateStatus.error,
        latestVersion: current,
        downloadUrl: releasesPageUrl,
        errorMessage: 'หมดเวลาเชื่อมต่อ กรุณาลองใหม่อีกครั้ง',
      );
    } catch (_) {
      return UpdateInfo(
        status: UpdateStatus.error,
        latestVersion: current,
        downloadUrl: releasesPageUrl,
        errorMessage: 'เกิดข้อผิดพลาดระหว่างเช็กอัปเดต',
      );
    } finally {
      client.close(force: true);
    }
  }
}
