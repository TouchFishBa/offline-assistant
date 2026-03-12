# 生产环境路线图

## 语音识别升级计划

### 当前状态
- **当前方案**: Vosk small model (42MB)
- **当前阶段**: 开发测试阶段
- **识别率**: 一般，满足基本需求

### 生产环境目标
- **目标方案**: PaddleSpeech Large Model
- **预期大小**: 500MB+
- **预期识别率**: 优秀（百度训练，中文优化）
- **额外功能**: 支持方言（粤语、四川话等）

### 技术债务
- [ ] PaddleSpeech 无官方 Flutter 插件，需要自行开发原生绑定
- [ ] 需要集成 Paddle Lite 推理框架
- [ ] APK 体积将显著增加（500MB+）
- [ ] 需要大量原生代码开发（Android/iOS）

### 优先级
**P1** - 上线前必须完成

### 负责人提醒
> **@Amelia (Dev Agent)**: 生产环境上线前，必须将 Vosk 替换为 PaddleSpeech Large 版本，以提升中文语音识别准确率。

### 相关文件
- 当前实现: `lib/services/vosk_service.dart`
- Android 原生: `android/app/src/main/kotlin/.../MainActivity.kt`
- 模型目录: `assets/models/`

---
*创建于: 2026-02-15*
*最后更新: 2026-02-15*
