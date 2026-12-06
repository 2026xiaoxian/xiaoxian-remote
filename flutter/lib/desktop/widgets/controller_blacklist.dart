import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_hbb/common.dart';
import 'package:flutter_hbb/common/widgets/xiaoxian_ui.dart';
import 'package:flutter_hbb/consts.dart';
import 'package:flutter_hbb/models/platform_model.dart';

/// 管理连接过本机的控制端：查看、拉黑、解除拉黑或删除记录。
class ControllerBlacklistCard extends StatefulWidget {
  const ControllerBlacklistCard({super.key});

  @override
  State<ControllerBlacklistCard> createState() =>
      _ControllerBlacklistCardState();
}

class _ControllerEntry {
  const _ControllerEntry({
    required this.id,
    required this.controllerId,
    required this.name,
    required this.platform,
    required this.lastSeen,
    required this.blacklisted,
  });

  /// Key of the peer-config record, used for update/delete.
  final String id;

  /// Device ID shown to the user.
  final String controllerId;
  final String name;
  final String platform;
  final int lastSeen;
  final bool blacklisted;
}

class _ControllerBlacklistCardState extends State<ControllerBlacklistCard> {
  List<_ControllerEntry>? _entries;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final raw = await bind.mainLoadRecentPeersForAb(filter: '[]');
      final entries = <_ControllerEntry>[];
      if (raw.isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is! List) {
          throw const FormatException('返回数据格式不正确');
        }
        for (final item in decoded) {
          if (item is! Map) continue;
          final id = (item['id'] ?? '').toString();
          if (id.isEmpty) continue;
          if (bind.mainGetPeerOptionSync(id: id, key: 'role') != 'controller') {
            continue;
          }
          final controllerId =
              bind.mainGetPeerOptionSync(id: id, key: 'controller-id');
          entries.add(_ControllerEntry(
            id: id,
            controllerId: controllerId.isEmpty ? id : controllerId,
            name: bind.mainGetPeerOptionSync(id: id, key: 'controller-name'),
            platform:
                bind.mainGetPeerOptionSync(id: id, key: 'controller-platform'),
            lastSeen: int.tryParse(bind.mainGetPeerOptionSync(
                    id: id, key: 'controller-last-seen')) ??
                0,
            blacklisted:
                bind.mainGetPeerOptionSync(id: id, key: 'blacklisted') == 'Y',
          ));
        }
      }
      entries.sort((a, b) => b.lastSeen.compareTo(a.lastSeen));
      if (!mounted) return;
      setState(() {
        _entries = entries;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = '加载控制端记录失败：$e';
      });
    }
  }

  Future<void> _setBlacklisted(_ControllerEntry entry, bool blacklisted) async {
    try {
      final ok = bind.mainSetPeerOptionSync(
        id: entry.id,
        key: 'blacklisted',
        value: blacklisted ? 'Y' : 'N',
      );
      if (!mounted) return;
      if (!ok) {
        showToast('操作失败，请稍后重试');
        return;
      }
      showToast(blacklisted ? '已拉黑该控制端' : '已解除拉黑');
      await _load();
    } catch (e) {
      if (!mounted) return;
      showToast('操作失败：$e');
    }
  }

  Future<void> _delete(_ControllerEntry entry) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('删除控制端记录'),
        content: const Text('删除后该控制端仍可通过设备 ID + 密码连接，确认删除记录？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('删除'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await bind.mainRemovePeer(id: entry.id);
      if (!mounted) return;
      showToast('已删除控制端记录');
      await _load();
    } catch (e) {
      if (!mounted) return;
      showToast('操作失败：$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final secondary =
        isDark ? XColors.textSecondaryDark : XColors.textSecondary;

    Widget body;
    if (_error != null) {
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _error!,
            style: XText.caption
                .copyWith(color: Theme.of(context).colorScheme.error),
          ),
          const SizedBox(height: XSpacing.sm),
          TextButton(
            onPressed: _load,
            style: TextButton.styleFrom(foregroundColor: XColors.primary),
            child: const Text('重试'),
          ),
        ],
      );
    } else if (_entries == null) {
      body = const Padding(
        padding: EdgeInsets.symmetric(vertical: XSpacing.xl),
        child: Center(
          child: SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(strokeWidth: 2.5),
          ),
        ),
      );
    } else if (_entries!.isEmpty) {
      body = const Padding(
        padding: EdgeInsets.symmetric(vertical: XSpacing.xl),
        child: Center(
          child: Text('暂无控制端连接记录', style: XText.body),
        ),
      );
    } else {
      final rows = <Widget>[];
      for (var i = 0; i < _entries!.length; i++) {
        if (i > 0) {
          rows.add(Divider(
            height: 1,
            color: isDark ? XColors.dividerDark : XColors.divider,
          ));
        }
        rows.add(_buildRow(context, _entries![i]));
      }
      body = Column(children: rows);
    }

    return XCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text('控制端管理', style: XText.title),
              ),
              if (_loading)
                const Padding(
                  padding: EdgeInsets.only(right: XSpacing.sm),
                  child: SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                )
              else
                IconButton(
                  tooltip: '刷新',
                  onPressed: _load,
                  icon: const Icon(Icons.refresh, size: 20),
                ),
            ],
          ),
          Text(
            '管理可以远程控制本机的设备；拉黑后即使密码正确也无法连接。',
            style: XText.caption.copyWith(color: secondary),
          ),
          const SizedBox(height: XSpacing.md),
          Divider(
            height: 1,
            color: isDark ? XColors.dividerDark : XColors.divider,
          ),
          body,
        ],
      ),
    );
  }

  Widget _buildRow(BuildContext context, _ControllerEntry entry) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final secondary =
        isDark ? XColors.textSecondaryDark : XColors.textSecondary;
    final name = entry.name.trim().isEmpty ? '未知设备' : entry.name.trim();
    final platform =
        entry.platform.trim().isEmpty ? '未知平台' : entry.platform.trim();

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: XSpacing.md),
      child: Row(
        children: [
          Icon(
            Icons.computer_outlined,
            size: 24,
            color: entry.blacklisted ? secondary : XColors.primary,
          ),
          const SizedBox(width: XSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: XText.body.copyWith(
                          color: theme.colorScheme.onSurface,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (entry.blacklisted) ...[
                      const SizedBox(width: XSpacing.sm),
                      _buildBlacklistedTag(theme),
                    ],
                  ],
                ),
                const SizedBox(height: XSpacing.xs),
                Text(
                  'ID: ${entry.controllerId} · 平台: $platform',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: XText.caption.copyWith(color: secondary),
                ),
                const SizedBox(height: 2),
                Text(
                  '最后连接: ${_formatTimestamp(entry.lastSeen)}',
                  style: XText.caption.copyWith(color: secondary),
                ),
              ],
            ),
          ),
          const SizedBox(width: XSpacing.sm),
          TextButton(
            onPressed: () => _setBlacklisted(entry, !entry.blacklisted),
            style: TextButton.styleFrom(
              foregroundColor:
                  entry.blacklisted ? XColors.primary : theme.colorScheme.error,
            ),
            child: Text(entry.blacklisted ? '解除拉黑' : '拉黑'),
          ),
          IconButton(
            tooltip: '删除',
            onPressed: () => _delete(entry),
            icon: Icon(Icons.delete_outline, size: 20, color: secondary),
          ),
        ],
      ),
    );
  }

  Widget _buildBlacklistedTag(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: XSpacing.sm,
        vertical: 1,
      ),
      decoration: BoxDecoration(
        color: theme.colorScheme.error.withOpacity(0.12),
        borderRadius: BorderRadius.circular(XRadii.input),
      ),
      child: Text(
        '已拉黑',
        style: XText.caption.copyWith(color: theme.colorScheme.error),
      ),
    );
  }
}

String _formatTimestamp(int milliseconds) {
  if (milliseconds <= 0) return '—';
  final time = DateTime.fromMillisecondsSinceEpoch(milliseconds);
  String two(int value) => value.toString().padLeft(2, '0');
  return '${time.year}-${two(time.month)}-${two(time.day)} '
      '${two(time.hour)}:${two(time.minute)}';
}
