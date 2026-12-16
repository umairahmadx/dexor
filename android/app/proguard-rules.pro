# Optional ML Kit text-recognition language packs are referenced by
# google_mlkit_text_recognition but are only bundled when the corresponding
# language dependency is added. Suppress the resulting R8 missing-class warnings.
-dontwarn com.google.mlkit.vision.text.chinese.**
-dontwarn com.google.mlkit.vision.text.devanagari.**
-dontwarn com.google.mlkit.vision.text.japanese.**
-dontwarn com.google.mlkit.vision.text.korean.**
