import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hbb/common.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

const String _releaseApiUrl =
    'https://api.github.com/repos/2026xiaoxian/xiaoxian-remote/releases/latest';
const String _userAgent = 'xiaoxian-remote-updater';
const MethodChannel _updaterChannel =
    MethodChannel('com.xiaoxian.remote/updater');

class UpdateInfo {
  final String version;
  final String notes;

  /// 安装包文件名，例如 `xiaoxian-remote-1.5.4-arm64.apk`。
  final String assetName;
  final String downloadUrl;
  final int size;
  final String currentVersion;

  /// release asset 的 `digest`，形如 `sha256:...`，可能为空。
  final String? digest;

  const UpdateInfo({
    required this.version,
    required this.notes,
    required this.assetName,
    required this.downloadUrl,
    required this.size,
    required this.currentVersion,
    this.digest,
  });
}

/// 检查 GitHub Releases 上是否有新版本；无更新返回 null。
///
/// 网络或响应异常时抛出可读异常（中文）。
Future<UpdateInfo?> checkForUpdate() async {
  final currentVersion = await _currentVersion();
  final http.Response response;
  try {
    response = await http.get(
      Uri.parse(_releaseApiUrl),
      headers: {
        'Accept': 'application/vnd.github+json',
        'User-Agent': _userAgent,
      },
    ).timeout(const Duration(seconds: 20));
  } on TimeoutException {
    throw Exception('检查更新失败：连接 GitHub 超时，请检查网络后重试。');
  } catch (e) {
    throw Exception('检查更新失败：无法连接 GitHub（$e）');
  }

  if (response.statusCode == 404) {
    throw Exception('检查更新失败：未找到发布版本。');
  }
  if (response.statusCode != 200) {
    throw Exception('检查更新失败：GitHub 返回状态码 ${response.statusCode}。');
  }

  final Map<String, dynamic> release;
  try {
    release =
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
  } catch (e) {
    throw Exception('检查更新失败：无法解析 GitHub 返回的数据（$e）。');
  }

  final tag = release['tag_name'];
  if (tag is! String || tag.isEmpty) {
    throw Exception('检查更新失败：发布信息中缺少版本号。');
  }
  final latestVersion = _extractVersion(tag);
  if (latestVersion == null) {
    throw Exception('检查更新失败：无法识别版本号 "$tag"。');
  }
  if (!_isNewer(latestVersion, currentVersion)) {
    return null;
  }

  final asset = await _selectAsset(release['assets']);
  if (asset == null) {
    throw Exception('未找到适用于当前平台（${Platform.operatingSystem}）的安装包。');
  }

  final name = asset['name'];
  final url = asset['browser_download_url'];
  if (name is! String || url is! String) {
    throw Exception('检查更新失败：安装包信息不完整。');
  }

  return UpdateInfo(
    version: latestVersion,
    notes: (release['body'] as String?) ?? '',
    assetName: name,
    downloadUrl: url,
    size: (asset['size'] as num?)?.toInt() ?? 0,
    currentVersion: currentVersion,
    digest: asset['digest'] as String?,
  );
}

/// 下载安装包到系统临时目录，并校验大小与 digest（若可用）。
Future<File> downloadUpdate(
  UpdateInfo info, {
  void Function(double progress)? onProgress,
}) async {
  final tempDir = await getTemporaryDirectory();
  final dir = Directory(p.join(tempDir.path, 'xiaoxian_update'));
  await dir.create(recursive: true);
  final file = File(p.join(dir.path, p.basename(info.assetName)));

  final client = http.Client();
  try {
    final request = http.Request('GET', Uri.parse(info.downloadUrl));
    request.headers['User-Agent'] = _userAgent;
    final response =
        await client.send(request).timeout(const Duration(seconds: 30));
    if (response.statusCode != 200) {
      throw Exception('下载安装包失败：服务器返回状态码 ${response.statusCode}。');
    }

    if (await file.exists()) {
      await file.delete();
    }
    final sink = file.openWrite();
    final total = response.contentLength ?? info.size;
    var received = 0;
    try {
      await for (final chunk in response.stream) {
        sink.add(chunk);
        received += chunk.length;
        if (total > 0) {
          onProgress?.call((received / total).clamp(0.0, 1.0).toDouble());
        }
      }
    } finally {
      await sink.flush();
      await sink.close();
    }
  } on TimeoutException {
    await _deleteQuietly(file);
    throw Exception('下载安装包失败：连接超时，请检查网络后重试。');
  } catch (e) {
    await _deleteQuietly(file);
    if (e is Exception && e.toString().startsWith('Exception: 下载安装包失败')) {
      rethrow;
    }
    throw Exception('下载安装包失败：$e');
  } finally {
    client.close();
  }

  final length = await file.length();
  if (info.size > 0 && length != info.size) {
    await _deleteQuietly(file);
    throw Exception('安装包校验失败：期望 ${info.size} 字节，实际 $length 字节，下载可能不完整。');
  }

  final digest = info.digest;
  if (digest != null && digest.startsWith('sha256:')) {
    final expected = digest.substring('sha256:'.length).toLowerCase();
    final actual = (await sha256.bind(file.openRead()).first).toString();
    if (actual != expected) {
      await _deleteQuietly(file);
      throw Exception('安装包校验失败：SHA-256 不匹配，文件可能已损坏。');
    }
  }

  onProgress?.call(1.0);
  return file;
}

/// 安装已下载的安装包。
Future<void> installUpdate(File file) async {
  if (isAndroid) {
    await _updaterChannel.invokeMethod('installApk', {'path': file.path});
    return;
  }

  if (isMacOS) {
    final result = await Process.run('open', [file.path]);
    if (result.exitCode != 0) {
      throw Exception('无法打开安装包：${result.stderr}');
    }
    return;
  }

  if (isWindows) {
    final ProcessResult result;
    if (file.path.toLowerCase().endsWith('.msi')) {
      result = await Process.run('msiexec', ['/i', file.path]);
    } else {
      result = await Process.run(file.path, []);
    }
    if (result.exitCode != 0) {
      throw Exception('安装程序启动失败（退出码 ${result.exitCode}）：${result.stderr}');
    }
    return;
  }

  throw UnsupportedError('当前平台不支持应用内安装。');
}

Future<Map<String, dynamic>?> _selectAsset(dynamic rawAssets) async {
  if (rawAssets is! List) return null;
  final assets = rawAssets.whereType<Map<String, dynamic>>().toList();

  String nameOf(Map<String, dynamic> asset) =>
      (asset['name'] as String? ?? '').toLowerCase();

  if (isAndroid) {
    for (final asset in assets) {
      final name = nameOf(asset);
      if (!name.endsWith('.apk')) continue;
      if (name.contains('arm64') || name.contains('aarch64')) return asset;
    }
    return null;
  }

  if (isMacOS) {
    final isArm = await _isMacArm64();
    for (final asset in assets) {
      final name = nameOf(asset);
      if (name.contains('universal') && name.endsWith('.dmg')) return asset;
    }
    for (final asset in assets) {
      final name = nameOf(asset);
      if (!name.endsWith('.dmg')) continue;
      final matchesArm = name.contains('arm64') ||
          name.contains('aarch64') ||
          name.contains('aarch');
      final matchesX64 = name.contains('x86_64') ||
          name.contains('x64') ||
          name.contains('amd64') ||
          name.contains('x86');
      if (isArm && matchesArm) return asset;
      if (!isArm && matchesX64) return asset;
    }
    return null;
  }

  if (isWindows) {
    final candidates = assets.where((asset) {
      final name = nameOf(asset);
      return name.endsWith('.exe') || name.endsWith('.msi');
    }).toList();
    for (final asset in candidates) {
      final name = nameOf(asset);
      if (name.contains('x86_64') ||
          name.contains('x64') ||
          name.contains('amd64')) {
        return asset;
      }
    }
    return candidates.isEmpty ? null : candidates.first;
  }

  return null;
}

Future<bool> _isMacArm64() async {
  try {
    final result = await Process.run('uname', ['-m']);
    final arch = (result.stdout as String? ?? '').trim().toLowerCase();
    return arch.contains('arm64') || arch.contains('aarch64');
  } catch (_) {
    return false;
  }
}

String? _extractVersion(String tag) {
  final match = RegExp(r'\d+(?:\.\d+)+').firstMatch(tag);
  return match?.group(0);
}

bool _isNewer(String latest, String current) {
  final latestParts =
      latest.split('.').map((e) => int.tryParse(e) ?? 0).toList();
  final currentParts =
      current.split('.').map((e) => int.tryParse(e) ?? 0).toList();
  final length = latestParts.length > currentParts.length
      ? latestParts.length
      : currentParts.length;
  for (var i = 0; i < length; i++) {
    final a = i < latestParts.length ? latestParts[i] : 0;
    final b = i < currentParts.length ? currentParts[i] : 0;
    if (a != b) return a > b;
  }
  return false;
}

Future<String> _currentVersion() async {
  if (version.isNotEmpty) return _extractVersion(version) ?? version;
  final info = await PackageInfo.fromPlatform();
  return _extractVersion(info.version) ?? info.version;
}

Future<void> _deleteQuietly(File file) async {
  try {
    if (await file.exists()) {
      await file.delete();
    }
  } catch (_) {
    // 清理临时文件失败不影响主流程。
  }
}
