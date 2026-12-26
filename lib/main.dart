import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:video_player/video_player.dart';

void main() => runApp(const YahayaVideoEditorApp());

const navy = Color(0xFF123B9A);
const orange = Color(0xFF155EEF);
const page = Color(0xFFF6F8FC);
const panel = Color(0xFFFFFFFF);
const exportChannel = MethodChannel('yahaya.video/export');

class YahayaVideoEditorApp extends StatelessWidget {
  const YahayaVideoEditorApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'YAHAYA VIDEO EDITOR',
        theme: ThemeData(useMaterial3: true).copyWith(
          scaffoldBackgroundColor: page,
          colorScheme: ColorScheme.fromSeed(
            seedColor: orange,
            brightness: Brightness.light,
            primary: orange,
            surface: panel,
          ),
          appBarTheme: const AppBarTheme(
            backgroundColor: page,
            foregroundColor: const Color(0xFF17233D),
            elevation: 0,
          ),
        ),
        home: const EditorHome(),
      );
}

class EditorHome extends StatefulWidget {
  const EditorHome({super.key});

  @override
  State<EditorHome> createState() => _EditorHomeState();
}

class _EditorHomeState extends State<EditorHome> {
  VideoPlayerController? controller;
  String? sourcePath;
  String videoName = 'Babu bidiyon da aka zaɓa';
  bool loading = false;
  bool exporting = false;
  Duration trimStart = Duration.zero;
  Duration? trimEnd;
  double playbackSpeed = 1;

  Duration get effectiveEnd =>
      trimEnd ?? controller?.value.duration ?? Duration.zero;

  String timeLabel(Duration value) {
    final minutes = value.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = value.inSeconds.remainder(60).toString().padLeft(2, '0');
    final tenths = value.inMilliseconds.remainder(1000) ~/ 100;
    return '$minutes:$seconds.$tenths';
  }

  void onVideoTick() {
    final current = controller;
    if (current == null || !current.value.isInitialized || !mounted) return;
    if (current.value.isPlaying &&
        trimEnd != null &&
        current.value.position >= trimEnd!) {
      current.pause();
    }
    setState(() {});
  }

  Future<void> importVideo() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.video,
      allowMultiple: false,
    );
    if (result == null || result.files.single.path == null) return;

    final nextPath = result.files.single.path!;
    final next = VideoPlayerController.file(File(nextPath));
    setState(() => loading = true);
    try {
      await next.initialize();
      await controller?.dispose();
      if (!mounted) {
        await next.dispose();
        return;
      }
      controller = next;
      controller!.addListener(onVideoTick);
      setState(() {
        sourcePath = nextPath;
        videoName = result.files.single.name;
        trimStart = Duration.zero;
        trimEnd = controller!.value.duration;
        playbackSpeed = 1;
        loading = false;
      });
    } catch (_) {
      await next.dispose();
      if (!mounted) return;
      setState(() => loading = false);
      showMessage('An kasa buɗe bidiyon. Gwada wani bidiyo.');
    }
  }

  void showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  void markStart() {
    final current = controller;
    if (current == null) return;
    if (current.value.position >= effectiveEnd) {
      showMessage('Farkon yanke dole ya kasance kafin ƙarshen bidiyo.');
      return;
    }
    setState(() => trimStart = current.value.position);
  }

  Future<void> markEnd() async {
    final current = controller;
    if (current == null) return;
    if (current.value.position <= trimStart) {
      showMessage('Ƙarshen yanke dole ya kasance bayan farkon bidiyo.');
      return;
    }
    setState(() => trimEnd = current.value.position);
    await current.pause();
  }

  Future<void> togglePlayback() async {
    final current = controller;
    if (current == null) return;
    if (current.value.isPlaying) {
      await current.pause();
    } else {
      if (current.value.position >= effectiveEnd ||
          current.value.position < trimStart) {
        await current.seekTo(trimStart);
      }
      await current.play();
    }
  }

  Future<void> setSpeed(double speed) async {
    setState(() => playbackSpeed = speed);
    await controller?.setPlaybackSpeed(speed);
  }

  Future<void> exportVideo() async {
    final path = sourcePath;
    if (path == null || controller == null) return;
    if (effectiveEnd <= trimStart) {
      showMessage('Da fatan zaɓi yankin bidiyon da ya dace.');
      return;
    }

    setState(() => exporting = true);
    try {
      final directory = await getApplicationDocumentsDirectory();
      final output = File(
        '${directory.path}/Yahaya_Export_${DateTime.now().millisecondsSinceEpoch}.mp4',
      );
      final savedPath = await exportChannel.invokeMethod<String>(
        'exportTrimmedVideo',
        {
          'inputPath': path,
          'outputPath': output.path,
          'startMs': trimStart.inMilliseconds,
          'endMs': effectiveEnd.inMilliseconds,
        },
      );
      if (!mounted) return;
      showMessage('An fitar da bidiyo: $savedPath');
    } on PlatformException catch (error) {
      showMessage(error.message ?? 'An samu matsala wajen fitar da bidiyo.');
    } catch (_) {
      showMessage('Ba a iya fitar da bidiyon ba. A sake gwadawa.');
    } finally {
      if (mounted) setState(() => exporting = false);
    }
  }

  @override
  void dispose() {
    controller?.removeListener(onVideoTick);
    controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final current = controller;
    final ready = current != null && current.value.isInitialized;
    const blue = Color(0xFF155EEF);
    const navy = Color(0xFF123B9A);
    const pale = Color(0xFFEAF1FF);
    const line = Color(0xFFDCE6FA);
    Widget tool(IconData icon, String label) => Container(
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(15), border: Border.all(color: line)),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Container(width: 40, height: 40, decoration: BoxDecoration(color: pale, borderRadius: BorderRadius.circular(12)), child: Icon(icon, color: blue)),
        const SizedBox(height: 7), Text(label, style: const TextStyle(color: navy, fontWeight: FontWeight.w800, fontSize: 11)),
      ]));
    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FE),
      appBar: AppBar(backgroundColor: Colors.white, surfaceTintColor: Colors.white, elevation: 0, titleSpacing: 18,
        title: Row(children: [
          Container(width: 38, height: 38, decoration: BoxDecoration(gradient: const LinearGradient(colors: [blue, navy]), borderRadius: BorderRadius.circular(11)), child: const Icon(Icons.movie_creation_rounded, color: Colors.white)),
          const SizedBox(width: 10),
          const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('YAHAYA', style: TextStyle(color: navy, fontSize: 15, fontWeight: FontWeight.w900, letterSpacing: 1.2)),
            Text('VIDEO EDITOR', style: TextStyle(color: blue, fontSize: 9, fontWeight: FontWeight.w800, letterSpacing: 2)),
          ]),
        ]),
        actions: [IconButton(onPressed: () => showAboutDialog(context: context, applicationName: 'YAHAYA VIDEO EDITOR', applicationVersion: '0.1.0'), icon: const Icon(Icons.help_outline_rounded, color: navy)), const SizedBox(width: 7)]),
      body: SafeArea(child: ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 28), children: [
        const Text('Edit Studio', style: TextStyle(color: navy, fontSize: 25, fontWeight: FontWeight.w900)),
        const SizedBox(height: 4),
        const Text('Create something worth watching.', style: TextStyle(color: Color(0xFF5571A8), fontSize: 12)),
        const SizedBox(height: 17),
        Container(padding: const EdgeInsets.all(19), decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [blue, navy], begin: Alignment.topLeft, end: Alignment.bottomRight),
          borderRadius: BorderRadius.circular(23), boxShadow: const [BoxShadow(color: Color(0x26155EEF), blurRadius: 18, offset: Offset(0, 8))]),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Row(children: [Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 18), SizedBox(width: 7), Text('YOUR CREATIVE WORKSPACE', style: TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1.2))]),
            const SizedBox(height: 13),
            const Text('Bring your video\nto life.', style: TextStyle(color: Colors.white, fontSize: 26, height: 1.08, fontWeight: FontWeight.w900)),
            const SizedBox(height: 8),
            Text('Import a clip and start creating with simple editing tools.', style: TextStyle(color: Colors.white.withValues(alpha: .86), fontSize: 12)),
            const SizedBox(height: 17),
            SizedBox(width: double.infinity, child: FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: navy, padding: const EdgeInsets.symmetric(vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13))),
              onPressed: loading ? null : importVideo,
              icon: loading ? const SizedBox(width: 17, height: 17, child: CircularProgressIndicator(strokeWidth: 2, color: navy)) : const Icon(Icons.add_rounded),
              label: Text(loading ? 'Importing video...' : (ready ? 'Replace video' : 'Start new project')))),
          ])),
        const SizedBox(height: 22),
        Row(children: [
          const Expanded(child: Text('EDITOR WORKSPACE', style: TextStyle(color: navy, fontSize: 12, fontWeight: FontWeight.w900, letterSpacing: 1))),
          if (ready) const Text('CLIP LOADED', style: TextStyle(color: blue, fontSize: 9, fontWeight: FontWeight.w900)),
        ]),
        const SizedBox(height: 10),
        Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(21), border: Border.all(color: line)),
          child: Column(children: [
            Container(height: 218, width: double.infinity, decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF102B69), Color(0xFF071A46)]), borderRadius: BorderRadius.circular(15)), clipBehavior: Clip.antiAlias,
              child: ready ? Stack(alignment: Alignment.center, children: [
                Center(child: AspectRatio(aspectRatio: current.value.aspectRatio, child: VideoPlayer(current))),
                Positioned(top: 10, left: 10, child: Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5), decoration: BoxDecoration(color: navy.withValues(alpha: .75), borderRadius: BorderRadius.circular(7)), child: const Text('PREVIEW', style: TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w900)))),
                IconButton.filled(style: IconButton.styleFrom(backgroundColor: Colors.white, foregroundColor: blue, fixedSize: const Size(55, 55)), onPressed: togglePlayback, icon: Icon(current.value.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded, size: 30)),
              ]) : const Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(Icons.video_library_rounded, color: Colors.white, size: 43), SizedBox(height: 10),
                Text('VIDEO PREVIEW', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w900, letterSpacing: 1)),
                SizedBox(height: 5), Text('Your selected clip appears here', style: TextStyle(color: Color(0xFFDCE6FA), fontSize: 11)),
              ])),
            if (ready) ...[
              const SizedBox(height: 13),
              Row(children: [
                const Icon(Icons.movie_outlined, color: blue, size: 19), const SizedBox(width: 7),
                Expanded(child: Text(videoName, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: navy, fontSize: 12, fontWeight: FontWeight.w800))),
                Text(timeLabel(current.value.position), style: const TextStyle(color: blue, fontSize: 11, fontWeight: FontWeight.w900)),
              ]),
              VideoProgressIndicator(current, allowScrubbing: true, padding: const EdgeInsets.symmetric(vertical: 10), colors: const VideoProgressColors(playedColor: blue, bufferedColor: Color(0xFFB7CCF8), backgroundColor: Color(0xFFE7EEFC))),
              Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: const Color(0xFFF5F8FF), borderRadius: BorderRadius.circular(14), border: Border.all(color: line)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Row(children: [Icon(Icons.view_timeline_rounded, color: blue, size: 18), SizedBox(width: 7), Text('CLIP TIMELINE', style: TextStyle(color: navy, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: .9))]),
                  const SizedBox(height: 10),
                  Container(height: 38, padding: const EdgeInsets.all(4), decoration: BoxDecoration(color: pale, borderRadius: BorderRadius.circular(8)),
                    child: Row(
                      children: List.generate(
                        8,
                        (i) => Expanded(
                          child: Container(
                            margin: const EdgeInsets.symmetric(horizontal: 2),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: i.isEven
                                    ? const [blue, Color(0xFF6D9BFF)]
                                    : const [navy, blue],
                              ),
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 9),
                  Row(children: [
                    Expanded(child: OutlinedButton(onPressed: markStart, child: const Text('Set start'))),
                    const SizedBox(width: 8),
                    Expanded(child: OutlinedButton(onPressed: markEnd, child: const Text('Set end'))),
                  ]),
                  Text('Selected: ' + timeLabel(trimStart) + ' – ' + timeLabel(effectiveEnd), style: const TextStyle(color: blue, fontSize: 10, fontWeight: FontWeight.w800)),
                ])),
              Row(children: [
                const Icon(Icons.speed_rounded, color: blue, size: 18), const SizedBox(width: 7),
                const Text('Preview speed', style: TextStyle(color: navy, fontSize: 12, fontWeight: FontWeight.w700)), const Spacer(),
                DropdownButton<double>(value: playbackSpeed, underline: const SizedBox.shrink(), dropdownColor: Colors.white,
                  items: const <double>[0.5, 0.75, 1.0, 1.25, 1.5, 2.0].map((speed) => DropdownMenuItem(value: speed, child: Text(speed.toString() + 'x'))).toList(),
                  onChanged: (value) { if (value != null) setSpeed(value); }),
              ]),
              SizedBox(width: double.infinity, child: FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: blue, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 14)),
                onPressed: exporting ? null : exportVideo,
                icon: exporting ? const SizedBox(width: 17, height: 17, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.file_upload_rounded),
                label: Text(exporting ? 'Exporting video...' : 'Export video'))),
              Align(alignment: Alignment.centerRight, child: TextButton.icon(onPressed: () async {
                setState(() { trimStart = Duration.zero; trimEnd = current.value.duration; });
                await current.seekTo(Duration.zero);
              }, icon: const Icon(Icons.restart_alt_rounded, size: 17), label: const Text('Reset trim'))),
            ] else const Padding(padding: EdgeInsets.all(12), child: Text('Import a video to unlock the editing timeline and export controls.', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFF5571A8), fontSize: 11))),
          ])),
        const SizedBox(height: 22),
        const Text('QUICK TOOLS', style: TextStyle(color: navy, fontSize: 12, fontWeight: FontWeight.w900, letterSpacing: 1)),
        const SizedBox(height: 10),
        GridView.count(crossAxisCount: 4, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), mainAxisSpacing: 9, crossAxisSpacing: 9, childAspectRatio: .88,
          children: [
            tool(Icons.content_cut_rounded, 'Trim'), tool(Icons.speed_rounded, 'Speed'),
            tool(Icons.music_note_rounded, 'Audio'), tool(Icons.text_fields_rounded, 'Text'),
          ]),
        const SizedBox(height: 18),
        Container(padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: pale, borderRadius: BorderRadius.circular(15)),
          child: const Row(children: [
            Icon(Icons.tips_and_updates_outlined, color: navy, size: 19), SizedBox(width: 9),
            Expanded(child: Text('More tools including layers, transitions, effects and captions will be added in upcoming versions.', style: TextStyle(color: navy, fontSize: 11, height: 1.4))),
          ])),
        const SizedBox(height: 20),
        const Center(child: Text('YAHAYA GRAPHICS  •  DESIGN WITH STYLE', style: TextStyle(color: navy, fontSize: 9, fontWeight: FontWeight.w800, letterSpacing: 1))),
      ])),
    );
  }
}

class ToolTile extends StatelessWidget {
  final IconData icon;
  final String label;

  const ToolTile({super.key, required this.icon, required this.label});

  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(
          color: panel,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: Colors.white.withValues(alpha: .06)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: const Color(0xFF155EEF), size: 25),
            const SizedBox(height: 8),
            Text(label,
                style:
                    const TextStyle(fontWeight: FontWeight.w600, fontSize: 12)),
          ],
        ),
      );
}
