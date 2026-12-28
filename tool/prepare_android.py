from pathlib import Path
import re

# This script runs after Flutter creates the Android project and after pub get.
def force_compile_sdk(file: Path) -> bool:
    source = file.read_text()
    updated = re.sub(
        r"(?m)^(\s*compileSdk(?:Version)?\s*(?:=\s*)?)(?:flutter\.compileSdkVersion|\d+)(\s*)$",
        r"\g<1>36\g<2>",
        source,
    )
    if updated != source:
        file.write_text(updated)
        print(f"Set compileSdk 36 in {file}")
        return True
    return False

# Set the application module's compile SDK.
app_gradle = Path("android/app/build.gradle.kts")
force_compile_sdk(app_gradle)
app_text = app_gradle.read_text()

dependency = '    implementation("androidx.media3:media3-transformer:1.5.1")\n'
if "media3-transformer" not in app_text:
    marker = "dependencies {"
    if marker in app_text:
        app_text = app_text.replace(marker, marker + "\n" + dependency, 1)
    else:
        app_text = app_text.rstrip() + "\n\ndependencies {\n" + dependency + "}\n"
    app_gradle.write_text(app_text)

# Flutter plugins are separate Gradle modules. Force their Android library
# compileSdk to 36 at the root project level (app-only compileSdk is not enough).
root_gradle = Path("android/build.gradle.kts")
root_text = root_gradle.read_text()
plugin_sdk_block = """subprojects {
    afterEvaluate {
        (extensions.findByName("android") as? com.android.build.gradle.BaseExtension)
            ?.compileSdkVersion(36)
    }
}
"""
if "compileSdkVersion(36)" not in root_text:
    marker = 'subprojects {\n    project.evaluationDependsOn(":app")\n}'
    if marker in root_text:
        root_text = root_text.replace(marker, plugin_sdk_block + "\n" + marker, 1)
    else:
        root_text = root_text.rstrip() + "\n\n" + plugin_sdk_block
    root_gradle.write_text(root_text)

main_activity = Path("android/app/src/main/kotlin/com/example/yahaya_video_editor/MainActivity.kt")
main_activity.parent.mkdir(parents=True, exist_ok=True)
main_activity.write_text(r"""package com.example.yahaya_video_editor

import android.net.Uri
import androidx.media3.common.MediaItem
import androidx.media3.common.util.UnstableApi
import androidx.media3.effect.Presentation
import androidx.media3.transformer.Composition
import androidx.media3.transformer.EditedMediaItem
import androidx.media3.transformer.EditedMediaItemSequence
import androidx.media3.transformer.Effects
import androidx.media3.transformer.DefaultEncoderFactory
import androidx.media3.transformer.VideoEncoderSettings
import androidx.media3.transformer.ExportException
import androidx.media3.transformer.ExportResult
import androidx.media3.transformer.Transformer
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

@UnstableApi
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
                val rawClips = call.argument<List<Map<String, Number>>>("clips")
                val quality = call.argument<String>("quality") ?: "hd"
                val (targetHeight, targetBitrate) = when (quality) {
                    "sd" -> 480 to 1_800_000
                    "fhd" -> 1080 to 8_000_000
                    "high" -> 0 to 14_000_000
                    else -> 720 to 4_500_000
                }
                val clipRanges = rawClips?.mapNotNull { clip ->
                    val start = clip["startMs"]?.toLong()
                    val end = clip["endMs"]?.toLong()
                    if (start != null && end != null && end > start) start to end else null
                } ?: emptyList()

                if (inputPath.isNullOrBlank() || outputPath.isNullOrBlank() ||
                    clipRanges.isEmpty() || !File(inputPath).exists()) {
                    result.error("INVALID_INPUT", "Bayanan bidiyo ba su cika ba.", null)
                    return@setMethodCallHandler
                }

                try {
                    File(outputPath).parentFile?.mkdirs()
                    val editedItems = clipRanges.map { (startMs, endMs) ->
                        val clipping = MediaItem.ClippingConfiguration.Builder()
                            .setStartPositionMs(startMs)
                            .setEndPositionMs(endMs)
                            .build()
                        val mediaItem = MediaItem.Builder()
                            .setUri(Uri.fromFile(File(inputPath)))
                            .setClippingConfiguration(clipping)
                            .build()
                        val videoEffects = if (targetHeight > 0) {
                            listOf(Presentation.createForHeight(targetHeight))
                        } else {
                            emptyList()
                        }
                        EditedMediaItem.Builder(mediaItem)
                            .setEffects(Effects(emptyList(), videoEffects))
                            .build()
                    }
                    val sequence = EditedMediaItemSequence.Builder(editedItems).build()
                    val compositionToExport = Composition.Builder(sequence).build()

                    val encoderFactory = DefaultEncoderFactory.Builder(this)
                        .setRequestedVideoEncoderSettings(
                            VideoEncoderSettings.Builder()
                                .setBitrate(targetBitrate)
                                .build()
                        )
                        .build()
                    val transformer = Transformer.Builder(this)
                        .setEncoderFactory(encoderFactory)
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

                    transformer.start(compositionToExport, outputPath)
                } catch (error: Exception) {
                    result.error("EXPORT_FAILED", error.message, null)
                }
            }
    }
}
""")
print("Prepared Android Media3 bridge and enforced compileSdk 36 for app and affected plugins.")
