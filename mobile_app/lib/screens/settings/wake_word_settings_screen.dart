import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/app_provider.dart';
import '../../services/sensevoice_service.dart';
import '../../services/wake_word_service.dart';
import '../../theme/theme_extension.dart';
import '../../widgets/theme_wrapper.dart';

class WakeWordSettingsScreen extends StatefulWidget {
  const WakeWordSettingsScreen({super.key});

  @override
  State<WakeWordSettingsScreen> createState() => _WakeWordSettingsScreenState();
}

class _WakeWordSettingsScreenState extends State<WakeWordSettingsScreen>
    with WidgetsBindingObserver {
  final TextEditingController _keywordController = TextEditingController();
  final WakeWordService _wakeWordService = WakeWordService();
  final SenseVoiceService _senseVoiceService = SenseVoiceService();

  List<String> _keywords = <String>[];
  bool _isLoading = true;
  bool _isSavingKeywords = false;
  bool _isKeywordsExpanded = false;
  bool _isVoiceInputting = false;
  bool _isAdjustingThreshold = false;
  double? _draftThreshold;
  String _statusMessage = '\u8bf7\u8bf4\u51fa\u4f60\u60f3\u6dfb\u52a0\u7684\u5524\u9192\u8bcd...';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadData();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _keywordController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshPermissionsAndStats();
    }
  }

  Future<void> _loadData() async {
    final appProvider = context.read<AppProvider>();
    await appProvider.refreshWakeWordSettings(syncRuntime: true);
    await _wakeWordService.initialize();
    final keywords = await _wakeWordService.getSavedKeywords();

    if (!mounted) return;
    setState(() {
      _keywords = keywords;
      _isLoading = false;
    });
  }

  Future<void> _refreshPermissionsAndStats() async {
    await context.read<AppProvider>().refreshWakeWordSettings(syncRuntime: true);
    if (!mounted) return;
    setState(() {});
  }

  Future<void> _toggleWakeWord(bool enabled) async {
    final appProvider = context.read<AppProvider>();

    if (enabled) {
      final success = await appProvider.enableWakeWordFeature();
      if (!mounted) return;
      _showMessage(
        success
            ? '\u5df2\u5f00\u542f\u968f\u65f6\u5524\u9192\u8bed\u97f3\u52a9\u624b'
            : (appProvider.voicePreparationErrorMessage ??
                '\u5f00\u542f\u5931\u8d25\uff0c\u8bf7\u68c0\u67e5\u6743\u9650'),
      );
      setState(() {});
      return;
    }

    await appProvider.disableWakeWordFeature();
    if (!mounted) return;
    _showMessage('\u5df2\u5173\u95ed\u968f\u65f6\u5524\u9192\u8bed\u97f3\u52a9\u624b');
    setState(() {});
  }

  Future<void> _handleThresholdChanged(double value) async {
    setState(() {
      _draftThreshold = value;
      _isAdjustingThreshold = true;
    });
  }

  Future<void> _handleThresholdChangeEnd(double value) async {
    await context.read<AppProvider>().updateWakeWordThreshold(value);
    if (!mounted) return;
    setState(() {
      _draftThreshold = null;
      _isAdjustingThreshold = false;
    });
  }

  Future<void> _addKeyword() async {
    final keyword = _keywordController.text.trim();
    await _addKeywordValue(keyword);
  }

  Future<void> _addKeywordValue(String keyword) async {
    if (keyword.isEmpty) {
      _showMessage('\u8bf7\u8f93\u5165\u5524\u9192\u8bcd');
      return;
    }
    if (_keywords.contains(keyword)) {
      _showMessage('\u8be5\u5524\u9192\u8bcd\u5df2\u5b58\u5728');
      return;
    }
    if (!isSupportedCustomWakeWord(keyword)) {
      _showMessage('\u4ec5\u652f\u6301 2-8 \u4e2a\u4e2d\u6587\u5b57\u7b26');
      return;
    }

    final updatedKeywords = <String>[..._keywords, keyword];
    await _saveKeywords(updatedKeywords);
    if (!mounted) return;

    setState(() {
      _keywords = updatedKeywords;
      _keywordController.clear();
      _isKeywordsExpanded = true;
    });
  }

  Future<void> _removeKeyword(String keyword) async {
    final updatedKeywords = _keywords.where((item) => item != keyword).toList();
    await _saveKeywords(updatedKeywords);
    if (!mounted) return;

    setState(() {
      _keywords = updatedKeywords;
    });
  }

  Future<void> _saveKeywords(List<String> keywords) async {
    setState(() {
      _isSavingKeywords = true;
      _statusMessage = '\u6b63\u5728\u66f4\u65b0\u5524\u9192\u8bcd...';
    });

    try {
      await _wakeWordService.updateKeywords(keywords);
      if (!mounted) return;
      setState(() {
        _statusMessage = '\u5524\u9192\u8bcd\u5df2\u66f4\u65b0';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _statusMessage = '\u66f4\u65b0\u5931\u8d25\uff1a$e';
      });
    } finally {
      if (!mounted) return;
      setState(() {
        _isSavingKeywords = false;
      });
    }
  }

  Future<void> _captureKeywordByVoice() async {
    if (_isVoiceInputting || _isSavingKeywords) {
      return;
    }

    setState(() {
      _isVoiceInputting = true;
      _statusMessage = '\u8bf7\u8bf4\u51fa\u4f60\u60f3\u6dfb\u52a0\u7684\u5524\u9192\u8bcd...';
    });

    try {
      if (!_senseVoiceService.isInitialized) {
        await _senseVoiceService.initialize();
      }

      var granted = await _senseVoiceService.checkPermission();
      if (!granted) {
        granted = await _senseVoiceService.requestPermission();
        await _refreshPermissionsAndStats();
      }

      if (!granted) {
        if (!mounted) return;
        _showMessage('\u8bf7\u5148\u6388\u4e88\u9ea6\u514b\u98ce\u6743\u9650');
        return;
      }

      final stoppedFuture = _senseVoiceService.stoppedStream.first;
      await _senseVoiceService.startListening();
      final recognizedText = (await stoppedFuture).trim();
      final keyword = _normalizeVoiceKeyword(recognizedText);

      if (!mounted) return;

      if (keyword.isEmpty) {
        _showMessage(
          '\u6ca1\u6709\u8bc6\u522b\u5230\u6709\u6548\u5524\u9192\u8bcd\uff0c\u8bf7\u518d\u8bd5\u4e00\u6b21',
        );
        return;
      }

      _keywordController.text = keyword;
      _keywordController.selection = TextSelection.fromPosition(
        TextPosition(offset: _keywordController.text.length),
      );
      await _addKeywordValue(keyword);
    } catch (e) {
      if (!mounted) return;
      _showMessage('\u8bed\u97f3\u8f93\u5165\u5931\u8d25\uff1a$e');
    } finally {
      if (!mounted) return;
      setState(() {
        _isVoiceInputting = false;
        if (_statusMessage == '\u8bf7\u8bf4\u51fa\u4f60\u60f3\u6dfb\u52a0\u7684\u5524\u9192\u8bcd...') {
          _statusMessage = '';
        }
      });
    }
  }

  String _normalizeVoiceKeyword(String text) {
    final chineseOnly = RegExp(r'[\u4e00-\u9fff]+')
        .allMatches(text)
        .map((match) => match.group(0) ?? '')
        .join();
    return chineseOnly.trim();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AppProvider>(
      builder: (context, appProvider, child) {
        final wakeWordEnabled = appProvider.wakeWordEnabled;
        final visualOpacity = wakeWordEnabled ? 1.0 : 0.72;
        if (!_isAdjustingThreshold) {
          _draftThreshold = null;
        }

        return ThemeWrapper(
          child: Scaffold(
            backgroundColor: (context.isGlassTheme || context.isWarmNightTheme || context.isGirlishTheme)
                ? Colors.transparent
                : context.backgroundColor,
            appBar: AppBar(
              title: Text(
                '\u968f\u65f6\u5524\u9192\u8bed\u97f3\u52a9\u624b',
                style: context.titleStyle,
              ),
              backgroundColor: (context.isGlassTheme || context.isWarmNightTheme || context.isGirlishTheme)
                  ? Colors.transparent
                  : context.backgroundColor,
              elevation: 0,
              leading: IconButton(
                icon: Icon(
                  Icons.arrow_back_ios_new_rounded,
                  color: context.primaryTextColor,
                ),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
            body: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      _buildThemedCard(
                        child: _buildWakeControlCard(appProvider),
                      ),
                      const SizedBox(height: 16),
                      _buildThemedCard(
                        child: _buildKeywordsCard(),
                      ),
                      if (_statusMessage.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Text(
                          _statusMessage,
                          style: TextStyle(
                            color: _statusMessage.startsWith(
                              '\u66f4\u65b0\u5931\u8d25',
                            )
                                ? context.expenseColor
                                : context.primaryColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                      if (appProvider.voicePreparationErrorMessage != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          appProvider.voicePreparationErrorMessage!,
                          style: TextStyle(
                            color: context.expenseColor,
                            fontWeight: FontWeight.w600,
                            height: 1.5,
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      Opacity(
                        opacity: visualOpacity,
                        child: _buildThemedCard(
                          child: _buildThresholdAndStatsCard(appProvider),
                        ),
                      ),
                    ],
                  ),
          ),
        );
      },
    );
  }

  Widget _buildThemedCard({required Widget child}) {
    return Container(
      decoration: context.getCardDecoration(),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: child,
      ),
    );
  }

  Widget _buildSwitchCard(AppProvider appProvider) {
    final statusText = appProvider.wakeWordEnabled
        ? (appProvider.isVoiceFeaturesPreparing
            ? '\u8bed\u97f3\u6a21\u578b\u51c6\u5907\u4e2d...'
            : (appProvider.isVoiceFeaturesReady
                ? '\u8bed\u97f3\u6a21\u578b\u5df2\u5c31\u7eea'
                : '\u8bed\u97f3\u6a21\u578b\u672a\u5c31\u7eea'))
        : '\u5f53\u524d\u5904\u4e8e\u5173\u95ed\u72b6\u6001';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '\u5f00\u542f\u968f\u65f6\u5524\u9192',
                    style: TextStyle(
                      color: context.primaryTextColor,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '\u5f00\u542f\u540e\u53ef\u5728\u540e\u53f0\u6301\u7eed\u7b49\u5f85\u5524\u9192\u8bcd',
                    style: TextStyle(
                      color: context.secondaryTextColor,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Switch(
              value: appProvider.wakeWordEnabled,
              onChanged: appProvider.isWakeWordToggling
                  ? null
                  : (value) => _toggleWakeWord(value),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          statusText,
          style: TextStyle(
            color: appProvider.isVoiceFeaturesReady
                ? context.incomeColor
                : context.secondaryTextColor,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildWakeControlCard(AppProvider appProvider) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSwitchCard(appProvider),
        const SizedBox(height: 18),
        Divider(color: context.borderColor, height: 1),
        const SizedBox(height: 18),
        _buildPermissionCard(appProvider),
      ],
    );
  }

  Widget _buildPermissionCard(AppProvider appProvider) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '\u6743\u9650\u72b6\u6001',
          style: TextStyle(
            color: context.primaryTextColor,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 14),
        _buildPermissionRow(
          title: '\u9ea6\u514b\u98ce\u6743\u9650',
          granted: appProvider.hasWakeWordMicrophonePermission,
          onTap: () async {
            final granted = await context
                .read<AppProvider>()
                .requestWakeWordMicrophonePermission();
            if (!mounted) return;
            _showMessage(
              granted
                  ? '\u9ea6\u514b\u98ce\u6743\u9650\u5df2\u5f00\u542f'
                  : '\u9ea6\u514b\u98ce\u6743\u9650\u672a\u6388\u4e88',
            );
          },
        ),
        const SizedBox(height: 14),
        _buildPermissionRow(
          title: '\u60ac\u6d6e\u7a97\u6743\u9650',
          granted: appProvider.hasWakeWordOverlayPermission,
          onTap: () async {
            await context.read<AppProvider>().openWakeWordOverlaySettings();
            if (!mounted) return;
            _showMessage(
              '\u8bf7\u5728\u7cfb\u7edf\u8bbe\u7f6e\u4e2d\u5f00\u542f\u60ac\u6d6e\u7a97\u6743\u9650\u540e\u8fd4\u56de',
            );
          },
        ),
      ],
    );
  }

  Widget _buildPermissionRow({
    required String title,
    required bool granted,
    required VoidCallback onTap,
  }) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  color: context.primaryTextColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                granted
                    ? '\u5df2\u5f00\u542f'
                    : '\u672a\u5f00\u542f',
                style: TextStyle(
                  color: granted
                      ? context.incomeColor
                      : context.secondaryTextColor,
                ),
              ),
            ],
          ),
        ),
        if (granted)
          Icon(Icons.check_circle_rounded, color: context.incomeColor)
        else
          TextButton(
            onPressed: onTap,
            child: const Text('\u53bb\u5f00\u542f'),
          ),
      ],
    );
  }

  Widget _buildThresholdAndStatsCard(AppProvider appProvider) {
    final threshold = _draftThreshold ?? appProvider.wakeWordThreshold;
    final stats = appProvider.wakeWordUsageStats;
    final wakeWordEnabled = appProvider.wakeWordEnabled;
    final accentColor = context.isMinimalTheme
        ? context.primaryTextColor
        : context.primaryColor;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '\u5524\u9192\u9608\u503c',
                    style: TextStyle(
                      color: context.primaryTextColor,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  RichText(
                    text: TextSpan(
                      style: TextStyle(color: context.secondaryTextColor),
                      children: [
                        const TextSpan(text: '\u5f53\u524d\u9608\u503c\uff1a'),
                        TextSpan(
                          text: threshold.toStringAsFixed(2),
                          style: TextStyle(
                            color: accentColor,
                            fontWeight: FontWeight.w700,
                            fontSize: 18,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '\u5f53\u524d\u6863\u4f4d\uff1a${appProvider.wakeWordSensitivityLabel}',
                    style: TextStyle(
                      color: context.primaryTextColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: context.getSelectedDecoration(
                customColor: accentColor,
              ),
              child: Text(
                appProvider.wakeWordSensitivityLabel,
                style: TextStyle(
                  color: accentColor,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            activeTrackColor: accentColor,
            inactiveTrackColor: context.borderColor,
            thumbColor: accentColor,
            overlayColor: accentColor.withOpacity(0.14),
          ),
          child: Slider(
            value: threshold.clamp(0.10, 0.80),
            min: 0.10,
            max: 0.80,
            divisions: 70,
            label: threshold.toStringAsFixed(2),
            onChanged: wakeWordEnabled ? _handleThresholdChanged : null,
            onChangeEnd: wakeWordEnabled ? _handleThresholdChangeEnd : null,
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '\u7075\u654f',
              style: TextStyle(color: context.secondaryTextColor),
            ),
            Text(
              '\u5747\u8861',
              style: TextStyle(color: context.secondaryTextColor),
            ),
            Text(
              '\u4e25\u683c',
              style: TextStyle(color: context.secondaryTextColor),
            ),
          ],
        ),
        const SizedBox(height: 18),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.25,
          children: [
            _buildStatTile(
              '\u4eca\u65e5\u5524\u9192',
              stats.todayWakeCount.toString(),
            ),
            _buildStatTile(
              '\u7d2f\u8ba1\u5524\u9192',
              stats.totalWakeCount.toString(),
            ),
            _buildStatTile(
              '\u4eca\u65e5\u7591\u4f3c\u8bef\u5524\u9192',
              stats.todaySuspectedFalseWakeCount.toString(),
            ),
            _buildStatTile(
              '\u7d2f\u8ba1\u7591\u4f3c\u8bef\u5524\u9192',
              stats.totalSuspectedFalseWakeCount.toString(),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _buildInnerPanel(
          child: Text(
            '\u5982\u679c\u8bef\u5524\u9192\u8f83\u591a\uff0c\u5efa\u8bae\u9002\u5f53\u8c03\u9ad8\u9608\u503c',
            style: TextStyle(
              color: context.secondaryTextColor,
              height: 1.5,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStatTile(String title, String value) {
    return _buildInnerPanel(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: context.secondaryTextColor,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              color: context.primaryTextColor,
              fontSize: 22,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildKeywordsCard() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '\u81ea\u5b9a\u4e49\u5524\u9192\u8bcd',
          style: TextStyle(
            color: context.primaryTextColor,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          '\u5524\u9192\u4e0d\u7a33\u5b9a\u65f6\uff0c\u5efa\u8bae\u5c1d\u8bd5\u8bed\u97f3\u91cd\u65b0\u6dfb\u52a0',
          style: TextStyle(
            color: context.secondaryTextColor,
            fontSize: 13,
            height: 1.45,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _keywordController,
                maxLength: 8,
                style: TextStyle(color: context.primaryTextColor),
                decoration: InputDecoration(
                  hintText:
                      '\u8f93\u5165 2-8 \u4e2a\u4e2d\u6587\u5b57\u7b26\u4f5c\u4e3a\u5524\u9192\u8bcd',
                  hintStyle: TextStyle(color: context.secondaryTextColor),
                  filled: true,
                  fillColor: context.isGlassTheme
                      ? context.surfaceColor
                      : context.cardColor,
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(context.radiusMedium),
                    borderSide: BorderSide(color: context.borderColor),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(context.radiusMedium),
                    borderSide:
                        BorderSide(color: context.primaryColor, width: 1.5),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  counterText: '',
                ),
              ),
            ),
            const SizedBox(width: 10),
            IconButton(
              tooltip: '\u8bed\u97f3\u8f93\u5165\u5524\u9192\u8bcd',
              onPressed: _isVoiceInputting || _isSavingKeywords
                  ? null
                  : _captureKeywordByVoice,
              style: IconButton.styleFrom(
                backgroundColor: context.isGlassTheme
                    ? context.surfaceColor
                    : context.cardColor,
                side: BorderSide(color: context.borderColor),
                minimumSize: const Size(48, 48),
              ),
              icon: _isVoiceInputting
                  ? SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: context.primaryColor,
                      ),
                    )
                  : Icon(
                      Icons.mic_rounded,
                      color: context.primaryColor,
                    ),
            ),
            const SizedBox(width: 12),
            ElevatedButton(
              onPressed: _isSavingKeywords ? null : _addKeyword,
              child: const Text('\u6dfb\u52a0'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Divider(color: context.borderColor, height: 1),
        const SizedBox(height: 12),
        InkWell(
          borderRadius: BorderRadius.circular(context.radiusMedium),
          onTap: () {
            setState(() {
              _isKeywordsExpanded = !_isKeywordsExpanded;
            });
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '\u5df2\u6dfb\u52a0\u5524\u9192\u8bcd (${_keywords.length})',
                    style: TextStyle(
                      color: context.primaryTextColor,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Icon(
                  _isKeywordsExpanded
                      ? Icons.keyboard_arrow_up_rounded
                      : Icons.keyboard_arrow_down_rounded,
                  color: context.secondaryTextColor,
                ),
              ],
            ),
          ),
        ),
        if (_isKeywordsExpanded) ...[
          const SizedBox(height: 10),
          if (_keywords.isEmpty)
            Text(
              '\u6682\u65e0\u81ea\u5b9a\u4e49\u5524\u9192\u8bcd',
              style: TextStyle(color: context.secondaryTextColor),
            )
          else
            ..._keywords.map(
              (keyword) => Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: context.cardColor.withOpacity(
                    context.isGlassTheme ? 0.72 : 1.0,
                  ),
                  borderRadius: BorderRadius.circular(
                    context.radiusMedium,
                  ),
                  border: Border.all(color: context.borderColor),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.mic_rounded,
                      color: context.primaryColor,
                      size: 18,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        keyword,
                        style: TextStyle(color: context.primaryTextColor),
                      ),
                    ),
                    IconButton(
                      icon: Icon(
                        Icons.delete_outline_rounded,
                        color: context.expenseColor,
                      ),
                      onPressed: _isSavingKeywords
                          ? null
                          : () => _removeKeyword(keyword),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ],
    );
  }

  Widget _buildInnerPanel({
    required Widget child,
    EdgeInsetsGeometry padding = const EdgeInsets.all(14),
  }) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: context.surfaceColor.withOpacity(
          context.isGlassTheme ? 0.72 : 1.0,
        ),
        borderRadius: BorderRadius.circular(context.radiusMedium),
        border: Border.all(color: context.borderColor),
      ),
      child: child,
    );
  }
}

