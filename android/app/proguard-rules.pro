# flutter_local_notifications reads its saved schedule through Gson's TypeToken. Without these rules R8
# strips the generic types and every reminder fails with "Missing type parameter", in release builds only.
-keepattributes Signature
-keep,allowobfuscation,allowshrinking class com.google.gson.reflect.TypeToken
-keep,allowobfuscation,allowshrinking class * extends com.google.gson.reflect.TypeToken
