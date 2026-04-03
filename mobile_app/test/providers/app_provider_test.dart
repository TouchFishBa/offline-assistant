import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:mockito/annotations.dart';
import 'package:voice_assistant/providers/app_provider.dart';
import 'package:voice_assistant/services/database_service.dart';

import 'app_provider_test.mocks.dart';

@GenerateMocks([DatabaseService])
void main() {
  group('AppProvider 子类型分组测试', () {
    late AppProvider appProvider;
    late MockDatabaseService mockDatabaseService;

    setUp(() {
      mockDatabaseService = MockDatabaseService();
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

    group('子类型分组数据加载测试', () {
      setUp(() {
        // 模拟数据库返回的数据
        when(mockDatabaseService.getAllRecords()).thenAnswer((_) async => [
          {
            'id': '1',
            'type_id': '0',
            'root_type_id': '0',
            'content': '测试媒体记录',
            'created_at': DateTime.now().millisecondsSinceEpoch,
          },
          {
            'id': '2',
            'type_id': '1',
            'root_type_id': '1',
            'content': '测试待办事项',
            'created_at': DateTime.now().millisecondsSinceEpoch,
          },
        ]);

        when(mockDatabaseService.getAllTypes()).thenAnswer((_) async => [
          {'id': '0', 'name': '媒体记录', 'parent_id': null},
          {'id': '1', 'name': '待办事项', 'parent_id': null},
          {'id': '2', 'name': '笔记备忘', 'parent_id': null},
          {'id': '3', 'name': '图片', 'parent_id': '0'},
          {'id': '4', 'name': '视频', 'parent_id': '0'},
        ]);

        when(mockDatabaseService.getAllKeywords()).thenAnswer((_) async => []);
      });

      test('加载子类型分组数据应该成功', () async {
        // 由于 _loadSubTypeGroupedData 是私有方法，
        // 我们通过 toggleShowSubType 来间接测试它
        appProvider.toggleShowSubType();
        
        // 等待异步操作完成
        await Future.delayed(const Duration(milliseconds: 100));
        
        // 验证数据已加载
        expect(appProvider.subTypeGroupedData, isNotEmpty);
        expect(appProvider.showSubType, true);
      });

      test('子类型分组数据结构应该正确', () async {
        appProvider.toggleShowSubType();
        
        // 等待异步操作完成
        await Future.delayed(const Duration(milliseconds: 100));
        
        final groupedData = appProvider.subTypeGroupedData;
        
        // 验证基本结构
        expect(groupedData, isA<Map<String, dynamic>>());
        
        // 验证每个根类型的结构
        for (final rootTypeId in ['0', '1', '2']) {
          if (groupedData.containsKey(rootTypeId)) {
            final rootGroup = groupedData[rootTypeId] as Map<String, dynamic>;
            expect(rootGroup['rootTypeId'], equals(rootTypeId));
            expect(rootGroup['sections'], isA<List>());
            
            final sections = rootGroup['sections'] as List;
            for (final section in sections) {
              expect(section, isA<Map<String, dynamic>>());
              expect(section.containsKey('typeId'), isTrue);
              expect(section.containsKey('typeName'), isTrue);
              expect(section.containsKey('isParent'), isTrue);
              expect(section.containsKey('records'), isTrue);
            }
          }
        }
      });
    });

    group('错误处理测试', () {
      test('数据库错误应该被正确处理', () async {
        // 模拟数据库错误
        when(mockDatabaseService.getAllRecords()).thenThrow(Exception('数据库连接失败'));
        
        // 切换子类型开关
        appProvider.toggleShowSubType();
        
        // 等待异步操作完成
        await Future.delayed(const Duration(milliseconds: 100));
        
        // 验证错误被正确处理，应用仍然可用
        expect(appProvider.showSubType, true);
        expect(appProvider.subTypeGroupedData, isEmpty);
      });
    });
  });
}
