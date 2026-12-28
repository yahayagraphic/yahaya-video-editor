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
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.RectF
import android.graphics.Typeface
import androidx.media3.common.MediaItem
import androidx.media3.common.util.UnstableApi
import androidx.media3.effect.Presentation
import androidx.media3.effect.BitmapOverlay
import androidx.media3.effect.OverlayEffect
import androidx.media3.effect.StaticOverlaySettings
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
                val overlayImagePath = call.argument<String>("overlayImagePath")
                val overlayGraphic = call.argument<String>("overlayGraphic")
                val overlayGraphicType = call.argument<String>("overlayGraphicType") ?: "sticker"
                val overlayX = (call.argument<Double>("overlayX") ?: 0.68).toFloat()
                val overlayY = (call.argument<Double>("overlayY") ?: 0.12).toFloat()
                val overlayScale = (call.argument<Double>("overlayScale") ?: 1.0).toFloat()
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
                    val videoEffects = mutableListOf<androidx.media3.common.Effect>()
                    if (targetHeight > 0) videoEffects.add(Presentation.createForHeight(targetHeight))
                    val overlayBitmap = when {
                        !overlayImagePath.isNullOrBlank() && File(overlayImagePath).exists() ->
                            android.graphics.BitmapFactory.decodeFile(overlayImagePath)
                        !overlayGraphic.isNullOrBlank() -> {
                            val bitmap = Bitmap.createBitmap(512, 512, Bitmap.Config.ARGB_8888)
                            val canvas = Canvas(bitmap)
                            val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                                textAlign = Paint.Align.CENTER
                                textSize = 300f
                                color = Color.WHITE
                                typeface = Typeface.DEFAULT_BOLD
                            }
                            if (overlayGraphicType == "social") {
                                paint.color = Color.WHITE
                                paint.style = Paint.Style.STROKE
                                paint.strokeWidth = 28f
                                when (overlayGraphic) {
                                    "Instagram" -> {
                                        canvas.drawRoundRect(RectF(80f, 80f, 432f, 432f), 90f, 90f, paint)
                                        canvas.drawCircle(256f, 256f, 86f, paint)
                                        paint.style = Paint.Style.FILL
                                        canvas.drawCircle(365f, 145f, 22f, paint)
                                    }
                                    "Facebook" -> {
                                        paint.style = Paint.Style.FILL
                                        paint.textSize = 390f
                                        canvas.drawText("f", 256f, 390f, paint)
                                    }
                                    "TikTok" -> {
                                        paint.style = Paint.Style.FILL
                                        paint.textSize = 300f
                                        canvas.drawText("♪", 256f, 360f, paint)
                                    }
                                    "YouTube" -> {
                                        paint.style = Paint.Style.FILL
                                        canvas.drawRoundRect(RectF(55f, 125f, 457f, 387f), 85f, 85f, paint)
                                        paint.color = Color.rgb(37, 99, 235)
                                        val play = android.graphics.Path().apply { moveTo(220f, 190f); lineTo(220f, 322f); lineTo(335f, 256f); close() }
                                        canvas.drawPath(play, paint)
                                    }
                                    "WhatsApp" -> {
                                        canvas.drawCircle(256f, 240f, 175f, paint)
                                        paint.style = Paint.Style.FILL
                                        paint.textSize = 220f
                                        canvas.drawText("☎", 256f, 320f, paint)
                                    }
                                    else -> {
                                        paint.style = Paint.Style.FILL
                                        paint.textSize = 280f
                                        canvas.drawText("X", 256f, 355f, paint)
                                    }
                                }
                            } else if (overlayGraphicType == "shape") {
                                paint.color = Color.rgb(37, 99, 235)
                                val rect = RectF(70f, 70f, 442f, 442f)
                                when (overlayGraphic) {
                                    "circle" -> canvas.drawOval(rect, paint)
                                    "square" -> canvas.drawRoundRect(rect, 35f, 35f, paint)
                                    "star" -> {
                                        val path = android.graphics.Path()
                                        for (i in 0 until 10) {
                                            val angle = Math.PI * i / 5 - Math.PI / 2
                                            val radius = if (i % 2 == 0) 190.0 else 85.0
                                            val x = (256 + radius * kotlin.math.cos(angle)).toFloat()
                                            val y = (256 + radius * kotlin.math.sin(angle)).toFloat()
                                            if (i == 0) path.moveTo(x, y) else path.lineTo(x, y)
                                        }
                                        path.close()
                                        canvas.drawPath(path, paint)
                                    }
                                    "arrow" -> {
                                        paint.strokeWidth = 48f
                                        paint.strokeCap = Paint.Cap.ROUND
                                        canvas.drawLine(90f, 256f, 400f, 256f, paint)
                                        canvas.drawLine(285f, 130f, 410f, 256f, paint)
                                        canvas.drawLine(285f, 382f, 410f, 256f, paint)
                                    }
                                    else -> canvas.drawText("♥", 256f, 360f, paint)
                                }
                            } else {
                                canvas.drawText(overlayGraphic, 256f, 355f, paint)
                            }
                            bitmap
                        }
                        else -> null
                    }
                    if (overlayBitmap != null) {
                        val settings = StaticOverlaySettings.Builder()
                            .setBackgroundFrameAnchor(
                                (overlayX * 2f - 1f).coerceIn(-1f, 1f),
                                (1f - overlayY * 2f).coerceIn(-1f, 1f))
                            .setOverlayFrameAnchor(0f, 0f)
                            .setScale(overlayScale, overlayScale)
                            .build()
                        val bitmapOverlay = BitmapOverlay.createStaticBitmapOverlay(overlayBitmap, settings)
                        videoEffects.add(OverlayEffect(listOf(bitmapOverlay)))
                    }
                    val finalItems = editedItems.map { item ->
                        EditedMediaItem.Builder(item.mediaItem)
                            .setEffects(Effects(emptyList(), videoEffects))
                            .build()
                    }
                    val finalSequence = EditedMediaItemSequence.Builder(finalItems).build()
                    val compositionToExport = Composition.Builder(finalSequence).build()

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
