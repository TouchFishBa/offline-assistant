# 离线语音助手 APP

基于 Flutter 开发的离线智能语音助手，使用本地 GGUF 格式大语言模型，无需联网即可运行。

## 功能特性

- 🤖 **本地大模型**：使用 Qwen2.5-0.5B 微调模型，GGUF 格式量化
- 📱 **完全离线**：无需网络连接，保护隐私
- 💰 **语音记账**：支持自然语言记账
- ⏰ **待办提醒**：语音添加待办事项
- 📝 **笔记记录**：支持多种类型笔记
- 🔍 **智能查询**：查询历史记录
- ✏️ **修改功能**：支持修改已记录内容
- 🏷️ **子类型分组**：笔记页面支持细分子类型分组显示

## 项目结构

```
lib/
├── main.dart                 # 应用入口
├── providers/
│   ├── app_provider.dart     # 全局状态管理
│   └── theme_provider.dart   # 主题管理
├── services/
│   ├── llm_service.dart      # LLM 推理服务
│   └── database_service.dart # 本地数据库
├── screens/
│   ├── home_screen.dart      # 主页面
│   ├── chat_screen.dart      # 对话页面
│   ├── history_screen.dart   # 历史记录
│   ├── notes/                # 笔记模块
│   │   └── notes_screen.dart # 笔记页面（含子类型分组）
│   └── settings_screen.dart  # 设置页面
├── models/
│   └── record.dart           # 记录数据模型
└── theme/                    # 主题系统
    ├── theme_extension.dart  # 主题扩展
    ├── glass_theme.dart      # 玻璃主题
    └── minimal_theme.dart    # 极简主题
```

## 环境要求

- Flutter SDK >= 3.0.0
- Dart SDK >= 3.0.0
- Android SDK (Android 6.0+)
- Xcode (iOS 12+)

## 快速开始

### 1. 安装依赖

```bash
cd mobile_app
flutter pub get
```

### 2. 添加模型文件

将 GGUF 模型文件复制到项目中：

```bash
mkdir -p assets/models
cp ../models/v3_q8.gguf assets/models/
```

### 3. 运行应用

**Android：**
```bash
flutter run
```

**iOS：**
```bash
cd ios
pod install
cd ..
flutter run
```

## 构建发布版本

### Android APK

```bash
flutter build apk --release
```

输出：`build/app/outputs/flutter-apk/app-release.apk`

### Android App Bundle

```bash
flutter build appbundle --release
```

### iOS

```bash
flutter build ios --release
```

## 模型说明

当前使用模型：
- **基础模型**：Qwen2.5-0.5B-Instruct
- **微调版本**：V3 (语音助手专用)
- **量化格式**：GGUF Q8_0 (8位量化)
- **文件大小**：约 500MB
- **模型路径**：`assets/models/v3_q8.gguf`

## 实现说明

### LLM 推理

目前 `llm_service.dart` 中的推理功能是**模拟实现**，实际部署需要：

1. **编译 llama.cpp 动态库**
   - Android: 编译 `libllama.so`
   - iOS: 编译 `libllama.dylib`

2. **FFI 绑定**
   - 使用 `dart:ffi` 绑定 llama.cpp 接口
   - 或使用第三方库如 `llama_cpp_dart`

3. **推荐方案**
   - 使用 [llama_cpp_dart](https://github.com/netdur/llama_cpp_dart) 包
   - 或使用 [flutter_llama](https://github.com/Telosnex/flutter_llama)

### 数据库

使用 SQLite 本地存储：
- 记账记录
- 待办事项
- 笔记内容
- 对话历史

## 命令格式

模型输出的结构化指令格式：

```
[FIN] 金额 | 类别 | 物品 | 时间      # 记账
[TODO] 内容 | 时间                   # 待办
[NOTE] 内容                          # 笔记
[MEDIA] 内容                         # 媒体
[TRAVEL] 内容                        # 旅行
[QRY] 维度 | 时间 | 筛选             # 查询
[LOOKUP] 类型 | 关键词 | 目标        # 追溯
[MOD] 目标 | 变更                    # 修改
```

## 开发计划

- [x] 子类型分组功能 ✅
- [ ] 集成真实 LLM 推理 (llama.cpp)
- [ ] 语音识别 (STT)
- [ ] 语音合成 (TTS)
- [ ] 数据导出/导入

## 📖 功能详解

### 子类型分组

笔记页面新增的子类型分组功能，提供更细粒度的数据组织方式：

#### 使用方法
1. 进入笔记页面
2. 点击右上角"子类型"开关
3. 选择显示模式：
   - **关闭**：按根类型分组（媒体记录、待办事项、笔记备忘）
   - **开启**：显示父类型和子类型标签，数据自动归类

#### 数据组织示例
```
媒体记录
├── 📷 图片 (15张)
│   ├── 旅行照片1.jpg
│   ├── 家庭聚会.jpg
│   └── ...
├── 🎥 视频 (3个)
│   ├── 生日派对.mp4
│   └── ...
└── 📄 其他 (2个)
    ├── 文档.pdf
    └── ...
```

#### 技术特性
- **智能分组**：有子类型的记录自动归类，无子类型的保留在父类型
- **动态显示**：空的子类型标签自动隐藏
- **主题适配**：支持卡通、玻璃、极简三种主题
- **性能优化**：按需加载，缓存机制，异步处理

详细文档请参考：[子类型分组功能文档](docs/features/sub-type-grouping.md)
- [ ] 图表统计
- [ ] 多语言支持

## 许可证

MIT License
