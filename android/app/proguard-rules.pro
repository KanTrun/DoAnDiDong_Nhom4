# TensorFlow Lite Flutter configuration for Select TF Ops support
-keep class org.tensorflow.lite.** { *; }
-keep class org.tensorflow.lite.select.** { *; }
-keep class org.tensorflow.lite.gpu.** { *; }
-keep class org.tensorflow.lite.support.** { *; }
-keep class org.tensorflow.lite.metadata.** { *; }

# Keep TensorFlow Select operations
-dontwarn org.tensorflow.lite.select.**
-dontwarn org.tensorflow.lite.gpu.**