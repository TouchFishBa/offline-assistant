import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:uuid/uuid.dart';
import 'package:flutter/foundation.dart';
import '../utils/time_processor.dart';
import '../utils/todo_time_parser.dart';

@visibleForTesting
int? resolveTodoLookupDisplayTimestamp(Map<String, dynamic> record) {
  final scheduledTime = record['scheduled_time'] as int?;
  if (scheduledTime != null) {
    return scheduledTime;
  }
  return record['created_at'] as int?;
}

class DatabaseService {
  static final DatabaseService _instance = DatabaseService._internal();
  static const Object _noUpdate = Object();
  factory DatabaseService() => _instance;
  DatabaseService._internal();

  final _uuid = const Uuid();
  Database? _database;

  Future<Database> get database async {
    _database ??= await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final path = join(await getDatabasesPath(), 'voice_assistant.db');
    return await openDatabase(
      path,
      version: 2,
      onCreate: (db, version) async {
        await _createTables(db);
        await _insertDefaultData(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute('DROP TABLE IF EXISTS finance');
          await db.execute('DROP TABLE IF EXISTS todos');
          await db.execute('DROP TABLE IF EXISTS notes');
          await db.execute('DROP TABLE IF EXISTS records');
          await _createTables(db);
          await _insertDefaultData(db);
        }
      },
    );
  }

  Future<void> _createTables(Database db) async {
    await db.execute('CREATE TABLE transactions (id TEXT PRIMARY KEY, amount REAL NOT NULL, category_id TEXT NOT NULL, note TEXT, created_at INTEGER NOT NULL)');
    await db.execute('CREATE INDEX idx_transactions_date ON transactions(created_at)');
    await db.execute('CREATE INDEX idx_transactions_category ON transactions(category_id)');
    await db.execute('CREATE TABLE categories (id TEXT PRIMARY KEY, name TEXT NOT NULL, type INTEGER NOT NULL, icon TEXT, color TEXT)');
    await db.execute('CREATE INDEX idx_categories_type ON categories(type)');
    await db.execute('CREATE TABLE types (id TEXT PRIMARY KEY, name TEXT NOT NULL, parent_id TEXT, created_at INTEGER NOT NULL)');
    await db.execute('CREATE INDEX idx_types_parent ON types(parent_id)');
    await db.execute('CREATE TABLE keywords (id TEXT PRIMARY KEY, type_id TEXT NOT NULL, keyword TEXT NOT NULL UNIQUE, created_at INTEGER NOT NULL, FOREIGN KEY (type_id) REFERENCES types(id) ON DELETE CASCADE)');
    await db.execute('CREATE TABLE records (id TEXT PRIMARY KEY, type_id TEXT NOT NULL, root_type_id TEXT NOT NULL, content TEXT NOT NULL, scheduled_time INTEGER, created_at INTEGER NOT NULL, FOREIGN KEY (type_id) REFERENCES types(id))');
  }

  Future<void> _insertDefaultData(Database db) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await db.insert('types', {'id': '0', 'name': 'MEDIA', 'parent_id': null, 'created_at': now});
    await db.insert('types', {'id': '1', 'name': 'TODO', 'parent_id': null, 'created_at': now});
    await db.insert('types', {'id': '2', 'name': 'NOTE', 'parent_id': null, 'created_at': now});
    await db.insert('types', {'id': '3', 'name': 'ACCOUNT', 'parent_id': null, 'created_at': now});
    await db.insert('categories', {'id': 'cat_1', 'name': '餐饮', 'type': 0, 'icon': 'restaurant', 'color': '#FF6B6B'});
    await db.insert('categories', {'id': 'cat_2', 'name': '交通', 'type': 0, 'icon': 'directions_car', 'color': '#4ECDC4'});
    await db.insert('categories', {'id': 'cat_3', 'name': '工资', 'type': 1, 'icon': 'work', 'color': '#00B894'});
  }

  // --- Transactions ---
  Future<String> addTransaction({required double amount, required String categoryId, String? note, int? createdAt}) async {
    final id = _uuid.v4();
    await (await database).insert('transactions', {'id': id, 'amount': amount, 'category_id': categoryId, 'note': note ?? '', 'created_at': createdAt ?? DateTime.now().millisecondsSinceEpoch});
    return id;
  }
  Future<List<Map<String, dynamic>>> queryTransactions({String? categoryId, int? year, int? month, int limit = 50}) async {
    final db = await database;
    List<String> conditions = [];
    List<dynamic> args = [];
    if (categoryId != null) { conditions.add('category_id = ?'); args.add(categoryId); }
    if (year != null && month != null) {
      conditions.add('created_at >= ? AND created_at < ?');
      args.add(DateTime(year, month, 1).millisecondsSinceEpoch);
      args.add(DateTime(year, month + 1, 1).millisecondsSinceEpoch);
    }
    return await db.query('transactions', where: conditions.isNotEmpty ? conditions.join(' AND ') : null, whereArgs: args.isNotEmpty ? args : null, orderBy: 'created_at DESC', limit: limit);
  }
  Future<int> updateTransaction({required String id, required double amount, required String categoryId, String? note}) => (database).then((db) => db.update('transactions', {'amount': amount, 'category_id': categoryId, 'note': note ?? ''}, where: 'id = ?', whereArgs: [id]));
  Future<int> deleteTransaction(String id) => (database).then((db) => db.delete('transactions', where: 'id = ?', whereArgs: [id]));
  Future<Map<String, dynamic>?> getLastTransaction() async => (await (await database).query('transactions', orderBy: 'created_at DESC', limit: 1)).firstOrNull;
  Future<Map<String, dynamic>?> findLastTransactionByKeyword(String keyword) async => (await (await database).query('transactions', where: 'note LIKE ?', whereArgs: ['%$keyword%'], orderBy: 'created_at DESC', limit: 1)).firstOrNull;
  Future<Map<String, dynamic>?> getTransactionById(String id) async => (await (await database).query('transactions', where: 'id = ?', whereArgs: [id], limit: 1)).firstOrNull;

  // --- Records ---
  Future<String> addRecord({
    required String typeId,
    required String rootTypeId,
    required String content,
    int? scheduledTime,
  }) async {
    final id = _uuid.v4();
    await (await database).insert('records', {
      'id': id,
      'type_id': typeId,
      'root_type_id': rootTypeId,
      'content': content,
      'scheduled_time': scheduledTime,
      'created_at': DateTime.now().millisecondsSinceEpoch,
    });
    return id;
  }
  Future<List<Map<String, dynamic>>> queryRecords({String? rootTypeId, String? typeId, int limit = 50}) async => (await database).query('records', where: (typeId != null) ? 'type_id = ?' : ((rootTypeId != null) ? 'root_type_id = ?' : null), whereArgs: (typeId != null) ? [typeId] : ((rootTypeId != null) ? [rootTypeId] : null), orderBy: 'created_at DESC', limit: limit);
  Future<int> updateRecord({
    required String id,
    String? typeId,
    String? rootTypeId,
    String? content,
    Object? scheduledTime = _noUpdate,
  }) =>
      (database).then(
        (db) => db.update(
          'records',
          {
            ...typeId != null ? {'type_id': typeId} : {},
            ...rootTypeId != null ? {'root_type_id': rootTypeId} : {},
            ...content != null ? {'content': content} : {},
            if (scheduledTime != _noUpdate) 'scheduled_time': scheduledTime,
          },
          where: 'id = ?',
          whereArgs: [id],
        ),
      );
  Future<int> deleteRecord(String id) => (database).then((db) => db.delete('records', where: 'id = ?', whereArgs: [id]));
  Future<int> reassignRecordsToRootType(String typeId) async {
    final type = await getTypeById(typeId);
    if (type == null) return 0;
    final rootTypeId = type['parent_id'] as String?;
    if (rootTypeId == null) return 0;
    return await (await database).update('records', {'type_id': rootTypeId}, where: 'type_id = ?', whereArgs: [typeId]);
  }
  Future<List<Map<String, dynamic>>> findUncategorizedRecordsByKeyword(String keyword, String rootTypeId) async => (await database).query('records', where: 'root_type_id = ? AND type_id = ? AND content LIKE ?', whereArgs: [rootTypeId, rootTypeId, '%$keyword%'], orderBy: 'created_at DESC');
  Future<int> bulkUpdateRecordType(List<String> recordIds, String typeId) async {
    if (recordIds.isEmpty) return 0;
    final db = await database;
    final batch = db.batch();
    for (final id in recordIds) batch.update('records', {'type_id': typeId}, where: 'id = ?', whereArgs: [id]);
    await batch.commit();
    return recordIds.length;
  }
  Future<int> reassignRecordsByKeyword({
    required String keyword,
    required String targetTypeId,
    required String targetRootTypeId,
    String? sourceTypeId,
  }) async {
    final db = await database;
    final whereConditions = <String>['content LIKE ?'];
    final whereArgs = <dynamic>['%$keyword%'];
    if (sourceTypeId != null && sourceTypeId.isNotEmpty) {
      whereConditions.add('type_id = ?');
      whereArgs.add(sourceTypeId);
    }
    return await db.update(
      'records',
      {'type_id': targetTypeId, 'root_type_id': targetRootTypeId},
      where: whereConditions.join(' AND '),
      whereArgs: whereArgs,
    );
  }
  Future<int> countRecordsByKeyword({
    required String keyword,
    String? sourceTypeId,
  }) async {
    final db = await database;
    final whereConditions = <String>['content LIKE ?'];
    final whereArgs = <dynamic>['%$keyword%'];
    if (sourceTypeId != null && sourceTypeId.isNotEmpty) {
      whereConditions.add('type_id = ?');
      whereArgs.add(sourceTypeId);
    }
    final result = Sqflite.firstIntValue(
      await db.rawQuery(
        'SELECT COUNT(*) FROM records WHERE ${whereConditions.join(' AND ')}',
        whereArgs,
      ),
    );
    return result ?? 0;
  }
  Future<List<Map<String, dynamic>>> getAllRecords() async => (await database).query('records', orderBy: 'created_at DESC');

  // --- Types & Keywords ---
  Future<List<Map<String, dynamic>>> getAllTypes() => database.then((db) => db.query('types', orderBy: 'parent_id IS NULL DESC, name'));
  Future<Map<String, dynamic>?> getTypeById(String id) async => (await database).query('types', where: 'id = ?', whereArgs: [id], limit: 1).then((r) => r.isNotEmpty ? r.first : null);
  Future<int> updateType({required String id, required String name}) => (database).then((db) => db.update('types', {'name': name}, where: 'id = ?', whereArgs: [id]));
  Future<int> deleteType(String id) => (database).then((db) => db.delete('types', where: 'id = ?', whereArgs: [id]));
  Future<String> createType({required String name, required String parentId}) async {
    final id = _uuid.v4();
    await (await database).insert('types', {'id': id, 'name': name, 'parent_id': parentId, 'created_at': DateTime.now().millisecondsSinceEpoch});
    return id;
  }
  Future<List<Map<String, dynamic>>> getAllKeywords() => database.then((db) => db.query('keywords', orderBy: 'created_at DESC'));
  Future<void> addKeyword({required String typeId, required String keyword}) async => (await database).insert(
    'keywords',
    {'id': _uuid.v4(), 'type_id': typeId, 'keyword': keyword, 'created_at': DateTime.now().millisecondsSinceEpoch},
    conflictAlgorithm: ConflictAlgorithm.ignore,
  );
  Future<int> deleteKeyword(String id) => (database).then((db) => db.delete('keywords', where: 'id = ?', whereArgs: [id]));
  Future<int> deleteKeywordsByTypeId(String typeId) => (database).then((db) => db.delete('keywords', where: 'type_id = ?', whereArgs: [typeId]));
  Future<String?> findTypeByKeyword(String keyword) async => (await database).query('keywords', where: 'keyword = ?', whereArgs: [keyword], limit: 1).then((r) => r.isNotEmpty ? r.first['type_id'] as String : null);
  Future<String?> findCategoryByKeyword(String keyword) async {
    final db = await database;
    final result = await db.rawQuery(
      '''
      SELECT k.type_id
      FROM keywords k
      INNER JOIN categories c ON c.id = k.type_id
      WHERE k.keyword = ?
      LIMIT 1
      ''',
      [keyword],
    );
    if (result.isEmpty) return null;
    return result.first['type_id'] as String?;
  }

  // --- Categories ---
  Future<List<Map<String, dynamic>>> getAllCategories() => (database).then((db) => db.query('categories', orderBy: 'type, name'));
  Future<String?> findCategoryByName(String name) async => (await database).query('categories', where: 'name = ?', whereArgs: [name], limit: 1).then((r) => r.isNotEmpty ? r.first['id'] as String : null);
  Future<String> createCategory(String name, String type) async {
    final id = _uuid.v4();
    await (await database).insert('categories', {'id': id, 'name': name, 'type': type == 'income' ? 1 : 0, 'icon': null, 'color': null});
    return id;
  }
  Future<String> createCategoryWithId(String id, String name, String type) async {
    await (await database).insert('categories', {'id': id, 'name': name, 'type': type == 'income' ? 1 : 0, 'icon': null, 'color': null});
    return id;
  }
  Future<int> updateCategory({required String id, required String name}) => (database).then((db) => db.update('categories', {'name': name}, where: 'id = ?', whereArgs: [id]));
  Future<int> deleteCategory(String id) => (database).then((db) => db.delete('categories', where: 'id = ?', whereArgs: [id]));
  Future<void> handleOrphanedTransactions(String categoryId) async {
    final db = await database;
    var uncategorized = await db.query('categories', where: 'name = ?', whereArgs: ['未分类'], limit: 1);
    String uncategorizedId;
    if (uncategorized.isEmpty) {
      uncategorizedId = _uuid.v4();
      await db.insert('categories', {'id': uncategorizedId, 'name': '未分类', 'type': 0, 'icon': 'category', 'color': '#808080'});
    } else {
      uncategorizedId = uncategorized.first['id'] as String;
    }
    await db.update('transactions', {'category_id': uncategorizedId}, where: 'category_id = ?', whereArgs: [categoryId]);
  }
  Future<List<Map<String, dynamic>>> findUncategorizedTransactionsByKeyword(String keyword) async {
    final db = await database;
    var uncategorized = await db.query('categories', where: 'name = ?', whereArgs: ['未分类'], limit: 1);
    if (uncategorized.isEmpty) return [];
    final uncategorizedId = uncategorized.first['id'] as String;
    return await db.query('transactions', where: 'category_id = ? AND note LIKE ?', whereArgs: [uncategorizedId, '%$keyword%']);
  }
  Future<int> bulkUpdateTransactionCategory(List<String> transactionIds, String categoryId) async {
    if (transactionIds.isEmpty) return 0;
    final db = await database;
    final batch = db.batch();
    for (final id in transactionIds) batch.update('transactions', {'category_id': categoryId}, where: 'id = ?', whereArgs: [id]);
    await batch.commit();
    return transactionIds.length;
  }
  Future<int> reassignTransactionsByKeyword({
    required String keyword,
    required String targetCategoryId,
    String? sourceCategoryId,
  }) async {
    final db = await database;
    final whereConditions = <String>['note LIKE ?'];
    final whereArgs = <dynamic>['%$keyword%'];
    if (sourceCategoryId != null && sourceCategoryId.isNotEmpty) {
      whereConditions.add('category_id = ?');
      whereArgs.add(sourceCategoryId);
    }
    return await db.update(
      'transactions',
      {'category_id': targetCategoryId},
      where: whereConditions.join(' AND '),
      whereArgs: whereArgs,
    );
  }
  Future<int> countTransactionsByKeyword({
    required String keyword,
    String? sourceCategoryId,
  }) async {
    final db = await database;
    final whereConditions = <String>['note LIKE ?'];
    final whereArgs = <dynamic>['%$keyword%'];
    if (sourceCategoryId != null && sourceCategoryId.isNotEmpty) {
      whereConditions.add('category_id = ?');
      whereArgs.add(sourceCategoryId);
    }
    final result = Sqflite.firstIntValue(
      await db.rawQuery(
        'SELECT COUNT(*) FROM transactions WHERE ${whereConditions.join(' AND ')}',
        whereArgs,
      ),
    );
    return result ?? 0;
  }
  
  // --- Legacy Compatibility ---
  Future<String> query(Map<String, dynamic> cmd) async {
    try {
      final dimension = cmd['dimension'] as String?;
      final time = cmd['time'] as String?;
      final filter = cmd['filter'] as String?;
      
      debugPrint('[DatabaseService] query: dimension=$dimension, time=$time, filter=$filter');
      
      // 根据维度调用不同的查询方法
      switch (dimension) {
        case 'sum':
          return await _queryConsumptionStats(time, filter);
        case 'avg':
          return await _queryConsumptionAverage(time, filter);
        case 'compare':
          return await _queryConsumptionCompare(time, filter);
        default:
          return "不支持的查询维度";
      }
      
    } catch (e) {
      debugPrint('[DatabaseService] query error: $e');
      return "查询失败";
    }
  }
  
  /// 查询消费平均值
  Future<String> _queryConsumptionAverage(String? timeStr, String? filter) async {
    try {
      final db = await database;
      
      // 使用时间处理器解析时间范围
      final timeRange = TimeProcessor.processTime(timeStr);
      debugPrint('[DatabaseService] parsed time range: $timeRange');
      
      // 构建查询条件
      List<String> conditions = [];
      List<dynamic> args = [];
      
      if (timeRange != null) {
        conditions.add('created_at >= ? AND created_at < ?');
        args.add(timeRange['start']);
        args.add(timeRange['end']);
      }
      
      // 添加筛选条件（如果有）
      if (filter != null && filter.isNotEmpty && filter != '_') {
        conditions.add('note LIKE ?');
        args.add('%$filter%');
      }
      
      // 查询交易记录
      final transactions = await db.query(
        'transactions',
        where: conditions.isNotEmpty ? conditions.join(' AND ') : null,
        whereArgs: args.isNotEmpty ? args : null,
        orderBy: 'created_at DESC',
      );
      
      debugPrint('[DatabaseService] found ${transactions.length} transactions for avg');
      
      if (transactions.isEmpty) {
        return "没有找到相关消费记录";
      }
      
      // 计算平均金额
      double totalAmount = 0;
      int count = transactions.length;
      
      for (final transaction in transactions) {
        totalAmount += transaction['amount'] as double;
      }
      
      final avgAmount = totalAmount / count;
      
      // 格式化金额
      final avgStr = avgAmount.abs().toStringAsFixed(2);
      
      // 构建时间描述
      String timeDesc = "";
      if (timeStr != null && timeStr != '_' && timeStr.isNotEmpty) {
        timeDesc = "${_getTimeDescription(timeStr)}";
      }
      
      // 返回平均结果
      return "${timeDesc}平均消费${avgStr}元";
      
    } catch (e) {
      debugPrint('[DatabaseService] _queryConsumptionAverage error: $e');
      return "平均值查询失败";
    }
  }
  /// 查询消费对比
  Future<String> _queryConsumptionCompare(String? timeStr, String? filter) async {
    try {
      final db = await database;
      
      // 处理时间对比（例如："上个月,这个月"）
      if (timeStr == null || timeStr == '_' || !timeStr.contains(',')) {
        return "对比查询需要两个时间段，请用逗号分隔";
      }
      
      final timeParts = timeStr.split(',');
      if (timeParts.length != 2) {
        return "时间格式错误，请用逗号分隔两个时间段";
      }
      
      final time1 = timeParts[0].trim();
      final time2 = timeParts[1].trim();
      
      // 解析两个时间范围
      final range1 = TimeProcessor.processTime(time1);
      final range2 = TimeProcessor.processTime(time2);
      
      debugPrint('[DatabaseService] compare ranges: $range1 vs $range2');
      
      // 只根据时间段查询，不使用filter条件
      final transactions1 = await _queryTransactionsInRange(db, range1, [], []);
      final transactions2 = await _queryTransactionsInRange(db, range2, [], []);
      
      debugPrint('[DatabaseService] compare found ${transactions1.length} vs ${transactions2.length} transactions');
      
      // 计算两个时间段的统计数据
      final stats1 = _calculateTransactionStats(transactions1);
      final stats2 = _calculateTransactionStats(transactions2);
      
      // 获取时间描述
      final timeDesc1 = _getTimeDescription(time1);
      final timeDesc2 = _getTimeDescription(time2);
      
      String result = "$timeDesc1消费${stats1['count']}笔，共${stats1['amount']}元，";
      result += "$timeDesc2消费${stats2['count']}笔，共${stats2['amount']}元";
      
      // 添加对比分析
      final diffAmount = stats2['total'] - stats1['total'];
      final diffCount = stats2['count'] - stats1['count'];
      
      if (diffAmount > 0) {
        result += "，金额增加${diffAmount.abs().toStringAsFixed(2)}元";
      } else if (diffAmount < 0) {
        result += "，金额减少${diffAmount.abs().toStringAsFixed(2)}元";
      } else {
        result += "，金额相同";
      }
      
      if (diffCount > 0) {
        result += "，交易数增加$diffCount笔";
      } else if (diffCount < 0) {
        result += "，交易数减少${diffCount.abs()}笔";
      } else {
        result += "，交易数相同";
      }
      
      return result;
      
    } catch (e) {
      debugPrint('[DatabaseService] _queryConsumptionCompare error: $e');
      return "对比查询失败";
    }
  }
  
  /// 查询指定时间范围内的交易记录
  Future<List<Map<String, dynamic>>> _queryTransactionsInRange(
    Database db,
    Map<String, int>? timeRange,
    List<String> baseConditions,
    List<dynamic> baseArgs,
  ) async {
    List<String> conditions = List.from(baseConditions);
    List<dynamic> args = List.from(baseArgs);
    
    if (timeRange != null) {
      conditions.add('created_at >= ? AND created_at < ?');
      args.add(timeRange['start']);
      args.add(timeRange['end']);
    }
    
    return await db.query(
      'transactions',
      where: conditions.isNotEmpty ? conditions.join(' AND ') : null,
      whereArgs: args.isNotEmpty ? args : null,
      orderBy: 'created_at DESC',
    );
  }
  
  /// 计算交易统计信息
  Map<String, dynamic> _calculateTransactionStats(List<Map<String, dynamic>> transactions) {
    double totalAmount = 0;
    int count = transactions.length;
    
    for (final transaction in transactions) {
      totalAmount += transaction['amount'] as double;
    }
    
    return {
      'count': count,
      'total': totalAmount,
      'amount': totalAmount.abs().toStringAsFixed(2),
    };
  }
  
  /// 查询消费统计
  Future<String> _queryConsumptionStats(String? timeStr, String? filter) async {
    try {
      final db = await database;
      
      // 使用时间处理器解析时间范围
      final timeRange = TimeProcessor.processTime(timeStr);
      debugPrint('[DatabaseService] parsed time range: $timeRange');
      
      // 构建查询条件
      List<String> conditions = [];
      List<dynamic> args = [];
      
      if (timeRange != null) {
        conditions.add('created_at >= ? AND created_at < ?');
        args.add(timeRange['start']);
        args.add(timeRange['end']);
      }
      
      // 添加筛选条件（如果有）
      if (filter != null && filter.isNotEmpty && filter != '_') {
        conditions.add('note LIKE ?');
        args.add('%$filter%');
      }
      
      // 查询交易记录
      final transactions = await db.query(
        'transactions',
        where: conditions.isNotEmpty ? conditions.join(' AND ') : null,
        whereArgs: args.isNotEmpty ? args : null,
        orderBy: 'created_at DESC',
      );
      
      debugPrint('[DatabaseService] found ${transactions.length} transactions');
      
      if (transactions.isEmpty) {
        return "没有找到相关消费记录";
      }
      
      // 计算统计信息
      double totalAmount = 0;
      int count = transactions.length;
      
      for (final transaction in transactions) {
        totalAmount += transaction['amount'] as double;
      }
      
      // 格式化金额
      final amountStr = totalAmount.abs().toStringAsFixed(2);
      
      // 构建时间描述
      String timeDesc = "";
      if (timeStr != null && timeStr != '_' && timeStr.isNotEmpty) {
        timeDesc = "${_getTimeDescription(timeStr)}";
      }
      
      // 返回统计结果
      return "${timeDesc}消费共${count}笔，一共${amountStr}元";
      
    } catch (e) {
      debugPrint('[DatabaseService] _queryConsumptionStats error: $e');
      return "统计查询失败";
    }
  }
  
  /// 获取时间的中文描述
  String _getTimeDescription(String timeStr) {
    switch (timeStr) {
      case '今天':
        return '今天';
      case '昨天':
        return '昨天';
      case '本周':
        return '本周';
      case '上周':
        return '上周';
      case '本月':
      case '这个月':
        return '本月';
      case '上个月':
        return '上个月';
      case '今年':
        return '今年';
      case '去年':
        return '去年';
      case '最近一周':
        return '最近一周';
      case '最近三个月':
        return '最近三个月';
      default:
        // 尝试解析具体日期
        if (timeStr.contains('月') && timeStr.contains('日')) {
          return timeStr;
        }
        return '';
    }
  }
  
  Future<String> lookup(Map<String, dynamic> cmd) async {
    try {
      final keyword = cmd['keyword'] as String?;
      final lookupType = cmd['lookupType'] as String?;
      final target = cmd['target'] as String?;
      
      if (keyword == null || keyword.isEmpty) {
        return "没有找到查询条件";
      }
      
      final db = await database;
      
      // 根据lookupType决定查询范围
      String? whereClause;
      List<dynamic>? whereArgs;
      
      if (lookupType == 'MEDIA') {
        whereClause = 'root_type_id = ? AND content LIKE ?';
        whereArgs = ['0', '%$keyword%'];
      } else if (lookupType == 'TODO') {
        whereClause = 'root_type_id = ? AND content LIKE ?';
        whereArgs = ['1', '%$keyword%'];
      } else if (lookupType == 'NOTE') {
        whereClause = 'root_type_id = ? AND content LIKE ?';
        whereArgs = ['2', '%$keyword%'];
      } else {
        // 通用查询
        whereClause = 'content LIKE ?';
        whereArgs = ['%$keyword%'];
      }
      
      final records = await db.query(
        'records',
        where: whereClause,
        whereArgs: whereArgs,
        orderBy: 'created_at DESC',
        limit: 3,
      );
      
      if (records.isEmpty) {
        return "没有找到关于$keyword的${_getTypeName(lookupType)}记录";
      }
      
      // 返回最相关的记录内容
      final record = records.first;
      final content = record['content'] as String;
      
      // 根据类型决定是否显示时间
      if (lookupType == 'TODO') {
        final displayTimestamp = resolveTodoLookupDisplayTimestamp(record);
        if (displayTimestamp == null) {
          return content;
        }
        final dateTime = DateTime.fromMillisecondsSinceEpoch(displayTimestamp);
        final timeStr = "${dateTime.month}月${dateTime.day}日${dateTime.hour}:${dateTime.minute.toString().padLeft(2, '0')}";
        return "$timeStr $content";
      } else {
        // MEDIA和NOTE类型不显示时间，直接返回内容
        return content;
      }
      
    } catch (e) {
      debugPrint('[DatabaseService] lookup error: $e');
      return "追溯失败";
    }
  }
  
  String _getTypeName(String? lookupType) {
    switch (lookupType) {
      case 'MEDIA':
        return '媒体';
      case 'TODO':
        return '待办';
      case 'NOTE':
        return '笔记';
      default:
        return '';
    }
  }
  
  Future<void> modify(Map<String, dynamic> cmd) async {}

  Future<void> close() async {
    if (_database != null) {
      await _database!.close();
      _database = null;
    }
  }
}
