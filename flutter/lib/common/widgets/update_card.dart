import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_hbb/common.dart';
import 'package:flutter_hbb/consts.dart';
import 'package:flutter_hbb/utils/update_service.dart';

/// 内嵌式检查更新组件，供桌面与安卓设置页复用。
class UpdateCard extends StatefulWidget {
  const UpdateCard({super.key});

  @override
  State<UpdateCard> createState() => _UpdateCardState();
}

enum _UpdateStatus {
  idle,
  checking,
  upToDate,
  noRelease,
  available,
  downloading,
  downloaded,
  error,
}

class _UpdateCardState extends State<UpdateCard> {
  _UpdateStatus _status = _UpdateStatus.idle;
  UpdateInfo? _info;
  File? _file;
  double _progress = 0;
  String _error = '';

  bool get _busy =>
      _status == _UpdateStatus.checking || _status == _UpdateStatus.downloading;

  String get _currentVersion {
    final info = _info;
    if (info != null) return info.currentVersion;
    return version.isEmpty ? '未知' : version;
  }

  Future<void> _check() async {
    setState(() {
      _status = _UpdateStatus.checking;
      _error = '';
      _progress = 0;
      _file = null;
    });
    try {
      final info = await checkForUpdate();
      if (!mounted) return;
      setState(() {
        _info = info;
        _status =
            info == null ? _UpdateStatus.upToDate : _UpdateStatus.available;
      });
    } catch (e) {
      if (!mounted) return;
      if (_isNoRelease(e)) {
        setState(() {
          _info = null;
          _status = _UpdateStatus.noRelease;
        });
      } else {
        setState(() {
          _status = _UpdateStatus.error;
          _error = _readableError(e);
        });
      }
    }
  }

  Future<void> _download() async {
    final info = _info;
    if (info == null) return;
    setState(() {
      _status = _UpdateStatus.downloading;
      _error = '';
      _progress = 0;
    });
    try {
      final file = await downloadUpdate(info, onProgress: (p) {
        if (!mounted) return;
        setState(() => _progress = p);
      });
      if (!mounted) return;
      setState(() {
        _file = file;
        _status = _UpdateStatus.downloaded;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _status = _UpdateStatus.error;
        _error = _readableError(e);
      });
    }
  }

  Future<void> _install() async {
    final file = _file;
    if (file == null) return;
    try {
      await installUpdate(file);
      if (!mounted) return;
      if (!isAndroid) {
        showToast('已打开安装包，请按提示完成安装。');
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _status = _UpdateStatus.error;
        _error = _readableError(e);
      });
    }
  }

  Future<void> _retry() async {
    if (_file != null) {
      await _install();
    } else if (_info != null) {
      await _download();
    } else {
      await _check();
    }
  }

  // update_service 把 HTTP 404 转成这条固定文案，这里视为“暂无可用更新”。
  bool _isNoRelease(Object error) => error.toString().contains('未找到发布版本');

  String _readableError(Object error) {
    const prefix = 'Exception: ';
    final text = error.toString();
    return text.startsWith(prefix) ? text.substring(prefix.length) : text;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final info = _info;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: XSpacing.md,
          runSpacing: XSpacing.sm,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text('当前版本：$_currentVersion', style: XText.body),
            ElevatedButton(
              onPressed: _busy ? null : _check,
              child: Text(_status == _UpdateStatus.checking ? '检查中…' : '检查更新'),
            ),
          ],
        ),
        if (_status == _UpdateStatus.checking) ...[
          const SizedBox(height: XSpacing.sm),
          Row(
            children: [
              const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              const SizedBox(width: XSpacing.sm),
              Expanded(
                child: Text('正在检查更新…', style: XText.caption),
              ),
            ],
          ),
        ],
        if (_status == _UpdateStatus.upToDate) ...[
          const SizedBox(height: XSpacing.sm),
          _message(theme, Icons.check_circle_outline, '已是最新版本'),
        ],
        if (_status == _UpdateStatus.noRelease) ...[
          const SizedBox(height: XSpacing.sm),
          _message(theme, Icons.info_outline, '暂无可用更新'),
        ],
        if (_status == _UpdateStatus.available && info != null) ...[
          const SizedBox(height: XSpacing.md),
          Text(
            '发现新版本 ${info.version}',
            style: XText.body.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: XSpacing.sm),
          _notes(context),
          const SizedBox(height: XSpacing.md),
          ElevatedButton(
            onPressed: _download,
            child: const Text('下载更新'),
          ),
        ],
        if (_status == _UpdateStatus.downloading) ...[
          const SizedBox(height: XSpacing.md),
          Text('正在下载安装包…', style: XText.caption),
          const SizedBox(height: XSpacing.sm),
          LinearProgressIndicator(value: _progress),
          const SizedBox(height: XSpacing.xs),
          Text(
            '${(_progress * 100).toStringAsFixed(0)}%',
            style: XText.caption,
          ),
        ],
        if (_status == _UpdateStatus.downloaded && info != null) ...[
          const SizedBox(height: XSpacing.md),
          _message(theme, Icons.download_done, '新版本 ${info.version} 安装包已下载完成'),
          const SizedBox(height: XSpacing.sm),
          ElevatedButton(
            onPressed: _install,
            child: Text(isAndroid ? '安装更新' : '打开安装包'),
          ),
        ],
        if (_status == _UpdateStatus.error) ...[
          const SizedBox(height: XSpacing.sm),
          Text(_error, style: TextStyle(color: theme.colorScheme.error)),
          const SizedBox(height: XSpacing.sm),
          ElevatedButton(
            onPressed: _retry,
            child: const Text('重试'),
          ),
        ],
      ],
    );
  }

  Widget _message(ThemeData theme, IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 18, color: theme.colorScheme.primary),
        const SizedBox(width: XSpacing.xs),
        Expanded(child: Text(text, style: XText.body)),
      ],
    );
  }

  Widget _notes(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final notes = _info?.notes.trim() ?? '';
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(maxHeight: 160),
      padding: const EdgeInsets.all(XSpacing.sm),
      decoration: BoxDecoration(
        color: isDark ? XColors.pageBackgroundDark : XColors.pageBackground,
        borderRadius: BorderRadius.circular(XRadii.input),
      ),
      child: SingleChildScrollView(
        child: Text(
          notes.isEmpty ? '暂无更新说明' : notes,
          style: XText.caption.copyWith(
            color: isDark ? XColors.textSecondaryDark : XColors.textSecondary,
          ),
        ),
      ),
    );
  }
}
