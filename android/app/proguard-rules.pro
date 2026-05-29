# ML Kit text recognition - the plugin references Devanagari/Japanese/Korean
# recognizers in code even though we only use Chinese. Suppress R8 missing class errors.
-ignorewarnings
-keep class com.google.mlkit.vision.text.** { *; }
-keep class com.gdelataillade.alarm.** { *; }
