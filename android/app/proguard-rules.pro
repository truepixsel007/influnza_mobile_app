# Extra rules for shrinking the release build. Flutter's Gradle plugin expects
# this file to exist.

# Razorpay checkout, as its README asks. It calls these by name.
-keepattributes *Annotation*
-dontwarn com.razorpay.**
-keep class com.razorpay.** { *; }
-keepclasseswithmembers class * {
    public void onPayment*(...);
}
