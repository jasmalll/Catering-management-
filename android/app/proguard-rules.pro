# flutter_local_notifications stores scheduled notification metadata using Gson.
# Preserve generic signatures so Gson TypeToken can resolve its type in release APKs.
-keepattributes Signature
-keepattributes *Annotation*
-keep,allowobfuscation,allowshrinking class com.google.gson.reflect.TypeToken
-keep,allowobfuscation,allowshrinking class * extends com.google.gson.reflect.TypeToken
-keep class com.dexterous.flutterlocalnotifications.** { *; }
