import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/theme_provider.dart';
import '../../theme/theme_extension.dart';
import '../../widgets/theme_wrapper.dart';
import '../notes/type_management_screen.dart';
import 'appearance_screen.dart';
import 'backup_restore_screen.dart';
import 'help_screen.dart';
import 'settings_theme_styles.dart';
import 'wake_word_settings_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    context.watch<ThemeProvider>();

    return ThemeWrapper(
      child: Scaffold(
        backgroundColor: (context.isGlassTheme || context.isWarmNightTheme || context.isGirlishTheme)
            ? Colors.transparent
            : context.backgroundColor,
        appBar: AppBar(
          title: Text('设置', style: context.titleStyle),
          backgroundColor: (context.isGlassTheme || context.isWarmNightTheme || context.isGirlishTheme)
              ? Colors.transparent
              : context.backgroundColor,
          elevation: 0,
          leading: IconButton(
            icon: Icon(
              Icons.arrow_back_ios_rounded,
              color: context.primaryTextColor,
            ),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _buildSettingCard(
                context,
                icon: Icons.mic,
                iconColor: Colors.blue,
                title: '随时唤醒语音助手',
                subtitle: '管理唤醒开关与唤醒词',
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const WakeWordSettingsScreen(),
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),
              _buildSettingCard(
                context,
                icon: Icons.category_outlined,
                iconColor: context.primaryColor,
                title: '子类型管理',
                subtitle: '管理笔记和账单的类型分类',
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const TypeManagementScreen(),
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),
              _buildSettingCard(
                context,
                icon: Icons.palette_outlined,
                iconColor: context.secondaryColor,
                title: '主题与字体',
                subtitle: '主题：${context.themeType.displayName}',
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const AppearanceScreen(),
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),
              _buildSettingCard(
                context,
                icon: Icons.backup_outlined,
                iconColor: context.accentColor,
                title: '数据备份与恢复',
                subtitle: '备份或恢复你的数据',
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const BackupRestoreScreen(),
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),
              _buildSettingCard(
                context,
                icon: Icons.help_outline_rounded,
                iconColor: const Color(0xFF6C63FF),
                title: '使用说明',
                subtitle: '悬浮窗状态、语音指令与子类型介绍',
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const HelpScreen(),
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),
              _buildSettingCard(
                context,
                icon: Icons.info_outline_rounded,
                iconColor: Colors.orange,
                title: '关于我们',
                subtitle: '版本信息与应用介绍',
                onTap: () => _showAboutDialog(context),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSettingCard(
    BuildContext context, {
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    final style = SettingsThemeStyles.cardStyle(
      context.themeType,
      accentColor: iconColor,
    );

    return Container(
      decoration: context.getCardDecoration(customColor: iconColor),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(context.radiusMedium),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(context.radiusMedium),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration:
                      context.getIconContainerDecoration(color: iconColor),
                  child: Icon(icon, color: iconColor, size: 28),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: style.titleColor,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        style: TextStyle(
                          color: style.subtitleColor,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  width: 36,
                  height: 36,
                  decoration:
                      context.getIconContainerDecoration(color: iconColor),
                  child: Icon(
                    Icons.arrow_forward_ios_rounded,
                    color: iconColor,
                    size: 18,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showAboutDialog(BuildContext context) {
    final dialogStyle = SettingsThemeStyles.dialogStyle(context.themeType);
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: dialogStyle.backgroundColor,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(context.radiusLarge),
            side: BorderSide(color: dialogStyle.borderColor),
          ),
          title: Text('关于我们', style: TextStyle(color: dialogStyle.titleColor)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '生活小助手',
                  style: TextStyle(
                    color: dialogStyle.titleColor,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text('版本 1.0.0', style: TextStyle(color: dialogStyle.bodyColor, fontSize: 13)),
                const SizedBox(height: 16),
                Text(
                  '一款语音驱动的离线生活助手，帮你快速记录账单、待办、笔记，支持语音唤醒与自然语言交互。',
                  style: TextStyle(color: dialogStyle.bodyColor, height: 1.6, fontSize: 13),
                ),
                const SizedBox(height: 16),
                Text(
                  '🔒  隐私安全承诺',
                  style: TextStyle(
                    color: dialogStyle.titleColor,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '• 完全离线运行，不联网、不上传任何数据\n'
                  '• 所有语音识别与 AI 推理均在本机完成\n'
                  '• 账单、笔记、待办等数据仅存储在本地数据库\n'
                  '• 不收集任何个人信息，不申请非必要权限\n'
                  '• 麦克风仅在你主动唤醒或录音时使用',
                  style: TextStyle(color: dialogStyle.bodyColor, height: 1.7, fontSize: 13),
                ),
                const SizedBox(height: 16),
                Text(
                  '🛠  技术栈',
                  style: TextStyle(
                    color: dialogStyle.titleColor,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '• Flutter（跨平台 UI）\n'
                  '• llama.cpp（本地大语言模型推理）\n'
                  '• SenseVoice（语音识别）\n'
                  '• Kokoro TTS（语音合成）\n'
                  '• sherpa-onnx（唤醒词检测）',
                  style: TextStyle(color: dialogStyle.bodyColor, height: 1.7, fontSize: 13),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(
                '关闭',
                style: TextStyle(color: dialogStyle.actionColor),
              ),
            ),
          ],
        );
      },
    );
  }
}
