from pathlib import Path

# This script runs in GitHub Actions after Flutter generates the Android folder.
gradle = Path("android/app/build.gradle.kts")
text = gradle.read_text()

# AndroidX lifecycle used by file_picker now requires compileSdk 36 or newer.
text = text.replace(
    "compileSdk = flutter.compileSdkVersion",
    "compileSdk = 36",
)
text = text.replace(
    "compileSdkVersion = flutter.compileSdkVersion",
    "compileSdkVersion = 36",
)

dependency = '    implementation("androidx.media3:media3-transformer:1.5.1")\n'
if "media3-transformer" not in text:
    marker = "dependencies {"
    if marker in text:
        text = text.replace(marker, marker + "\n" + dependency, 1)
    else:
        text = text.rstrip() + "\n\ndependencies {\n" + dependency + "}\n"
gradle.write_text(text)

main_activity = Path("android/app/src/main/kotlin/com/example/yahaya_video_editor/MainActivity.kt")
main_activity.parent.mkdir(parents=True, exist_ok=True)
main_activity.write_text(r"""package com.example.yahaya_video_editor

import android.net.Uri
import androidx.media3.common.MediaItem
import androidx.media3.transformer.Composition
import androidx.media3.transformer.EditedMediaItem
import androidx.media3.transformer.ExportException
import androidx.media3.transformer.ExportResult
import androidx.media3.transformer.Transformer
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    private val channelName = "yahaya.video/export"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                if (call.method != "exportTrimmedVideo") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }

                val inputPath = call.argument<String>("inputPath")
                val outputPath = call.argument<String>("outputPath")
                val startMs = call.argument<Number>("startMs")?.toLong() ?: 0L
                val endMs = call.argument<Number>("endMs")?.toLong() ?: 0L

                if (inputPath.isNullOrBlank() || outputPath.isNullOrBlank() ||
                    endMs <= startMs || !File(inputPath).exists()) {
                    result.error("INVALID_INPUT", "Bayanan bidiyo ba su cika ba.", null)
                    return@setMethodCallHandler
                }

                try {
                    File(outputPath).parentFile?.mkdirs()
                    val clipping = MediaItem.ClippingConfiguration.Builder()
                        .setStartPositionMs(startMs)
                        .setEndPositionMs(endMs)
                        .build()
                    val mediaItem = MediaItem.Builder()
                        .setUri(Uri.fromFile(File(inputPath)))
                        .setClippingConfiguration(clipping)
                        .build()
                    val editedItem = EditedMediaItem.Builder(mediaItem).build()

                    val transformer = Transformer.Builder(this)
                        .addListener(object : Transformer.Listener {
                            override fun onCompleted(
                                composition: Composition,
                                exportResult: ExportResult
                            ) {
                                result.success(outputPath)
                            }

                            override fun onError(
                                composition: Composition,
                                exportResult: ExportResult,
                                exportException: ExportException
                            ) {
                                result.error(
                                    "EXPORT_FAILED",
                                    exportException.message ?: "An kasa fitar da bidiyon.",
                                    null
                                )
                            }
                        })
                        .build()

                    transformer.start(editedItem, outputPath)
                } catch (error: Exception) {
                    result.error("EXPORT_FAILED", error.message, null)
                }
            }
    }
}
""")
print("Prepared Android Media3 bridge and set compileSdk to 36.")
