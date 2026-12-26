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

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('YAHAYA',
                style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.4)),
            Text('VIDEO EDITOR',
                style: TextStyle(
                    fontSize: 10,
                    color: orange,
                    letterSpacing: 2.1,
                    fontWeight: FontWeight.bold)),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Game da manhajar',
            onPressed: () => showAboutDialog(
              context: context,
              applicationName: 'YAHAYA VIDEO EDITOR',
              applicationVersion: '0.1.0',
              applicationLegalese: 'Made by YAHAYA GRAPHICS',
            ),
            icon: const Icon(Icons.info_outline),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
          children: [
            const Text('Barka da zuwa!',
                style: TextStyle(fontSize: 25, fontWeight: FontWeight.w800)),
            const SizedBox(height: 5),
            Text('Ƙirƙiri bidiyo cikin sauƙi.',
                style: TextStyle(color: Colors.white.withValues(alpha: .65))),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [navy, Color(0xFF202E4D)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: Colors.white.withValues(alpha: .08)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(children: [
                    Icon(Icons.movie_creation_outlined,
                        color: orange, size: 26),
                    SizedBox(width: 9),
                    Text('Sabon aikin bidiyo',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 17)),
                  ]),
                  const SizedBox(height: 10),
                  Text('Zaɓi bidiyo daga wayarka domin fara gyarawa.',
                      style:
                          TextStyle(color: Colors.white.withValues(alpha: .72))),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF155EEF),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      onPressed: loading ? null : importVideo,
                      icon: const Icon(Icons.add),
                      label: Text(loading ? 'Ana buɗewa...' : 'Zaɓi bidiyo'),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Container(
              height: 225,
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.black,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: Colors.white12),
              ),
              clipBehavior: Clip.antiAlias,
              child: ready
                  ? Stack(
                      alignment: Alignment.center,
                      children: [
                        Center(
                          child: AspectRatio(
                            aspectRatio: current.value.aspectRatio,
                            child: VideoPlayer(current),
                          ),
                        ),
                        IconButton.filled(
                          style: IconButton.styleFrom(
                            backgroundColor: orange,
                            foregroundColor: Colors.black,
                          ),
                          onPressed: togglePlayback,
                          icon: Icon(current.value.isPlaying
                              ? Icons.pause
                              : Icons.play_arrow),
                        ),
                      ],
                    )
                  : const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.video_library_outlined,
                            size: 48, color: const Color(0xFF155EEF)),
                        SizedBox(height: 10),
                        Text('Preview na bidiyo',
                            style: TextStyle(fontWeight: FontWeight.bold)),
                        SizedBox(height: 4),
                        Text('Bidiyon da ka zaɓa zai bayyana a nan',
                            style:
                                TextStyle(color: Colors.white54, fontSize: 12)),
                      ],
                    ),
            ),
            if (ready) ...[
              const SizedBox(height: 14),
              Text(videoName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      color: Colors.white70, fontWeight: FontWeight.w600)),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                    color: Colors.white, borderRadius: BorderRadius.circular(16)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Timeline / Lokacin bidiyo',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    VideoProgressIndicator(
                      current,
                      allowScrubbing: true,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      colors: const VideoProgressColors(
                        playedColor: orange,
                        bufferedColor: Colors.white30,
                        backgroundColor: Colors.white12,
                      ),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(timeLabel(current.value.position),
                            style: const TextStyle(
                                fontSize: 12, color: Colors.white70)),
                        Text(timeLabel(current.value.duration),
                            style: const TextStyle(
                                fontSize: 12, color: Colors.white70)),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: markStart,
                          icon: const Icon(Icons.first_page),
                          label: const Text('Saita Farko'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: markEnd,
                          icon: const Icon(Icons.last_page),
                          label: const Text('Saita Ƙarshe'),
                        ),
                      ),
                    ]),
                    const SizedBox(height: 8),
                    Text(
                      'Zaɓaɓɓen yanki: ${timeLabel(trimStart)} – ${timeLabel(effectiveEnd)}',
                      style: const TextStyle(
                          color: const Color(0xFF155EEF),
                          fontSize: 12,
                          fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 8),
                    Row(children: [
                      const Icon(Icons.speed, color: const Color(0xFF155EEF), size: 19),
                      const SizedBox(width: 8),
                      const Text('Saurin kallo'),
                      const Spacer(),
                      DropdownButton<double>(
                        value: playbackSpeed,
                        dropdownColor: Colors.white,
                        underline: const SizedBox.shrink(),
                        items: const <double>[0.5, 0.75, 1.0, 1.25, 1.5, 2.0]
                            .map((speed) => DropdownMenuItem(
                                  value: speed,
                                  child: Text('${speed}x'),
                                ))
                            .toList(),
                        onChanged: (value) {
                          if (value != null) setSpeed(value);
                        },
                      ),
                    ]),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: orange,
                          foregroundColor: Colors.black,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        onPressed: exporting ? null : exportVideo,
                        icon: exporting
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2, color: Colors.black),
                              )
                            : const Icon(Icons.file_download_outlined),
                        label: Text(exporting
                            ? 'Ana fitar da bidiyo...'
                            : 'Fitar da yankakken bidiyo'),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () async {
                        setState(() {
                          trimStart = Duration.zero;
                          trimEnd = current.value.duration;
                        });
                        await current.seekTo(Duration.zero);
                      },
                      icon: const Icon(Icons.restart_alt),
                      label: const Text('Sake saita yanke'),
                    ),
                  ],
                ),
              ),
            ] else ...[
              const SizedBox(height: 12),
              const Text('Babu bidiyon da aka zaɓa tukuna.',
                  style: TextStyle(color: Colors.white70)),
            ],
            const SizedBox(height: 22),
            const Text('Kayan aikin gyara',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            GridView.count(
              crossAxisCount: 3,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 1.08,
              children: const [
                ToolTile(icon: Icons.content_cut, label: 'Yanke'),
                ToolTile(icon: Icons.music_note, label: 'Sauti'),
                ToolTile(icon: Icons.title, label: 'Rubutu'),
                ToolTile(icon: Icons.filter, label: 'Filters'),
                ToolTile(icon: Icons.speed, label: 'Sauri'),
                ToolTile(icon: Icons.tune, label: 'Launi'),
              ],
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                  color: panel, borderRadius: BorderRadius.circular(16)),
              child: const Row(children: [
                Icon(Icons.info_outline, color: orange),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Zaɓi bidiyo, saita farkon da ƙarshensa, sannan ka fitar da sabon MP4. Ana ƙara sauran kayan aikin gyara a matakai.',
                    style: TextStyle(fontSize: 12, color: Colors.white70),
                  ),
                ),
              ]),
            ),
          ],
        ),
      ),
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
