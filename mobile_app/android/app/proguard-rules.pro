# Vosk 和 JNA ProGuard 规则

# 保留 JNA 类
-keep class com.sun.jna.** { *; }
-keepclassmembers class * extends com.sun.jna.** { *; }

# 保留 Vosk 类
-keep class org.vosk.** { *; }
-keepclassmembers class org.vosk.** { *; }

# 保留 native 方法
-keepclasseswithmembernames class * {
    native <methods>;
}

# 防止 JNA 被混淆
-dontwarn com.sun.jna.**
-dontwarn java.awt.**
