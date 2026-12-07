# youtubedl-android: VideoInfo and friends are mapped by Jackson through
# reflection, and the library is called from Kotlin only by its public API.
-keep class com.yausername.** { *; }
-keep class com.fasterxml.jackson.** { *; }
# The library unpacks Python and ffmpeg with commons-compress, whose
# ExtraFieldUtils creates zip extra-field classes by reflection: stripped,
# every call failed with NoClassDefFoundError.
-keep class org.apache.commons.compress.** { *; }
-keep class org.apache.commons.io.** { *; }
-dontwarn com.fasterxml.jackson.databind.**
-dontwarn org.apache.commons.compress.**
-dontwarn java.beans.**
-dontwarn org.w3c.dom.bootstrap.**
