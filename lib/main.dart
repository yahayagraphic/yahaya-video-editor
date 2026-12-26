import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:just_audio/just_audio.dart';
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

class TimelineClip {
  final Duration start;
  final Duration end;
  const TimelineClip(this.start, this.end);
  Duration get length => end - start;
}

class EditorHome extends StatefulWidget {
  const EditorHome({super.key});

  @override
  State<EditorHome> createState() => _EditorHomeState();
}

class _EditorHomeState extends State<EditorHome> {
  VideoPlayerController? controller;
  final AudioPlayer audioPlayer = AudioPlayer();
  String? audioPath;
  String audioName = 'No audio selected';
  String overlayText = '';
  double overlayFontSize = 28;
  Color overlayTextColor = Colors.white;
  String? sourcePath;
  String videoName = 'Babu bidiyon da aka zaɓa';
  bool loading = false;
  bool exporting = false;
  Duration trimStart = Duration.zero;
  Duration? trimEnd;
  double playbackSpeed = 1;
  final List<TimelineClip> clips = [];
  int selectedClip = 0;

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

  Future<void> importAudio() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.audio,
      allowMultiple: false,
    );
    if (result == null || result.files.single.path == null) return;
    final path = result.files.single.path!;
    try {
      await audioPlayer.setFilePath(path);
      if (!mounted) return;
      setState(() {
        audioPath = path;
        audioName = result.files.single.name;
      });
      showMessage('An saka audio. Danna Play audio domin sauraro.');
    } catch (_) {
      showMessage('An kasa buɗe wannan audio. Gwada wani fayil.');
    }
  }

  Future<void> toggleAudioPreview() async {
    if (audioPath == null) {
      await importAudio();
      return;
    }
    if (audioPlayer.playing) {
      await audioPlayer.pause();
    } else {
      await audioPlayer.seek(Duration.zero);
      await audioPlayer.play();
    }
    if (mounted) setState(() {});
  }

  Future<void> editTextOverlay() async {
    final textController = TextEditingController(text: overlayText);
    final chosen = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Add text to video'),
        content: TextField(
          controller: textController,
          autofocus: true,
          maxLines: 3,
          decoration: const InputDecoration(
            hintText: 'Rubuta taken ko caption...',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, textController.text),
            child: const Text('Apply'),
          ),
        ],
      ),
    );
    textController.dispose();
    if (chosen == null || !mounted) return;
    setState(() => overlayText = chosen.trim());
    showMessage(overlayText.isEmpty
        ? 'An cire rubutun daga preview.'
        : 'An saka rubutu a preview.');
  }

  Future<void> styleTextOverlay() async {
    if (overlayText.isEmpty) {
      await editTextOverlay();
      if (overlayText.isEmpty || !mounted) return;
    }
    const colors = <Color>[
      Colors.white,
      Color(0xFF60A5FA),
      Color(0xFFFFD54F),
      Color(0xFFFF6B6B),
      Color(0xFF86EFAC),
    ];
    final result = await showModalBottomSheet<Map<String, Object>>(
      context: context,
      backgroundColor: const Color(0xFF111A2B),
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Text style', style: TextStyle(
                color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 16),
              Text('Font size: ${overlayFontSize.round()}',
                style: const TextStyle(color: white, fontWeight: FontWeight.w700)),
              Slider(
                value: overlayFontSize.clamp(14, 48),
                min: 14,
                max: 48,
                onChanged: (value) => setSheetState(() => overlayFontSize = value),
              ),
              const SizedBox(height: 8),
              const Text('Text color',
                style: TextStyle(color: white, fontWeight: FontWeight.w700)),
              const SizedBox(height: 10),
              Wrap(
                spacing: 12,
                children: colors.map((color) => GestureDetector(
                  onTap: () => setSheetState(() => overlayTextColor = color),
                  child: Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: overlayTextColor == color ? blueLight : const Color(0xFF9BAAC4),
                        width: overlayTextColor == color ? 3 : 1),
                      ),
                    ),
                  ),
                )).toList(),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.pop(sheetContext, <String, Object>{
                    'size': overlayFontSize,
                    'color': overlayTextColor.value,
                  }),
                  child: const Text('Apply style'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (result == null || !mounted) return;
    setState(() {
      overlayFontSize = (result['size'] as double).clamp(14, 48);
      overlayTextColor = Color(result['color'] as int);
    });
    showMessage('An sabunta salon rubutun.');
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
        clips..clear()..add(TimelineClip(Duration.zero, controller!.value.duration));
        selectedClip = 0;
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

  void selectClip(int index) {
    if (index < 0 || index >= clips.length) return;
    setState(() => selectedClip = index);
    controller?.seekTo(clips[index].start);
  }

  void splitClip() {
    final current = controller;
    if (current == null || clips.isEmpty) return;
    final clip = clips[selectedClip];
    final point = current.value.position;
    if (point <= clip.start + const Duration(milliseconds: 150) ||
        point >= clip.end - const Duration(milliseconds: 150)) {
      showMessage('Ka sa playhead a cikin clip kafin ka yi Split.');
      return;
    }
    setState(() {
      clips.removeAt(selectedClip);
      clips.insert(selectedClip, TimelineClip(point, clip.end));
      clips.insert(selectedClip, TimelineClip(clip.start, point));
      selectedClip++;
    });
    showMessage('An raba clip gida biyu.');
  }

  void deleteClip() {
    if (clips.length <= 1) {
      showMessage('Ba za a iya share clip na ƙarshe ba.');
      return;
    }
    setState(() {
      clips.removeAt(selectedClip);
      selectedClip = selectedClip.clamp(0, clips.length - 1);
    });
    controller?.seekTo(clips[selectedClip].start);
    showMessage('An cire clip daga timeline.');
  }

  void moveClip(int direction) {
    final target = selectedClip + direction;
    if (target < 0 || target >= clips.length) return;
    setState(() {
      final item = clips.removeAt(selectedClip);
      clips.insert(target, item);
      selectedClip = target;
    });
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
    audioPlayer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final current = controller;
    final ready = current != null && current.value.isInitialized;
    const blue = Color(0xFF2563EB);
    const blueLight = Color(0xFF60A5FA);
    const dark = Color(0xFF080D19);
    const panel = Color(0xFF111A2B);
    const panel2 = Color(0xFF18243A);
    const muted = Color(0xFF9BAAC4);
    const white = Color(0xFFF8FAFF);

    Widget action(IconData icon, String label, VoidCallback? onTap) =>
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(
            width: 66,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 43,
                  height: 43,
                  decoration: BoxDecoration(
                    color: panel2,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFF293956)),
                  ),
                  child: Icon(icon, color: white, size: 21),
                ),
                const SizedBox(height: 6),
                Text(label, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: white, fontSize: 10,
                        fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        );

    Future<void> showSpeedOptions() async {
      final chosen = await showModalBottomSheet<double>(
        context: context,
        backgroundColor: panel,
        builder: (sheetContext) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Playback speed', style: TextStyle(
                    color: white, fontSize: 18, fontWeight: FontWeight.w800)),
                const SizedBox(height: 16),
                Wrap(spacing: 10, runSpacing: 10,
                  children: <double>[0.5, 0.75, 1, 1.25, 1.5, 2]
                    .map((v) => ChoiceChip(
                      label: Text('${v}x'),
                      selected: playbackSpeed == v,
                      onSelected: (_) => Navigator.pop(sheetContext, v),
                    )).toList()),
              ]),
          ),
        ),
      );
      if (chosen != null) await setSpeed(chosen);
    }

    return Scaffold(
      backgroundColor: dark,
      appBar: AppBar(
        backgroundColor: dark,
        foregroundColor: white,
        elevation: 0,
        titleSpacing: 16,
        title: Row(children: [
          Container(width: 34, height: 34,
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [blue, blueLight]),
              borderRadius: BorderRadius.circular(10)),
            child: const Icon(Icons.movie_creation_rounded,
                color: Colors.white, size: 20)),
          const SizedBox(width: 10),
          const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('YAHAYA VIDEO EDITOR', style: TextStyle(
                color: white, fontSize: 13, fontWeight: FontWeight.w900,
                letterSpacing: .5)),
            Text('EDITING STUDIO', style: TextStyle(
                color: blueLight, fontSize: 9, fontWeight: FontWeight.w700,
                letterSpacing: 1.5)),
          ]),
        ]),
        actions: [
          IconButton(
            onPressed: () => showAboutDialog(context: context,
              applicationName: 'YAHAYA VIDEO EDITOR',
              applicationVersion: '0.2.0'),
            icon: const Icon(Icons.help_outline_rounded, color: white)),
        ],
      ),
      body: SafeArea(
        child: Column(children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(14, 4, 14, 12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(children: [
                    const Expanded(child: Text('Preview',
                      style: TextStyle(color: white, fontSize: 14,
                          fontWeight: FontWeight.w800))),
                    Text(ready ? 'PROJECT OPEN' : 'NEW PROJECT',
                      style: const TextStyle(color: blueLight, fontSize: 9,
                          fontWeight: FontWeight.w900, letterSpacing: 1)),
                  ]),
                  const SizedBox(height: 10),
                  Container(
                    height: 255,
                    decoration: BoxDecoration(
                      color: const Color(0xFF020617),
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(color: const Color(0xFF263650))),
                    clipBehavior: Clip.antiAlias,
                    child: ready
                      ? Stack(alignment: Alignment.center, children: [
                          Center(child: AspectRatio(
                            aspectRatio: current.value.aspectRatio,
                            child: VideoPlayer(current))),
                          if (overlayText.isNotEmpty)
                            Positioned(
                              left: 16,
                              right: 16,
                              bottom: 22,
                              child: IgnorePointer(
                                child: Center(
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 6),
                                    decoration: BoxDecoration(
                                      color: Colors.black45,
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      overlayText,
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        color: overlayTextColor,
                                        fontSize: overlayFontSize,
                                        fontWeight: FontWeight.w800,
                                        shadows: const [
                                          Shadow(
                                            color: Colors.black,
                                            blurRadius: 5,
                                            offset: Offset(1, 2),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          Positioned(top: 10, left: 10,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 9, vertical: 5),
                              decoration: BoxDecoration(
                                color: Colors.black54,
                                borderRadius: BorderRadius.circular(6)),
                              child: const Text('PREVIEW',
                                style: TextStyle(color: white, fontSize: 9,
                                    fontWeight: FontWeight.w800)))),
                          IconButton.filled(
                            onPressed: togglePlayback,
                            style: IconButton.styleFrom(
                              backgroundColor: blue, foregroundColor: white,
                              fixedSize: const Size(54, 54)),
                            icon: Icon(current.value.isPlaying
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded, size: 30)),
                        ])
                      : Center(child: Column(
                          mainAxisSize: MainAxisSize.min, children: [
                            const Icon(Icons.video_library_outlined,
                                color: muted, size: 42),
                            const SizedBox(height: 10),
                            const Text('Your video preview',
                              style: TextStyle(color: white,
                                  fontWeight: FontWeight.w700)),
                            const SizedBox(height: 12),
                            FilledButton.icon(
                              onPressed: loading ? null : importVideo,
                              icon: const Icon(Icons.add),
                              label: Text(loading ? 'Opening...' : 'Import video'),
                              style: FilledButton.styleFrom(
                                backgroundColor: blue, foregroundColor: white)),
                          ])),
                  ),
                  if (ready) ...[
                    const SizedBox(height: 9),
                    Row(children: [
                      Expanded(child: Text(videoName,
                        maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: white, fontSize: 11,
                            fontWeight: FontWeight.w700))),
                      Text('${timeLabel(current.value.position)} / '
                          '${timeLabel(current.value.duration)}',
                        style: const TextStyle(color: blueLight,
                            fontSize: 10, fontWeight: FontWeight.w700)),
                    ]),
                    VideoProgressIndicator(current, allowScrubbing: true,
                      padding: const EdgeInsets.symmetric(vertical: 9),
                      colors: const VideoProgressColors(
                        playedColor: blue, bufferedColor: Color(0xFF526784),
                        backgroundColor: Color(0xFF25344D))),
                    const SizedBox(height: 7),
                    Row(children: [
                      Text(timeLabel(trimStart),
                        style: const TextStyle(color: blueLight,
                            fontSize: 10, fontWeight: FontWeight.w700)),
                      const Spacer(),
                      Text(timeLabel(effectiveEnd),
                        style: const TextStyle(color: blueLight,
                            fontSize: 10, fontWeight: FontWeight.w700)),
                    ]),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: panel, borderRadius: BorderRadius.circular(13),
                        border: Border.all(color: const Color(0xFF263650))),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(children: [
                            const Icon(Icons.tune_rounded,
                                color: blueLight, size: 17),
                            const SizedBox(width: 7),
                            const Text('TIMELINE',
                              style: TextStyle(color: white, fontSize: 11,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 1)),
                            const Spacer(),
                            Text(timeLabel(current.value.duration),
                              style: const TextStyle(color: muted,
                                  fontSize: 10)),
                          ]),
                          const SizedBox(height: 12),
                          SizedBox(height: 24,
                            child: Row(children: List.generate(9, (i) =>
                              Expanded(child: Text(
                                '${(current.value.duration.inSeconds * i / 8).round()}s',
                                textAlign: TextAlign.center,
                                style: const TextStyle(color: muted,
                                    fontSize: 8)))))),
                          const SizedBox(height: 5),
                          Row(children: [
                            const SizedBox(width: 48,
                              child: Icon(Icons.movie_outlined,
                                  color: blueLight, size: 18)),
                            Expanded(child: SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(children: List.generate(clips.length,
                                (i) => GestureDetector(
                                  onTap: () => selectClip(i),
                                  child: Container(
                                    width: 94, height: 48,
                                    margin: const EdgeInsets.only(right: 5),
                                    padding: const EdgeInsets.all(5),
                                    decoration: BoxDecoration(
                                      color: i == selectedClip
                                        ? const Color(0xFF1D4ED8)
                                        : const Color(0xFF253650),
                                      borderRadius: BorderRadius.circular(7),
                                      border: Border.all(
                                        color: i == selectedClip
                                          ? blueLight
                                          : const Color(0xFF526784),
                                        width: i == selectedClip ? 2 : 1)),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Text('CLIP ${i + 1}',
                                          style: const TextStyle(color: white,
                                            fontSize: 9, fontWeight: FontWeight.w900)),
                                        Text(timeLabel(clips[i].length),
                                          style: const TextStyle(color: white,
                                            fontSize: 8)),
                                      ],
                                    ),
                                  ),
                                )),
                              ),
                            )),
                          ]),
                          const SizedBox(height: 9),
                          Wrap(spacing: 7, runSpacing: 7, children: [
                            OutlinedButton.icon(onPressed: splitClip,
                              icon: const Icon(Icons.content_cut, size: 15),
                              label: const Text('Split')),
                            OutlinedButton.icon(onPressed: deleteClip,
                              icon: const Icon(Icons.delete_outline, size: 15),
                              label: const Text('Delete')),
                            OutlinedButton.icon(onPressed: () => moveClip(-1),
                              icon: const Icon(Icons.arrow_back, size: 15),
                              label: const Text('Move left')),
                            OutlinedButton.icon(onPressed: () => moveClip(1),
                              icon: const Icon(Icons.arrow_forward, size: 15),
                              label: const Text('Move right')),
                          ]),
                          Text('Selected: Clip ${selectedClip + 1} of ${clips.length}',
                            style: const TextStyle(color: blueLight,
                              fontSize: 10, fontWeight: FontWeight.w700)),
                          const SizedBox(height: 7),
                          Row(children: [
                            const SizedBox(width: 48,
                              child: Icon(Icons.music_note_rounded,
                                  color: blueLight, size: 17)),
                            Expanded(child: Container(
                              height: 34,
                              padding: const EdgeInsets.symmetric(horizontal: 9),
                              decoration: BoxDecoration(
                                color: panel2,
                                borderRadius: BorderRadius.circular(6)),
                              child: Row(children: [
                                Expanded(child: Text(audioName,
                                  maxLines: 1, overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(color: white,
                                    fontSize: 9, fontWeight: FontWeight.w600))),
                                IconButton(
                                  onPressed: toggleAudioPreview,
                                  visualDensity: VisualDensity.compact,
                                  iconSize: 17,
                                  color: blueLight,
                                  icon: Icon(audioPlayer.playing
                                    ? Icons.pause_circle
                                    : Icons.play_circle)),
                                IconButton(
                                  onPressed: importAudio,
                                  visualDensity: VisualDensity.compact,
                                  iconSize: 17,
                                  color: blueLight,
                                  icon: const Icon(Icons.add_circle_outline)),
                              ]),
                            )),
                          ]),
                          const SizedBox(height: 6),
                          InkWell(
                            onTap: editTextOverlay,
                            borderRadius: BorderRadius.circular(7),
                            child: _trackRow(
                              Icons.text_fields_rounded,
                              'Text track',
                              overlayText.isEmpty ? 'Tap to add title or caption' : overlayText,
                              muted,
                              panel2,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(children: [
                            Expanded(child: OutlinedButton(
                              onPressed: markStart,
                              style: OutlinedButton.styleFrom(
                                foregroundColor: white,
                                side: const BorderSide(color: blueLight)),
                              child: const Text('Set start'))),
                            const SizedBox(width: 8),
                            Expanded(child: OutlinedButton(
                              onPressed: markEnd,
                              style: OutlinedButton.styleFrom(
                                foregroundColor: white,
                                side: const BorderSide(color: blueLight)),
                              child: const Text('Set end'))),
                          ]),
                        ]),
                    ),
                  ],
                  const SizedBox(height: 14),
                  Row(children: [
                    const Expanded(child: Text('EDITING TOOLS',
                      style: TextStyle(color: white, fontSize: 11,
                          fontWeight: FontWeight.w900, letterSpacing: 1))),
                    TextButton.icon(
                      onPressed: loading ? null : importVideo,
                      icon: const Icon(Icons.add, size: 17),
                      label: const Text('Import'),
                      style: TextButton.styleFrom(foregroundColor: blueLight)),
                  ]),
                  const SizedBox(height: 5),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(children: [
                      action(Icons.content_cut_rounded, 'Trim',
                          ready ? markStart : null),
                      const SizedBox(width: 8),
                      action(Icons.speed_rounded, 'Speed',
                          ready ? showSpeedOptions : null),
                      const SizedBox(width: 8),
                      action(Icons.music_note_rounded, 'Audio', importAudio),
                      const SizedBox(width: 8),
                      action(Icons.text_fields_rounded, 'Text',
                          editTextOverlay),
                      const SizedBox(width: 8),
                      action(Icons.format_size_rounded, 'Style',
                          styleTextOverlay),
                      const SizedBox(width: 8),
                      action(Icons.auto_awesome_rounded, 'Effects',
                          () => showMessage('Effects za su zo a mataki na gaba.')),
                      const SizedBox(width: 8),
                      action(Icons.layers_rounded, 'Layers',
                          () => showMessage('Multi-layer editing yana kan ginawa.')),
                    ]),
                  ),
                ]),
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
            decoration: const BoxDecoration(
              color: panel,
              border: Border(top: BorderSide(color: Color(0xFF263650)))),
            child: Row(children: [
              Expanded(child: OutlinedButton.icon(
                onPressed: ready ? () async {
                  setState(() {
                    trimStart = Duration.zero;
                    trimEnd = current.value.duration;
                    clips..clear()..add(TimelineClip(Duration.zero, current.value.duration));
                    selectedClip = 0;
                    playbackSpeed = 1;
                  });
                  await current.seekTo(Duration.zero);
                  await current.setPlaybackSpeed(1);
                } : importVideo,
                icon: Icon(ready ? Icons.refresh_rounded : Icons.video_library),
                label: Text(ready ? 'Reset' : 'New project'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: white,
                  side: const BorderSide(color: Color(0xFF526784)),
                  padding: const EdgeInsets.symmetric(vertical: 13)))),
              const SizedBox(width: 10),
              Expanded(child: FilledButton.icon(
                onPressed: ready && !exporting ? exportVideo : null,
                icon: exporting
                  ? const SizedBox(width: 16, height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2,
                          color: white))
                  : const Icon(Icons.file_upload_outlined),
                label: Text(exporting ? 'Exporting...' : 'Export'),
                style: FilledButton.styleFrom(
                  backgroundColor: blue, foregroundColor: white,
                  padding: const EdgeInsets.symmetric(vertical: 13)))),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _trackRow(IconData icon, String title, String hint,
      Color muted, Color panel2) => Row(children: [
        SizedBox(width: 48, child: Icon(icon, color: muted, size: 17)),
        Expanded(child: Container(
          height: 31,
          padding: const EdgeInsets.symmetric(horizontal: 9),
          decoration: BoxDecoration(
            color: panel2, borderRadius: BorderRadius.circular(6)),
          alignment: Alignment.centerLeft,
          child: Text(hint, maxLines: 1, overflow: TextOverflow.ellipsis,
            style: TextStyle(color: muted, fontSize: 9)))),
      ]);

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
