# youtubedl-android: VideoInfo and friends are mapped by Jackson through
# reflection, and the library is called from Kotlin only by its public API.
-keep class com.yausername.** { *; }
-keep class com.fasterxml.jackson.** { *; }
-dontwarn com.fasterxml.jackson.databind.**
-dontwarn java.beans.**
-dontwarn org.w3c.dom.bootstrap.**
