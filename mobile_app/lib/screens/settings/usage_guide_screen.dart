import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/theme_provider.dart';
import '../../theme/theme_extension.dart';
import '../../widgets/theme_wrapper.dart';

class UsageGuideScreen extends StatelessWidget {
  const UsageGuideScreen({super.key});

  static const String _titleUsageGuide =
      '\u4f7f\u7528\u8bf4\u660e';
  static const String _titleQuickStart =
      '\u5feb\u901f\u5f00\u59cb';
  static const String _titleCommandExamples =
      '\u6307\u4ee4\u793a\u4f8b';
  static const String _titleWakeWord =
      '\u968f\u65f6\u5524\u9192\u8bed\u97f3\u52a9\u624b';
  static const String _titleOverlayGuide =
      '\u60ac\u6d6e\u7a97\u8bf4\u660e';
  static const String _titleSubTypeGuide =
      '\u5b50\u7c7b\u578b\u7ba1\u7406';
  static const String _titleDialogTips =
      '\u5f39\u7a97\u4e0e\u64cd\u4f5c\u63d0\u793a';
  static const String _titleSuggestions =
      '\u5e38\u89c1\u5efa\u8bae';

  @override
  Widget build(BuildContext context) {
    context.watch<ThemeProvider>();

    return ThemeWrapper(
      child: Scaffold(
        backgroundColor: (context.isGlassTheme || context.isWarmNightTheme || context.isGirlishTheme)
            ? Colors.transparent
            : context.backgroundColor,
        appBar: AppBar(
          title: Text(_titleUsageGuide, style: context.titleStyle),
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
            children: const [
              _GuideIntroCard(),
              SizedBox(height: 16),
              _GuideSectionCard(
                icon: Icons.flash_on_rounded,
                title: _titleQuickStart,
                items: [
                  '\u9996\u9875\u8f93\u5165\u6846\u9002\u5408\u76f4\u63a5\u8f93\u5165\u6587\u5b57\u6307\u4ee4\uff0c\u53d1\u9001\u540e\u4f1a\u81ea\u52a8\u6392\u961f\u5904\u7406\u3002',
                  '\u9996\u9875\u8bed\u97f3\u8f93\u5165\u9700\u8981\u624b\u52a8\u70b9\u51fb\u201c\u505c\u6b62\u5f55\u97f3\u201d\uff0c\u8bc6\u522b\u5b8c\u6210\u540e\u518d\u70b9\u201c\u5b8c\u6210\u201d\u56de\u586b\u6587\u672c\u3002',
                  '\u5f00\u542f\u201c\u968f\u65f6\u5524\u9192\u8bed\u97f3\u52a9\u624b\u201d\u540e\uff0c\u53ef\u4ee5\u5728\u540e\u53f0\u901a\u8fc7\u5524\u9192\u8bcd\u62c9\u8d77\u60ac\u6d6e\u7a97\u5e76\u7ee7\u7eed\u8bf4\u6307\u4ee4\u3002',
                  '\u5982\u679c\u6a21\u578b\u6b63\u5728\u51c6\u5907\u4e2d\uff0c\u8bf7\u7a0d\u7b49\u7247\u523b\uff0c\u51c6\u5907\u5b8c\u6210\u540e\u518d\u4f7f\u7528\u8bed\u97f3\u80fd\u529b\u4f1a\u66f4\u7a33\u5b9a\u3002',
                ],
              ),
              SizedBox(height: 16),
              _GuideSectionCard(
                icon: Icons.record_voice_over_rounded,
                title: _titleCommandExamples,
                groups: [
                  _GuideGroup(
                    title: '\u8bb0\u8d26',
                    examples: [
                      '\u65e9\u9910 22 \u5143',
                      '\u5348\u996d 35',
                      '\u5de5\u8d44 5000',
                      '\u4eca\u5929\u6253\u8f66 18',
                    ],
                  ),
                  _GuideGroup(
                    title: '\u67e5\u8be2',
                    examples: [
                      '\u4eca\u5929\u82b1\u4e86\u591a\u5c11',
                      '\u8fd9\u4e2a\u6708\u9910\u996e\u82b1\u4e86\u591a\u5c11',
                      '\u6700\u8fd1\u8bb0\u4e86\u4ec0\u4e48',
                      '\u4eca\u5e74\u6536\u5165\u591a\u5c11',
                    ],
                  ),
                  _GuideGroup(
                    title: '\u5f85\u529e',
                    examples: [
                      '\u660e\u5929\u4e0a\u5348\u5341\u70b9\u5f00\u4f1a',
                      '\u63d0\u9192\u6211\u665a\u4e0a\u4ea4\u7535\u8d39',
                      '\u5468\u4e94\u4e0b\u5348\u4e09\u70b9\u53bb\u4f53\u68c0',
                    ],
                  ),
                  _GuideGroup(
                    title: '\u7b14\u8bb0',
                    examples: [
                      '\u8bb0\u4e00\u4e0b\u4eca\u5929\u548c\u5ba2\u6237\u804a\u4e86\u9884\u7b97',
                      '\u8bb0\u5f55\u4e00\u4e0b\u51fa\u5dee\u6ce8\u610f\u4e8b\u9879',
                    ],
                  ),
                  _GuideGroup(
                    title: '\u4fee\u6539',
                    examples: [
                      '\u628a\u521a\u624d\u90a3\u7b14\u65e9\u9910\u6539\u6210 25 \u5143',
                      '\u628a\u6700\u540e\u4e00\u6761\u5f85\u529e\u6539\u6210\u660e\u5929\u4e0a\u5348',
                    ],
                  ),
                ],
              ),
              SizedBox(height: 16),
              _GuideSectionCard(
                icon: Icons.mic_rounded,
                title: _titleWakeWord,
                items: [
                  '\u5f00\u542f\u524d\u9700\u8981\u9ea6\u514b\u98ce\u6743\u9650\u548c\u60ac\u6d6e\u7a97\u6743\u9650\uff0c\u4e24\u9879\u90fd\u5f00\u542f\u540e\u624d\u80fd\u5728\u540e\u53f0\u7b49\u5f85\u5524\u9192\u8bcd\u3002',
                  '\u5524\u9192\u6210\u529f\u540e\u4f1a\u5148\u663e\u793a\u60ac\u6d6e\u7a97\uff0c\u518d\u8fdb\u5165\u8046\u542c\u3001\u5904\u7406\u3001\u56de\u590d\u8fd9\u51e0\u4e2a\u9636\u6bb5\u3002',
                  '\u5982\u679c\u4e0d\u60f3\u6bcf\u6b21\u90fd\u91cd\u65b0\u52a0\u8f7d\u8bed\u97f3\u6a21\u578b\uff0c\u5e73\u65f6\u5c3d\u91cf\u628a App \u6302\u5728\u540e\u53f0\uff0c\u4e0d\u8981\u6740\u8fdb\u7a0b\u3002',
                  '\u5982\u679c\u624b\u52a8\u6dfb\u52a0\u7684\u5524\u9192\u8bcd\u4e0d\u592a\u7075\u654f\uff0c\u53ef\u4ee5\u5c1d\u8bd5\u7528\u8bed\u97f3\u91cd\u65b0\u6dfb\u52a0\u4e00\u6b21\u3002',
                ],
              ),
              SizedBox(height: 16),
              _GuideSectionCard(
                icon: Icons.bubble_chart_rounded,
                title: _titleOverlayGuide,
                items: [
                  '\u60ac\u6d6e\u7a97\u989c\u8272\u548c\u72b6\u6001\u4f1a\u968f\u6d41\u7a0b\u53d8\u5316\uff0c\u5e38\u89c1\u72b6\u6001\u5305\u62ec\u8046\u542c\u4e2d\u3001\u5904\u7406\u4e2d\u3001\u56de\u590d\u4e2d\u548c\u5f85\u547d\u3002',
                  '\u60ac\u6d6e\u7a97\u652f\u6301\u624b\u52a8\u62d6\u52a8\uff0c\u7cfb\u7edf\u4f1a\u8bb0\u4f4f\u4f60\u62d6\u52a8\u540e\u7684\u505c\u9760\u4f4d\u7f6e\uff0c\u4e0b\u6b21\u4f1a\u5c3d\u91cf\u6062\u590d\u5230\u4e4b\u524d\u7684\u4f4d\u7f6e\u3002',
                  'App \u5185\u60ac\u6d6e\u7a97\u548c\u540e\u53f0\u539f\u751f\u60ac\u6d6e\u7a97\u90fd\u4f1a\u5728\u5f53\u524d\u6d41\u7a0b\u7ed3\u675f\u540e\u81ea\u52a8\u5173\u95ed\u3002',
                  '\u6b63\u5e38\u60c5\u51b5\u4e0b\uff0c\u60ac\u6d6e\u7a97\u4f1a\u7b49\u6700\u540e\u4e00\u6bb5\u56de\u590d\u97f3\u9891\u64ad\u653e\u5b8c\u6bd5\u540e\u518d\u5173\u95ed\u3002',
                ],
              ),
              SizedBox(height: 16),
              _GuideSectionCard(
                icon: Icons.category_rounded,
                title: _titleSubTypeGuide,
                items: [
                  '\u5b50\u7c7b\u578b\u662f\u5bf9\u5a92\u4f53\u3001\u5f85\u529e\u3001\u7b14\u8bb0\u3001\u8d26\u672c\u7684\u8fdb\u4e00\u6b65\u7ec6\u5206\uff0c\u65b9\u4fbf\u7cfb\u7edf\u66f4\u51c6\u786e\u5730\u7406\u89e3\u548c\u5f52\u7c7b\u3002',
                  '\u6dfb\u52a0\u5b50\u7c7b\u578b\u540e\uff0c\u4f60\u53ef\u4ee5\u6309\u81ea\u5df1\u7684\u4e60\u60ef\u5efa\u7acb\u66f4\u7ec6\u7684\u5206\u7c7b\uff0c\u6bd4\u5982\u8d26\u672c\u91cc\u7684\u5de5\u8d44\u3001\u9910\u996e\u3001\u4ea4\u901a\u7b49\u3002',
                  '\u5173\u952e\u8bcd\u4f1a\u5e2e\u52a9\u7cfb\u7edf\u628a\u76f8\u4f3c\u5185\u5bb9\u81ea\u52a8\u5339\u914d\u5230\u66f4\u5408\u9002\u7684\u5b50\u7c7b\u578b\uff0c\u63d0\u9ad8\u8bed\u97f3\u548c\u6587\u5b57\u8bb0\u5f55\u7684\u51c6\u786e\u7387\u3002',
                  '\u5b50\u7c7b\u578b\u4e0d\u4ec5\u5f71\u54cd\u5206\u7c7b\u5c55\u793a\uff0c\u4e5f\u4f1a\u5f71\u54cd\u540e\u7eed\u67e5\u8be2\u3001\u7edf\u8ba1\u548c\u81ea\u52a8\u5f52\u7c7b\u6548\u679c\u3002',
                ],
              ),
              SizedBox(height: 16),
              _GuideSectionCard(
                icon: Icons.tips_and_updates_rounded,
                title: _titleDialogTips,
                items: [
                  'TODO \u7c7b\u578b\u5728\u65b0\u5efa\u6216\u7f16\u8f91\u65f6\u53ef\u4ee5\u586b\u5199\u8ba1\u5212\u65f6\u95f4\uff0c\u4fdd\u5b58\u524d\u4f1a\u7ecf\u8fc7\u65f6\u95f4\u89e3\u6790\u540e\u518d\u5165\u5e93\u3002',
                  '\u6dfb\u52a0\u5b50\u7c7b\u578b\u5f39\u7a97\u7528\u4e8e\u521b\u5efa\u65b0\u7684\u7ec6\u5206\u7c7b\u548c\u5173\u952e\u8bcd\uff0c\u65b9\u4fbf\u540e\u7eed\u81ea\u52a8\u547d\u4e2d\u3002',
                  '\u5524\u9192\u8bcd\u6dfb\u52a0\u652f\u6301\u624b\u52a8\u8f93\u5165\u548c\u8bed\u97f3\u5f55\u5165\uff0c\u4e24\u79cd\u65b9\u5f0f\u90fd\u53ef\u4ee5\u5220\u9664\u548c\u91cd\u65b0\u8c03\u6574\u3002',
                  '\u8bed\u97f3\u8f93\u5165\u5f39\u7a97\u91cc\uff0c\u201c\u505c\u6b62\u5f55\u97f3\u201d\u7528\u4e8e\u7ed3\u675f\u5f53\u524d\u5f55\u97f3\uff0c\u201c\u5b8c\u6210\u201d\u7528\u4e8e\u786e\u8ba4\u8bc6\u522b\u7ed3\u679c\u5e76\u5173\u95ed\u5f39\u7a97\u3002',
                ],
              ),
              SizedBox(height: 16),
              _GuideSectionCard(
                icon: Icons.lightbulb_outline_rounded,
                title: _titleSuggestions,
                items: [
                  '\u5524\u9192\u8bcd\u5c3d\u91cf\u9009\u62e9\u53d1\u97f3\u6e05\u6670\u3001\u957f\u5ea6\u9002\u4e2d\u7684\u8bcd\uff0c\u6210\u529f\u7387\u4f1a\u66f4\u9ad8\u3002',
                  '\u5982\u679c\u8bef\u5524\u9192\u8f83\u591a\uff0c\u53ef\u4ee5\u5230\u5524\u9192\u8bbe\u7f6e\u91cc\u9002\u5f53\u8c03\u9ad8\u9608\u503c\u3002',
                  '\u5982\u679c\u540e\u53f0\u4f7f\u7528\u4e0d\u7a33\u5b9a\uff0c\u4f18\u5148\u68c0\u67e5\u6743\u9650\u548c\u7cfb\u7edf\u540e\u53f0\u9650\u5236\u662f\u5426\u653e\u5f00\u3002',
                  '\u5b50\u7c7b\u578b\u548c\u5173\u952e\u8bcd\u5efa\u8bae\u6309\u81ea\u5df1\u7684\u771f\u5b9e\u4f7f\u7528\u4e60\u60ef\u6765\u5efa\uff0c\u8d8a\u8d34\u8fd1\u65e5\u5e38\u8868\u8fbe\u8d8a\u597d\u7528\u3002',
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GuideIntroCard extends StatelessWidget {
  const _GuideIntroCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: context.getCardDecoration(customColor: context.primaryColor),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: context.getIconContainerDecoration(
                color: context.primaryColor,
                isCircle: true,
              ),
              child: Icon(
                Icons.menu_book_rounded,
                color: context.primaryColor,
                size: 26,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '\u5feb\u901f\u4e86\u89e3\u8fd9\u4e2a\u52a9\u624b\u600e\u4e48\u7528',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: context.primaryTextColor,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '\u8fd9\u91cc\u6574\u7406\u4e86\u5e38\u7528\u6307\u4ee4\u3001\u968f\u65f6\u5524\u9192\u3001\u60ac\u6d6e\u7a97\u72b6\u6001\u3001\u5b50\u7c7b\u578b\u7ba1\u7406\u548c\u5e38\u89c1\u64cd\u4f5c\u8bf4\u660e\u3002\u7b2c\u4e00\u6b21\u4f7f\u7528\u65f6\u5148\u770b\u4e00\u904d\uff0c\u540e\u9762\u4f1a\u987a\u624b\u5f88\u591a\u3002',
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.6,
                      color: context.secondaryTextColor,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GuideSectionCard extends StatelessWidget {
  const _GuideSectionCard({
    required this.icon,
    required this.title,
    this.items = const [],
    this.groups = const [],
  });

  final IconData icon;
  final String title;
  final List<String> items;
  final List<_GuideGroup> groups;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: context.getCardDecoration(customColor: context.primaryColor),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: context.getIconContainerDecoration(
                    color: context.primaryColor,
                  ),
                  child: Icon(icon, color: context.primaryColor, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: context.primaryTextColor,
                    ),
                  ),
                ),
              ],
            ),
            if (items.isNotEmpty) ...[
              const SizedBox(height: 14),
              ...items.map(
                (item) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 7),
                        child: Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: context.primaryColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          item,
                          style: TextStyle(
                            fontSize: 14,
                            height: 1.6,
                            color: context.secondaryTextColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            if (groups.isNotEmpty) ...[
              const SizedBox(height: 14),
              ...groups.map(
                (group) => Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Container(
                    decoration: context.getInputDecoration(),
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          group.title,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: context.primaryTextColor,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: group.examples
                              .map(
                                (example) => Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
                                  decoration: context.getIconContainerDecoration(
                                    color: context.primaryColor,
                                  ),
                                  child: Text(
                                    example,
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: context.primaryTextColor,
                                    ),
                                  ),
                                ),
                              )
                              .toList(),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _GuideGroup {
  const _GuideGroup({required this.title, required this.examples});

  final String title;
  final List<String> examples;
}

