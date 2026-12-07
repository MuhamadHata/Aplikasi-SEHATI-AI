# Flutter & Engine Rules
-keepattributes *Annotation*
-keepattributes SourceFile,LineNumberTable
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }
-dontwarn io.flutter.embedding.**

# Firebase & Google Services (AARs supply their own consumer ProGuard rules; keep only entrypoints)
-dontwarn com.google.firebase.iid.FirebaseInstanceId
-dontwarn com.google.android.gms.**
-keep class com.google.firebase.messaging.** { *; }
-keep class com.google.android.gms.auth.api.signin.** { *; }

# App & Native Plugins
-keep class com.sehati.ai.** { *; }
-dontwarn com.sehati.ai.**

# ONNX Runtime Android (On-Device YOLOv8)
-keep class ai.onnxruntime.** { *; }
-dontwarn ai.onnxruntime.**
