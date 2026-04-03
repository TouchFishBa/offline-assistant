import 'package:flutter/material.dart';

import '../../theme/theme_extension.dart';
import '../../widgets/theme_wrapper.dart';
import '../notes/type_management_screen.dart';

// ── 悬浮窗状态数据 ─────────────────────────────────────────────────────────────

class _StateItem {
  const _StateItem({
    required this.gradient,
    required this.icon,
    required this.label,
    required this.description,
  });

  final List<Color> gradient;
  final IconData icon;
  final String label;
  final String description;
}

// ── 语音指令数据 ───────────────────────────────────────────────────────────────

class _CommandItem {
  const _CommandItem({
    required this.icon,
    required this.type,
    required this.examples,
    required this.hint,
  });

  final IconData icon;
  final String type;
  final List<String> examples;
  final String hint;
}

class _CommandGroup {
  const _CommandGroup({
    required this.title,
    required this.color,
    required this.items,
  });

  final String title;
  final Color color;
  final List<_CommandItem> items;
}

// ── 静态数据 ────────────────────────────────────────────────────────────────────

const _kStates = <_StateItem>[
  _StateItem(
    gradient: [Color(0xFF757575), Color(0xFF424242)],
    icon: Icons.mic_none,
    label: '空闲',
    description: '等待唤醒词。说出唤醒词（默认"小记"）即可呼出',
  ),
  _StateItem(
    gradient: [Color(0xFF66BB6A), Color(0xFF388E3C)],
    icon: Icons.auto_awesome,
    label: '唤醒中',
    description: '识别到唤醒词，正在做录音准备（约 0.5 秒）',
  ),
  _StateItem(
    gradient: [Color(0xFF42A5F5), Color(0xFF1565C0)],
    icon: Icons.mic,
    label: '正在听',
    description: '麦克风已开启，正在录制你说的话，说完后3秒自动停止',
  ),
  _StateItem(
    gradient: [Color(0xFFFFA726), Color(0xFFE65100)],
    icon: Icons.psychology,
    label: '处理中',
    description: 'AI 正在理解你的语音内容，识别操作意图',
  ),
  _StateItem(
    gradient: [Color(0xFFAB47BC), Color(0xFF6A1B9A)],
    icon: Icons.record_voice_over,
    label: '回复中',
    description: '操作已执行，正在播报结果（账单 / 查询类指令）',
  ),
  _StateItem(
    gradient: [Color(0xFFEF5350), Color(0xFFC62828)],
    icon: Icons.error_outline,
    label: '出错',
    description: '识别或执行时遇到问题，可点击 ✕ 关闭后重试',
  ),
];

const _kCommandGroups = <_CommandGroup>[
  _CommandGroup(
    title: '记录类',
    color: Color(0xFF4CAF50),
    items: [
      _CommandItem(
        icon: Icons.account_balance_wallet_outlined,
        type: '记账',
        examples: [
          '买了一杯咖啡三十块',
          '今天打车花了25元',
          '昨天吃饭消费一百二元',
          '早上咖啡二十，中午外卖三十五块',
          '打车18块，买水果三十块，超市消费九十七块',
        ],
        hint: '说出金额和用途，AI 自动识别支出分类和时间；支持一句话记录多笔交易，每笔账目独立保存',
      ),
      _CommandItem(
        icon: Icons.checklist_rounded,
        type: '待办',
        examples: [
          '提醒我明天下午三点开会',
          '记一个待办：周五交报告',
        ],
        hint: '包含时间或"提醒"关键词触发待办，分类由 AI 判断',
      ),
      _CommandItem(
        icon: Icons.sticky_note_2_outlined,
        type: '笔记',
        examples: [
          '记一下：客户王总联系方式 138xxxxxxxx',
          '想法：可以给 App 加一个统计图表',
        ],
        hint: '不含金额和时间的语音默认记为笔记',
      ),
    ],
  ),
  _CommandGroup(
    title: '查询类',
    color: Color(0xFF2196F3),
    items: [
      _CommandItem(
        icon: Icons.bar_chart_rounded,
        type: '账单统计',
        examples: [
          '这个月花了多少钱',
          '上周餐饮支出是多少',
        ],
        hint: '聚合统计，返回金额合计与各分类占比',
      ),
      _CommandItem(
        icon: Icons.search_rounded,
        type: '内容追溯',
        examples: [
          '我之前记过一个联系方式',
          '找一下上次买车票的那条记录',
        ],
        hint: '语义搜索历史记录，按相关度返回最匹配结果',
      ),
    ],
  ),
  _CommandGroup(
    title: '修改类',
    color: Color(0xFFFF9800),
    items: [
      _CommandItem(
        icon: Icons.edit_note_rounded,
        type: '修改最近记录',
        examples: [
          '刚才那条改成五十块',
          '把刚记的那个待办删掉',
        ],
        hint: '默认操作最近一条记录，说清楚改什么即可',
      ),
    ],
  ),
];

// ── 主屏幕 ──────────────────────────────────────────────────────────────────────

class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ThemeWrapper(
      child: Scaffold(
        backgroundColor: (context.isGlassTheme || context.isWarmNightTheme || context.isGirlishTheme)
            ? Colors.transparent
            : context.backgroundColor,
        appBar: AppBar(
          title: Text('使用说明', style: context.titleStyle),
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
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            children: [
              _buildSection1FloatingStates(context),
              const SizedBox(height: 20),
              _buildSection2VoiceCommands(context),
              const SizedBox(height: 20),
              _buildSection3Subtypes(context),
              const SizedBox(height: 20),
              _buildSection4Tips(context),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  // ── Section 1：悬浮窗状态 ──────────────────────────────────────────────────

  Widget _buildSection1FloatingStates(BuildContext context) {
    return _buildSectionCard(
      context: context,
      icon: Icons.widgets_outlined,
      iconColor: const Color(0xFF6C63FF),
      title: '悬浮窗状态说明',
      subtitle: '小记图标在不同阶段显示不同颜色',
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ..._kStates.map((s) => _buildStateRow(context, s)),
          const SizedBox(height: 12),
          Divider(color: context.primaryTextColor.withOpacity(0.12), height: 1),
          const SizedBox(height: 12),
          Text(
            '手势操作',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: context.secondaryTextColor,
              letterSpacing: 0.4,
            ),
          ),
          const SizedBox(height: 8),
          _buildTipRow(context, Icons.touch_app_outlined, '单击', '展开或收起今日内容卡片'),
          _buildTipRow(context, Icons.pan_tool_outlined, '长按', '关闭悬浮窗，回到纯后台唤醒状态'),
          _buildTipRow(context, Icons.open_with_outlined, '拖拽', '移动悬浮窗到屏幕任意位置'),
          const SizedBox(height: 12),
          Divider(color: context.primaryTextColor.withOpacity(0.12), height: 1),
          const SizedBox(height: 12),
          Text(
            '唤醒方式',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: context.secondaryTextColor,
              letterSpacing: 0.4,
            ),
          ),
          const SizedBox(height: 8),
          _buildTipRow(context, Icons.smartphone_outlined, '应用内', '在设置中开启语音助手后，呼叫唤醒词悬浮窗自动显示在APP屏幕上'),
          _buildTipRow(context, Icons.layers_outlined, '后台唤醒', '在设置中开启语音助手后，退出 App 说唤醒词同样可唤出悬浮窗'),
        ],
      ),
    );
  }

  Widget _buildStateRow(BuildContext context, _StateItem item) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 渐变圆形图标
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: item.gradient,
              ),
              boxShadow: [
                BoxShadow(
                  color: item.gradient.first.withOpacity(0.35),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Icon(item.icon, color: Colors.white, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.label,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: context.primaryTextColor,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  item.description,
                  style: TextStyle(
                    fontSize: 13,
                    color: context.secondaryTextColor,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTipRow(
    BuildContext context,
    IconData icon,
    String gesture,
    String desc,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(icon, size: 16, color: context.secondaryTextColor),
          const SizedBox(width: 8),
          Text(
            gesture,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: context.primaryTextColor,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            '·',
            style: TextStyle(
              fontSize: 13,
              color: context.secondaryTextColor,
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              desc,
              style: TextStyle(
                fontSize: 13,
                color: context.secondaryTextColor,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Section 2：语音指令 ───────────────────────────────────────────────────

  Widget _buildSection2VoiceCommands(BuildContext context) {
    return _buildSectionCard(
      context: context,
      icon: Icons.record_voice_over_outlined,
      iconColor: const Color(0xFF26A69A),
      title: '语音指令参考',
      subtitle: '说自然语言即可 — 不需要背特定格式',
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: _kCommandGroups.map((g) {
          final isLast = g == _kCommandGroups.last;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildCommandGroup(context, g),
              if (!isLast) ...[
                const SizedBox(height: 4),
                Divider(
                  color: context.primaryTextColor.withOpacity(0.1),
                  height: 1,
                ),
                const SizedBox(height: 12),
              ],
            ],
          );
        }).toList(),
      ),
    );
  }

  Widget _buildCommandGroup(BuildContext context, _CommandGroup group) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 分组标题
        Row(
          children: [
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: group.color,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              group.title,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: group.color,
                letterSpacing: 0.6,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        ...group.items.map((item) => _buildCommandItem(context, item, group.color)),
      ],
    );
  }

  Widget _buildCommandItem(
    BuildContext context,
    _CommandItem item,
    Color groupColor,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 类型图标
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: groupColor.withOpacity(0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(item.icon, color: groupColor, size: 16),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.type,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: context.primaryTextColor,
                  ),
                ),
                const SizedBox(height: 5),
                // 示例句子
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: item.examples
                      .map((e) => _buildExampleChip(context, e, groupColor))
                      .toList(),
                ),
                const SizedBox(height: 5),
                // 提示
                Text(
                  item.hint,
                  style: TextStyle(
                    fontSize: 12,
                    color: context.secondaryTextColor,
                    height: 1.4,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExampleChip(BuildContext context, String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.25), width: 1),
      ),
      child: Text(
        '"$text"',
        style: TextStyle(
          fontSize: 12,
          color: context.primaryTextColor.withOpacity(0.85),
          height: 1.3,
        ),
      ),
    );
  }

  // ── Section 3：子类型说明 ─────────────────────────────────────────────────

  Widget _buildSection3Subtypes(BuildContext context) {
    return _buildSectionCard(
      context: context,
      icon: Icons.category_outlined,
      iconColor: const Color(0xFFFF7043),
      title: '子类型是什么',
      subtitle: '让 AI 自动给记录贴标签、归类',
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSubtypeBlock(
            context,
            icon: Icons.account_balance_wallet_outlined,
            color: const Color(0xFF4CAF50),
            title: '支出分类',
            body: '配置好分类关键词后，AI 会根据你说的内容自动匹配。比如"咖啡、奶茶"→ 餐饮，"打车、高铁"→ 交通。分类越细，统计越准。',
          ),
          const SizedBox(height: 12),
          _buildSubtypeBlock(
            context,
            icon: Icons.sticky_note_2_outlined,
            color: const Color(0xFF42A5F5),
            title: '笔记 & 待办分类',
            body: 'AI 根据内容语义自动判断。比如"开会相关"归到工作，"买东西"归到生活。你可以自由添加或修改分类名称。',
          ),
          const SizedBox(height: 12),
          _buildSubtypeBlock(
            context,
            icon: Icons.toggle_on_outlined,
            color: const Color(0xFF7C4DFF),
            title: '笔记页面子类型开关',
            body: '笔记页面右上角有「子类型」开关，开启后笔记将按子类型分组显示，方便分类浏览；关闭则按时间顺序展示所有笔记。',
          ),
          const SizedBox(height: 14),
          // 开关效果对比预览
          _HelpSubtypeSwitchPreview(),
          const SizedBox(height: 16),
          // 导航按钮
          Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const TypeManagementScreen(),
                  ),
                );
              },
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  border: Border.all(
                    color: const Color(0xFFFF7043).withOpacity(0.5),
                    width: 1.5,
                  ),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.tune_rounded,
                      size: 16,
                      color: Color(0xFFFF7043),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '去管理子类型',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFFFF7043),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSubtypeBlock(
    BuildContext context, {
    required IconData icon,
    required Color color,
    required String title,
    required String body,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: color.withOpacity(0.15),
            borderRadius: BorderRadius.circular(7),
          ),
          child: Icon(icon, color: color, size: 15),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: context.primaryTextColor,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                body,
                style: TextStyle(
                  fontSize: 13,
                  color: context.secondaryTextColor,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ── Section 4：温馨提示 ──────────────────────────────────────────────────

  Widget _buildSection4Tips(BuildContext context) {
    return _buildSectionCard(
      context: context,
      icon: Icons.tips_and_updates_outlined,
      iconColor: Colors.amber.shade700,
      title: '温馨提示',
      subtitle: '保护好你的数据',
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildTipRow(context, Icons.system_update_outlined, '应用更新',
              '更新前可先在「设置 → 数据备份与恢复」中备份数据，防止数据丢失'),
          _buildTipRow(context, Icons.backup_outlined, '定期备份',
              '重要数据建议定期手动备份，备份文件保存在本地'),
          _buildTipRow(context, Icons.offline_bolt_outlined, '离线使用',
              '所有功能均可在无网络环境下正常使用'),
        ],
      ),
    );
  }

  // ── 通用 Section 卡片容器 ─────────────────────────────────────────────────

  Widget _buildSectionCard({
    required BuildContext context,
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required Widget content,
  }) {
    return Container(
      decoration: context.getCardDecoration(customColor: iconColor),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 卡片标题行
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration:
                      context.getIconContainerDecoration(color: iconColor),
                  child: Icon(icon, color: iconColor, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: context.primaryTextColor,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontSize: 12,
                          color: context.secondaryTextColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Divider(color: iconColor.withOpacity(0.2), height: 1),
            const SizedBox(height: 14),
            // 内容区
            content,
          ],
        ),
      ),
    );
  }
}
// ── 笔记子类型开关效果预览 ──────────────────────────────────────────────────

class _HelpSubtypeSwitchPreview extends StatelessWidget {
  const _HelpSubtypeSwitchPreview();

  @override
  Widget build(BuildContext context) {
    const accentOff = Color(0xFF7C4DFF);
    const accentOn = Color(0xFF4CAF50);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 分割线 + 标题
        Row(
          children: [
            Expanded(child: Divider(color: accentOff.withOpacity(0.25))),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Text(
                '开关效果对比',
                style: TextStyle(
                  fontSize: 11,
                  color: accentOff.withOpacity(0.8),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            Expanded(child: Divider(color: accentOff.withOpacity(0.25))),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 关闭状态
            Expanded(
              child: _HelpPreviewPanel(
                switchOn: false,
                accentColor: accentOff,
                rows: const [
                  _HelpFakeRow(text: '记录出差注意事项', date: '3/20', color: accentOff),
                  _HelpFakeRow(text: '和客户聊了预算', date: '3/18', color: accentOff),
                  _HelpFakeRow(text: '提醒自己交电费', date: '3/15', color: accentOff),
                ],
                label: '时间顺序展示',
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 20),
              child: Icon(Icons.arrow_forward_ios_rounded, size: 13, color: accentOff.withOpacity(0.5)),
            ),
            // 开启状态
            Expanded(
              child: _HelpPreviewPanel(
                switchOn: true,
                accentColor: accentOn,
                rows: const [
                  _HelpFakeGroupLabel(label: '工作', color: Color(0xFF7C4DFF)),
                  _HelpFakeRow(text: '出差注意事项', date: '3/20', color: Color(0xFF7C4DFF)),
                  _HelpFakeRow(text: '和客户聊预算', date: '3/18', color: Color(0xFF7C4DFF)),
                  _HelpFakeGroupLabel(label: '生活', color: accentOn),
                  _HelpFakeRow(text: '提醒交电费', date: '3/15', color: accentOn),
                ],
                label: '按子类型分组',
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _HelpPreviewPanel extends StatelessWidget {
  const _HelpPreviewPanel({
    required this.switchOn,
    required this.accentColor,
    required this.rows,
    required this.label,
  });

  final bool switchOn;
  final Color accentColor;
  final List<Widget> rows;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 模拟 AppBar
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
          decoration: BoxDecoration(
            color: accentColor.withOpacity(0.12),
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(8),
              topRight: Radius.circular(8),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('笔记', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: context.primaryTextColor)),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('子类型', style: TextStyle(fontSize: 8, color: context.secondaryTextColor)),
                  const SizedBox(width: 2),
                  _HelpMiniSwitch(value: switchOn, activeColor: accentColor),
                ],
              ),
            ],
          ),
        ),
        // 内容区
        Container(
          padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(
            color: accentColor.withOpacity(0.06),
            borderRadius: const BorderRadius.only(
              bottomLeft: Radius.circular(8),
              bottomRight: Radius.circular(8),
            ),
            border: Border.all(color: accentColor.withOpacity(0.2)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: rows,
          ),
        ),
        const SizedBox(height: 4),
        Text(label, textAlign: TextAlign.center, style: TextStyle(fontSize: 9, color: context.secondaryTextColor)),
      ],
    );
  }
}

class _HelpMiniSwitch extends StatelessWidget {
  const _HelpMiniSwitch({required this.value, required this.activeColor});

  final bool value;
  final Color activeColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 20,
      height: 11,
      decoration: BoxDecoration(
        color: value ? activeColor : Colors.grey.withAlpha(100),
        borderRadius: BorderRadius.circular(6),
      ),
      alignment: value ? Alignment.centerRight : Alignment.centerLeft,
      padding: const EdgeInsets.all(1.5),
      child: Container(
        width: 8, height: 8,
        decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
      ),
    );
  }
}

class _HelpFakeGroupLabel extends StatelessWidget {
  const _HelpFakeGroupLabel({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
        decoration: BoxDecoration(
          color: color.withOpacity(0.15),
          borderRadius: BorderRadius.circular(3),
          border: Border.all(color: color.withOpacity(0.4), width: 0.5),
        ),
        child: Text(label, style: TextStyle(fontSize: 8, fontWeight: FontWeight.bold, color: color)),
      ),
    );
  }
}

class _HelpFakeRow extends StatelessWidget {
  const _HelpFakeRow({required this.text, required this.date, required this.color});

  final String text;
  final String date;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 3),
      child: Row(
        children: [
          Container(
            width: 3, height: 3,
            margin: const EdgeInsets.only(right: 3, top: 1),
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          Expanded(
            child: Text(text, style: TextStyle(fontSize: 8, color: context.primaryTextColor), overflow: TextOverflow.ellipsis),
          ),
          Text(date, style: TextStyle(fontSize: 7, color: context.secondaryTextColor)),
        ],
      ),
    );
  }
}