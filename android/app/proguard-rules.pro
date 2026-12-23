# Production ProGuard rules — extend when enabling R8 minify on release builds.
-keep class com.dce.educer.** { *; }

# Step counter background tracking (flutter_background_service)
-keep class id.flutter.flutter_background_service.** { *; }
-keep class id.flutter.** { *; }
-keepattributes *Annotation*

# MediaPipe Tasks (pose landmarker) — JNI + generated task APIs must not be stripped/obfuscated.
-keep public interface com.google.mediapipe.framework.* { public *; }
-keep public class com.google.mediapipe.framework.Packet {
    public static *** create(***);
    public long getNativeHandle();
    public void release();
}
-keep public class com.google.mediapipe.framework.PacketCreator { *** releaseWithSyncToken(...); }
-keep public class com.google.mediapipe.framework.MediaPipeException { <init>(int, byte[]); }
-keep class com.google.mediapipe.framework.ProtoUtil$SerializedMessage { *; }
-keep class com.google.mediapipe.tasks.** { *; }
-keep class com.google.mediapipe.framework.** { *; }
# MediaPipe logging/task protos (e.g. SystemInfo.platform_). R8 mapped SystemInfo -> H4.H
# and renamed fields to a/b; MessageSchema.makeImmutable() then fails by reflected name.
-keep class com.google.mediapipe.proto.** { *; }
# protobuf-javalite does not ship consumer ProGuard rules; preserve lite message field names.
-keepclassmembers class * extends com.google.protobuf.GeneratedMessageLite {
    <fields>;
}
# Google Flogger: MediaPipe Graph.<clinit> uses FluentLogger.forEnclosingClass() which walks the
# stack (StackBasedCallerFinder). R8 renamed FluentLogger -> B3.d → "no caller found on the stack".
# https://github.com/google-ai-edge/mediapipe/issues/6138
-keepnames class com.google.common.flogger.** { *; }
-keep class com.google.common.flogger.** { *; }
-keep class com.google.common.flogger.backend.** { *; }
-keep class com.google.common.flogger.parser.** { *; }
-keep class com.google.common.flogger.util.** { *; }
-keepattributes SourceFile,LineNumberTable,EnclosingMethod,InnerClasses
-keepclasseswithmembernames class * { native <methods>; }
-dontwarn com.google.mediapipe.proto.CalculatorProfileProto$CalculatorProfile
-dontwarn com.google.mediapipe.proto.GraphTemplateProto$CalculatorGraphTemplate
-dontwarn com.google.mediapipe.proto.**

# AutoValue / annotation processors reference javax.lang.model (JDK compiler API), not on Android.
-dontwarn javax.lang.model.SourceVersion
-dontwarn javax.lang.model.element.Element
-dontwarn javax.lang.model.element.ElementKind
-dontwarn javax.lang.model.type.TypeMirror
-dontwarn javax.lang.model.type.TypeVisitor
-dontwarn javax.lang.model.util.SimpleTypeVisitor8
-dontwarn javax.lang.model.**
-dontwarn com.google.auto.value.processor.**
-dontwarn com.google.auto.value.extension.memoized.Memoized
-dontwarn com.google.auto.value.extension.memoized.**
-dontwarn autovalue.shaded.**