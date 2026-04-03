import 'package:flutter_test/flutter_test.dart';
import 'package:voice_assistant/providers/app_provider.dart';

void main() {
  group('AppProvider 子类型分组基本测试', () {
    late AppProvider appProvider;

    setUp(() {
      appProvider = AppProvider();
    });

    test('初始状态应该是正确的', () {
      expect(appProvider.showSubType, false);
      expect(appProvider.subTypeGroupedData, isEmpty);
    });

    test('toggleShowSubType 应该正确切换状态', () {
      // 初始状态
      expect(appProvider.showSubType, false);
      
      // 切换到开启状态
      appProvider.toggleShowSubType();
      expect(appProvider.showSubType, true);
      
      // 切换到关闭状态
      appProvider.toggleShowSubType();
      expect(appProvider.showSubType, false);
    });

    test('subTypeGroupedData getter 应该返回正确的数据', () {
      // 初始状态应该为空
      expect(appProvider.subTypeGroupedData, isA<Map<String, dynamic>>());
      expect(appProvider.subTypeGroupedData, isEmpty);
      
      // 即使没有数据库，getter也应该正常工作
      expect(() => appProvider.subTypeGroupedData, returnsNormally);
    });

    test('多次切换开关应该正常工作', () {
      // 多次切换
      for (int i = 0; i < 5; i++) {
        appProvider.toggleShowSubType();
        // 等待异步操作完成
        expect(() => appProvider.showSubType, returnsNormally);
      }
    });

    test('状态管理应该是独立的', () {
      // 创建多个实例
      final appProvider2 = AppProvider();
      
      // 初始状态应该相同
      expect(appProvider.showSubType, appProvider2.showSubType);
      expect(appProvider.subTypeGroupedData, appProvider2.subTypeGroupedData);
      
      // 切换其中一个不应该影响另一个
      appProvider.toggleShowSubType();
      expect(appProvider.showSubType, isNot(equals(appProvider2.showSubType)));
    });
  });
}
