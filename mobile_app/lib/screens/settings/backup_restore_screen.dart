import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import '../../theme/theme_extension.dart';
import '../../widgets/theme_wrapper.dart';
import 'settings_theme_styles.dart';

class BackupRestoreScreen extends StatefulWidget {
  const BackupRestoreScreen({super.key});

  @override
  State<BackupRestoreScreen> createState() => _BackupRestoreScreenState();
}

class _BackupRestoreScreenState extends State<BackupRestoreScreen> {
  List<FileSystemEntity> _backupFiles = [];
  bool _isLoading = false;
  File? _selectedFile;

  @override
  void initState() {
    super.initState();
    _loadBackupFiles();
  }

  Future<Directory> _backupDir() async {
    final appDir = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(appDir.path, 'backups'));
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  Future<void> _loadBackupFiles() async {
    final dir = await _backupDir();
    final files = dir
        .listSync()
        .where((f) => f.path.endsWith('.db'))
        .toList()
      ..sort((a, b) => b.statSync().modified.compareTo(a.statSync().modified));
    if (mounted) {
      setState(() {
        _backupFiles = files;
        if (_selectedFile != null &&
            !files.any((f) => f.path == _selectedFile!.path)) {
          _selectedFile = null;
        }
      });
    }
  }

  Future<void> _createBackup() async {
    setState(() => _isLoading = true);
    try {
      final dbPath = p.join(await getDatabasesPath(), 'voice_assistant.db');
      final srcFile = File(dbPath);
      if (!await srcFile.exists()) {
        _showSnackBar('数据库文件不存在，无法备份');
        return;
      }
      final dir = await _backupDir();
      final now = DateTime.now();
      final name =
          'backup_${now.year}${_pad(now.month)}${_pad(now.day)}_${_pad(now.hour)}${_pad(now.minute)}${_pad(now.second)}.db';
      await srcFile.copy(p.join(dir.path, name));
      await _loadBackupFiles();
      _showSnackBar('备份成功');
    } catch (e) {
      _showSnackBar('备份失败：$e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _restoreFromFile(File file) async {
    setState(() => _isLoading = true);
    try {
      final dbPath = p.join(await getDatabasesPath(), 'voice_assistant.db');
      // Close the current database connection
      final db = await openDatabase(dbPath);
      await db.close();
      // Overwrite with backup
      await file.copy(dbPath);
      _showSnackBar('恢复成功，请重启应用以生效');
    } catch (e) {
      _showSnackBar('恢复失败：$e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _pickExternalFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.any,
      allowMultiple: false,
    );
    if (result == null || result.files.isEmpty) return;
    final path = result.files.single.path;
    if (path == null) return;
    if (mounted) _showRestoreConfirmDialog(File(path));
  }

  void _handleRestoreButtonTap() {
    if (_selectedFile == null) {
      _showSnackBar('请先从列表中选择一个备份文件');
      return;
    }
    _showRestoreConfirmDialog(_selectedFile!);
  }

  void _showRestoreConfirmDialog(File file) {
    final dialogStyle = SettingsThemeStyles.dialogStyle(context.themeType);
    showDialog<void>(
      context: context,
      barrierColor: Colors.black.withOpacity(
        context.isGlassTheme ? 0.28 : 0.42,
      ),
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding:
            const EdgeInsets.symmetric(horizontal: 32, vertical: 40),
        child: Container(
          decoration: BoxDecoration(
            color: dialogStyle.surfaceGradient == null
                ? dialogStyle.backgroundColor
                : null,
            gradient: dialogStyle.surfaceGradient,
            borderRadius: BorderRadius.circular(context.radiusLarge + 4),
            border:
                Border.all(color: dialogStyle.borderColor, width: 1.4),
            boxShadow: [
              BoxShadow(
                color: dialogStyle.borderColor.withOpacity(0.18),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '确认恢复',
                  style: TextStyle(
                    color: dialogStyle.titleColor,
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 14),
                // 被恢复的文件信息
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: dialogStyle.actionColor.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                        color: dialogStyle.actionColor.withOpacity(0.2)),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.description_outlined,
                          size: 15, color: dialogStyle.actionColor),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          _formatFileTime(file.statSync().modified),
                          style: TextStyle(
                            fontSize: 13,
                            color: dialogStyle.actionColor,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      Text(
                        _formatFileSize(file.statSync().size),
                        style: TextStyle(
                            fontSize: 12,
                            color: dialogStyle.actionColor.withOpacity(0.7)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  '此操作将覆盖当前所有数据，建议先创建一份当前备份。',
                  style: TextStyle(
                    color: dialogStyle.bodyColor,
                    height: 1.55,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: Text('取消',
                          style: TextStyle(
                              color: dialogStyle.bodyColor, fontSize: 14)),
                    ),
                    const SizedBox(width: 4),
                    TextButton(
                      onPressed: () async {
                        Navigator.pop(ctx);
                        await _createBackup();
                        await _restoreFromFile(file);
                        if (mounted) setState(() => _selectedFile = null);
                      },
                      child: Text(
                        '先备份再恢复',
                        style: TextStyle(
                            color: dialogStyle.actionColor,
                            fontWeight: FontWeight.w600,
                            fontSize: 14),
                      ),
                    ),
                    const SizedBox(width: 4),
                    TextButton(
                      onPressed: () async {
                        Navigator.pop(ctx);
                        await _restoreFromFile(file);
                        if (mounted) setState(() => _selectedFile = null);
                      },
                      child: Text(
                        '直接恢复',
                        style: TextStyle(
                            color: Colors.red.shade400,
                            fontWeight: FontWeight.w600,
                            fontSize: 14),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showDeleteConfirmDialog(FileSystemEntity file) {
    final dialogStyle = SettingsThemeStyles.dialogStyle(context.themeType);
    showDialog<void>(
      context: context,
      barrierColor: Colors.black.withOpacity(
        context.isGlassTheme ? 0.28 : 0.42,
      ),
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding:
            const EdgeInsets.symmetric(horizontal: 32, vertical: 40),
        child: Container(
          decoration: BoxDecoration(
            color: dialogStyle.surfaceGradient == null
                ? dialogStyle.backgroundColor
                : null,
            gradient: dialogStyle.surfaceGradient,
            borderRadius: BorderRadius.circular(context.radiusLarge + 4),
            border:
                Border.all(color: dialogStyle.borderColor, width: 1.4),
            boxShadow: [
              BoxShadow(
                color: dialogStyle.borderColor.withOpacity(0.18),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '确认删除',
                  style: TextStyle(
                    color: dialogStyle.titleColor,
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  '确定要删除这份备份吗？此操作不可撤销。',
                  style: TextStyle(
                    color: dialogStyle.bodyColor,
                    height: 1.55,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: Text('取消',
                          style: TextStyle(
                              color: dialogStyle.bodyColor, fontSize: 14)),
                    ),
                    const SizedBox(width: 4),
                    TextButton(
                      onPressed: () async {
                        Navigator.pop(ctx);
                        try {
                          await file.delete();
                          await _loadBackupFiles();
                          _showSnackBar('已删除');
                        } catch (e) {
                          _showSnackBar('删除失败：$e');
                        }
                      },
                      child: Text(
                        '删除',
                        style: TextStyle(
                            color: Colors.red.shade400,
                            fontWeight: FontWeight.w600,
                            fontSize: 14),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showSnackBar(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), duration: const Duration(seconds: 2)),
    );
  }

  String _pad(int n) => n.toString().padLeft(2, '0');

  String _formatFileTime(DateTime dt) =>
      '${dt.year}-${_pad(dt.month)}-${_pad(dt.day)}  ${_pad(dt.hour)}:${_pad(dt.minute)}:${_pad(dt.second)}';

  String _formatFileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  @override
  Widget build(BuildContext context) {
    return ThemeWrapper(
      child: Scaffold(
        backgroundColor: (context.isGlassTheme || context.isWarmNightTheme || context.isGirlishTheme)
            ? Colors.transparent
            : context.backgroundColor,
        appBar: AppBar(
          title: Text('数据备份与恢复', style: context.titleStyle),
          backgroundColor: (context.isGlassTheme || context.isWarmNightTheme || context.isGirlishTheme)
              ? Colors.transparent
              : context.backgroundColor,
          elevation: 0,
          leading: IconButton(
            icon: Icon(Icons.arrow_back_ios_rounded,
                color: context.primaryTextColor),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        body: SafeArea(
          child: Column(
            children: [
              // ── 温馨提示 ─────────────────────────────
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.amber.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: Colors.amber.withOpacity(0.3),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.tips_and_updates_outlined,
                          size: 18, color: Colors.amber.shade700),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '温馨提示：更新应用前可先备份数据，防止数据丢失。',
                          style: TextStyle(
                            fontSize: 13,
                            color: context.secondaryTextColor,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // ── 操作按钮 ─────────────────────────────
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(
                  children: [
                    Expanded(
                      child: _buildActionButton(
                        context,
                        icon: Icons.backup_outlined,
                        label: '备份',
                        color: context.accentColor,
                        onTap: _isLoading ? null : _createBackup,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildActionButton(
                        context,
                        icon: Icons.restore_outlined,
                        label: '恢复',
                        color: const Color(0xFF26A69A),
                        onTap: _isLoading ? null : _handleRestoreButtonTap,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildActionButton(
                        context,
                        icon: Icons.folder_open_outlined,
                        label: '外部导入',
                        color: const Color(0xFF7B61FF),
                        onTap: _isLoading ? null : _pickExternalFile,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 8),

              // ── 备份列表标题 ──────────────────────────
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    Text(
                      '历史备份',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: context.primaryTextColor,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '（${_backupFiles.length}）',
                      style: TextStyle(
                        fontSize: 13,
                        color: context.secondaryTextColor,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),

              // ── 备份列表 ──────────────────────────────
              Expanded(
                child: _backupFiles.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.cloud_off_outlined,
                                size: 48,
                                color:
                                    context.secondaryTextColor.withOpacity(0.4)),
                            const SizedBox(height: 12),
                            Text(
                              '暂无备份记录',
                              style: TextStyle(
                                  color: context.secondaryTextColor,
                                  fontSize: 14),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '点击上方「备份」按钮创建第一份备份',
                              style: TextStyle(
                                  color: context.secondaryTextColor
                                      .withOpacity(0.6),
                                  fontSize: 12),
                            ),
                          ],
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: _backupFiles.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final file = _backupFiles[index];
                          final stat = file.statSync();
                          final fileName = p.basename(file.path);
                          return _buildBackupItem(
                            context,
                            fileName: fileName,
                            time: stat.modified,
                            size: stat.size,
                            isSelected: _selectedFile?.path == file.path,
                            onTap: () => setState(() {
                              _selectedFile =
                                  _selectedFile?.path == file.path
                                      ? null
                                      : File(file.path);
                            }),
                            onDelete: () => _showDeleteConfirmDialog(file),
                          );
                        },
                      ),
              ),

              if (_isLoading)
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: LinearProgressIndicator(
                    color: context.accentColor,
                    backgroundColor: context.accentColor.withOpacity(0.15),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActionButton(
    BuildContext context, {
    required IconData icon,
    required String label,
    required Color color,
    VoidCallback? onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 18),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: color.withOpacity(0.25)),
          ),
          child: Column(
            children: [
              Icon(icon, color: color, size: 28),
              const SizedBox(height: 6),
              Text(
                label,
                style: TextStyle(
                  color: color,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBackupItem(
    BuildContext context, {
    required String fileName,
    required DateTime time,
    required int size,
    required bool isSelected,
    required VoidCallback onTap,
    required VoidCallback onDelete,
  }) {
    final accent = context.accentColor;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      decoration: BoxDecoration(
        color: isSelected
            ? accent.withOpacity(0.12)
            : context.isGlassTheme
                ? Colors.white.withOpacity(0.05)
                : context.backgroundColor,
        borderRadius: BorderRadius.circular(context.radiusMedium),
        border: Border.all(
          color: isSelected ? accent : accent.withOpacity(0.22),
          width: isSelected ? 2.0 : 1.0,
        ),
        boxShadow: isSelected
            ? [
                BoxShadow(
                  color: accent.withOpacity(0.15),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                )
              ]
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(context.radiusMedium),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(context.radiusMedium),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 28,
                  height: 28,
                  child: Icon(
                    Icons.description_outlined,
                    size: 28,
                    color: isSelected ? accent : accent.withOpacity(0.55),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _formatFileTime(time),
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: context.primaryTextColor,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _formatFileSize(size),
                        style: TextStyle(
                          fontSize: 12,
                          color: context.secondaryTextColor,
                        ),
                      ),
                    ],
                  ),
                ),
                if (isSelected)
                  Container(
                    margin: const EdgeInsets.only(right: 4),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                    decoration: BoxDecoration(
                      color: accent.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      '已选',
                      style: TextStyle(
                        fontSize: 11,
                        color: accent,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                IconButton(
                  icon: Icon(Icons.delete_outline_rounded,
                      size: 20, color: Colors.red.shade300),
                  onPressed: onDelete,
                  tooltip: '删除备份',
                  splashRadius: 20,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
