import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:just_audio/just_audio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:video_player/video_player.dart';

void main() => runApp(const YahayaVideoEditorApp());

const navy = Color(0xFF123B9A);
const orange = Color(0xFF2563EB);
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
  int tab = 0;
  static const blue = Color(0xFF2563EB);
  static const ink = Color(0xFF101828);

  void openEditor() => Navigator.push(context,
    MaterialPageRoute(builder: (_) => const EditorWorkspace()));

  void comingSoon(String name) => ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text('$name zai zo a mataki na gaba.')));

  Widget tile(IconData icon, String name, {bool active = false}) =>
    InkWell(
      onTap: active ? openEditor : () => comingSoon(name),
      borderRadius: BorderRadius.circular(17),
      child: Container(
        decoration: BoxDecoration(color: Colors.white,
          borderRadius: BorderRadius.circular(17),
          border: Border.all(color: const Color(0xFFE4EAF5))),
        padding: const EdgeInsets.all(9),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Container(width: 47, height: 47,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF1746B8), Color(0xFF60A5FA)]),
              borderRadius: BorderRadius.circular(15)),
            child: Icon(icon, color: Colors.white, size: 24)),
          const SizedBox(height: 9),
          Text(name, textAlign: TextAlign.center,
            style: const TextStyle(color: ink, fontSize: 11,
              fontWeight: FontWeight.w700)),
          if (!active) const Text('Coming soon',
            style: TextStyle(color: Color(0xFF8793A8), fontSize: 9)),
        ]),
      ),
    );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F8FF),
      body: SafeArea(child: tab == 0 ? _home() : _other()),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (v) => setState(() => tab = v),
        backgroundColor: Colors.white,
        indicatorColor: const Color(0xFFDCE9FF),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.edit_rounded), label: 'Edit'),
          NavigationDestination(icon: Icon(Icons.dashboard_rounded), label: 'Templates'),
          NavigationDestination(icon: Icon(Icons.auto_awesome_rounded), label: 'AI Lab'),
          NavigationDestination(icon: Icon(Icons.folder_rounded), label: 'Library'),
          NavigationDestination(icon: Icon(Icons.person_rounded), label: 'Me'),
        ],
      ),
    );
  }

  Widget _home() => CustomScrollView(slivers: [
    SliverToBoxAdapter(child: Padding(
      padding: const EdgeInsets.fromLTRB(19, 17, 19, 12),
      child: Row(children: [
        Container(width: 43, height: 43,
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [Color(0xFF1746B8), Color(0xFF60A5FA)]),
            borderRadius: BorderRadius.circular(14)),
          child: const Icon(Icons.movie_creation_rounded, color: Colors.white)),
        const SizedBox(width: 10),
        const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('YAHAYA VIDEO EDITOR', style: TextStyle(
              color: ink, fontSize: 14, fontWeight: FontWeight.w900)),
            Text('Create. Edit. Share.', style: TextStyle(
              color: Color(0xFF78869D), fontSize: 11)),
          ])),
        IconButton(onPressed: () => comingSoon('Search'),
          icon: const Icon(Icons.search_rounded, color: ink)),
      ]),
    )),
    SliverToBoxAdapter(child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 17),
      child: Container(height: 166, padding: const EdgeInsets.all(19),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF123B9A), Color(0xFF2563EB), Color(0xFF60A5FA)],
            begin: Alignment.topLeft, end: Alignment.bottomRight),
          borderRadius: BorderRadius.circular(23)),
        child: Stack(children: [
          const Positioned(right: 0, top: 4,
            child: Icon(Icons.movie_filter_rounded,
              size: 105, color: Color(0x44FFFFFF))),
          Column(crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center, children: [
            const Text('YOUR CREATIVE STUDIO', style: TextStyle(
              color: Color(0xFFDCEAFF), fontSize: 10,
              fontWeight: FontWeight.w900, letterSpacing: 1.2)),
            const SizedBox(height: 7),
            const Text('Bring your ideas\nto life.', style: TextStyle(
              color: Colors.white, fontSize: 23, height: 1.05,
              fontWeight: FontWeight.w900)),
            const SizedBox(height: 11),
            FilledButton.icon(onPressed: openEditor,
              style: FilledButton.styleFrom(
                backgroundColor: Colors.white, foregroundColor: blue),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('New video')),
          ]),
        ])),
    )),
    SliverToBoxAdapter(child: Padding(
      padding: const EdgeInsets.fromLTRB(19, 22, 19, 12),
      child: Row(children: [
        const Expanded(child: Text('Start creating', style: TextStyle(
          color: ink, fontSize: 17, fontWeight: FontWeight.w900))),
        TextButton(onPressed: openEditor, child: const Text('Open editor')),
      ]),
    )),
    SliverPadding(padding: const EdgeInsets.symmetric(horizontal: 17),
      sliver: SliverGrid.count(crossAxisCount: 3,
        crossAxisSpacing: 10, mainAxisSpacing: 10, childAspectRatio: .91,
        children: [
          tile(Icons.video_library_rounded, 'New video', active: true),
          tile(Icons.photo_outlined, 'Edit photo'),
          tile(Icons.auto_awesome_rounded, 'AI generator'),
          tile(Icons.closed_caption_rounded, 'Auto captions'),
          tile(Icons.content_cut_rounded, 'AI clipper'),
          tile(Icons.face_retouching_natural_rounded, 'Retouch'),
          tile(Icons.image_search_rounded, 'Photo tools'),
          tile(Icons.mic_rounded, 'Record voice'),
          tile(Icons.tune_rounded, 'Auto enhance'),
          tile(Icons.style_rounded, 'Cover maker'),
          tile(Icons.layers_rounded, 'Remove background'),
          tile(Icons.cloud_outlined, 'Cloud space'),
        ])),
    SliverToBoxAdapter(child: Padding(
      padding: const EdgeInsets.fromLTRB(19, 23, 19, 28),
      child: Container(padding: const EdgeInsets.all(17),
        decoration: BoxDecoration(color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE4EAF5))),
        child: const Row(children: [
          Icon(Icons.video_collection_outlined, color: blue, size: 27),
          SizedBox(width: 11),
          Expanded(child: Text('Recent projects will appear here.',
            style: TextStyle(color: Color(0xFF78869D), fontSize: 12))),
        ])),
    )),
  ]);

  Widget _other() {
    final blue = const Color(0xFF2563EB);
    final ink = const Color(0xFF101828);
    final muted = const Color(0xFF78869D);
    final headings = ['Templates', 'AI Lab', 'Library', 'My account'];
    final descriptions = [
      'Choose a starting point for your next video.',
      'Creative tools planned for the editing studio.',
      'Your exported videos and saved projects.',
      'About this app and its creator.',
    ];

    Widget sectionCard(IconData icon, String title, String subtitle,
        {VoidCallback? onTap, String tag = 'PLANNED'}) =>
      InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE4EAF5)),
          ),
          child: Row(children: [
            Container(width: 44, height: 44,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF1746B8), Color(0xFF60A5FA)]),
                borderRadius: BorderRadius.circular(13)),
              child: Icon(icon, color: Colors.white, size: 22)),
            const SizedBox(width: 12),
            Expanded(child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(
                  color: ink, fontSize: 13, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text(subtitle, style: TextStyle(
                  color: muted, fontSize: 10)),
              ],
            )),
            Text(tag, style: TextStyle(
              color: blue, fontSize: 8, fontWeight: FontWeight.w900)),
          ]),
        ),
      );

    List<Widget> content;
    if (tab == 1) {
      content = [
        sectionCard(Icons.add_circle_outline, 'Start from blank',
          'Open the editor and import your own video.',
          onTap: openEditor, tag: 'AVAILABLE'),
        sectionCard(Icons.smartphone_rounded, 'Vertical video 9:16',
          'A starting format for Reels, Shorts and Status.',
          onTap: openEditor, tag: 'BASIC'),
        sectionCard(Icons.tv_rounded, 'Landscape video 16:9',
          'A starting format for standard YouTube videos.',
          onTap: openEditor, tag: 'BASIC'),
        sectionCard(Icons.crop_square_rounded, 'Square video 1:1',
          'A starting format for square social posts.',
          onTap: openEditor, tag: 'BASIC'),
        const SizedBox(height: 8),
        const Text('Note: These are quick-start choices. Ready-made visual templates and automatic aspect-ratio presets are still being developed.',
          style: TextStyle(color: Color(0xFF78869D), fontSize: 11)),
      ];
    } else if (tab == 2) {
      content = [
        sectionCard(Icons.closed_caption_rounded, 'Auto captions',
          'Generate subtitles from spoken audio.'),
        sectionCard(Icons.auto_awesome_rounded, 'AI video tools',
          'Smart editing and enhancement tools.'),
        sectionCard(Icons.record_voice_over_rounded, 'AI voice',
          'Create voiceovers from text.'),
        sectionCard(Icons.person_remove_alt_1_rounded, 'Background removal',
          'Separate a subject from its background.'),
        const SizedBox(height: 8),
        const Text('AI features are not active yet. The first version is being built around free, on-device editing wherever practical; online AI services may need hosting or usage costs.',
          style: TextStyle(color: Color(0xFF78869D), fontSize: 11)),
      ];
    } else if (tab == 3) {
      content = [
        sectionCard(Icons.video_file_rounded, 'Open a video to edit',
          'Choose a video from your phone and start a project.',
          onTap: openEditor, tag: 'AVAILABLE'),
        sectionCard(Icons.folder_open_rounded, 'Saved projects',
          'Project saving and automatic recent-project history are being developed.'),
        sectionCard(Icons.file_download_done_rounded, 'Exports',
          'Exported videos are currently saved inside the app storage.'),
        const SizedBox(height: 8),
        const Text('The Library will become a central place for projects, imported media and exported videos.',
          style: TextStyle(color: Color(0xFF78869D), fontSize: 11)),
      ];
    } else {
      content = [
        sectionCard(Icons.info_outline_rounded, 'About YAHAYA VIDEO EDITOR',
          'Version 0.3 • Made by YAHAYA GRAPHICS.', tag: 'APP'),
        sectionCard(Icons.palette_outlined, 'Appearance',
          'Blue gradient and white visual identity.', tag: 'ACTIVE'),
        sectionCard(Icons.admin_panel_settings_outlined, 'Admin dashboard',
          'A secure owner dashboard will be added after account and server setup.'),
        const SizedBox(height: 8),
        const Text('The app is being developed as a free basic editor. Admin controls will not expose private user media or account data.',
          style: TextStyle(color: Color(0xFF78869D), fontSize: 11)),
      ];
    }

    return CustomScrollView(slivers: [
      SliverToBoxAdapter(child: Padding(
        padding: const EdgeInsets.fromLTRB(19, 22, 19, 18),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(headings[tab - 1], style: TextStyle(
            color: ink, fontSize: 23, fontWeight: FontWeight.w900)),
          const SizedBox(height: 6),
          Text(descriptions[tab - 1], style: TextStyle(
            color: muted, fontSize: 12)),
        ]),
      )),
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(17, 0, 17, 26),
        sliver: SliverList(delegate: SliverChildListDelegate(
          content.map((item) => Padding(
            padding: const EdgeInsets.only(bottom: 11),
            child: item,
          )).toList(),
        )),
      ),
    ]);
  }
}

class TimelineClip {
  final Duration start;
  final Duration end;
  const TimelineClip(this.start, this.end);
  Duration get length => end - start;
}

class EditorWorkspace extends StatefulWidget {
  const EditorWorkspace({super.key});

  @override
  State<EditorWorkspace> createState() => _EditorWorkspaceState();
}

class _EditorWorkspaceState extends State<EditorWorkspace> {
  VideoPlayerController? controller;
  final AudioPlayer audioPlayer = AudioPlayer();
  String? audioPath;
  String audioName = 'No audio selected';
  String overlayText = '';
  String? overlayImagePath;
  String? overlayGraphic;
  String overlayGraphicType = 'sticker';
  Offset overlayPosition = const Offset(0.68, 0.12);
  double overlayScale = 1.0;
  double gestureStartScale = 1.0;
  double selectedAspectRatio = 0;
  String selectedAspectName = 'Original';
  double overlayFontSize = 28;
  Color overlayTextColor = Colors.white;
  String? sourcePath;
  String videoName = 'Babu bidiyon da aka zaɓa';
  bool loading = false;
  bool exporting = false;
  String exportQuality = 'hd';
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

    double draftSize = overlayFontSize;
    Color draftColor = overlayTextColor;
    const choices = <Color>[
      Colors.white,
      Color(0xFF60A5FA),
      Color(0xFFFFD54F),
      Color(0xFFFF6B6B),
      Color(0xFF86EFAC),
    ];

    await showModalBottomSheet<void>(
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
              Text('Font size: ${draftSize.round()}',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
              Slider(
                value: draftSize.clamp(14.0, 48.0),
                min: 14,
                max: 48,
                onChanged: (value) => setSheetState(() => draftSize = value),
              ),
              const SizedBox(height: 8),
              const Text('Text color',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
              const SizedBox(height: 10),
              Wrap(
                spacing: 12,
                children: choices.map((color) => GestureDetector(
                  onTap: () => setSheetState(() => draftColor = color),
                  child: Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: draftColor == color
                            ? const Color(0xFF60A5FA)
                            : const Color(0xFF9BAAC4),
                        width: draftColor == color ? 3 : 1,
                      ),
                    ),
                  ),
                )).toList(),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () {
                    setState(() {
                      overlayFontSize = draftSize;
                      overlayTextColor = draftColor;
                    });
                    Navigator.pop(sheetContext);
                    showMessage('An sabunta salon rubutun.');
                  },
                  child: const Text('Apply style'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> addOverlayImage() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.image, allowMultiple: false);
    if (result == null || result.files.single.path == null) return;
    setState(() {
      overlayImagePath = result.files.single.path!;
      overlayGraphic = null;
      overlayPosition = const Offset(0.68, 0.12);
      overlayScale = 1.0;
    });
    showMessage('An saka hoton a preview. Za a ƙara haɗa shi cikin export a mataki na gaba.');
  }

  Future<void> chooseGraphic(String type) async {
    final options = type == 'sticker'
      ? <String>['❤️','🔥','⭐','😂','👏','🎉','💯','✨','🌟','👍','😍','🎯']
      : type == 'shape'
        ? <String>['circle','square','star','arrow','heart']
        : <String>['Instagram','Facebook','TikTok','YouTube','WhatsApp','X'];
    final chosen = await showModalBottomSheet<String>(
      context: context, backgroundColor: const Color(0xFF111A2B),
      builder: (sheet) => SafeArea(child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(type == 'sticker' ? 'Choose sticker'
              : type == 'shape' ? 'Choose shape' : 'Social media icon',
              style: const TextStyle(color: Colors.white, fontSize: 18,
                fontWeight: FontWeight.w800)),
            const SizedBox(height: 14),
            Wrap(spacing: 10, runSpacing: 10, children: options.map((item) =>
              InkWell(onTap: () => Navigator.pop(sheet, item),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
                  decoration: BoxDecoration(color: const Color(0xFF1C2B45),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFF405575))),
                  child: Text(item, style: const TextStyle(color: Colors.white,
                    fontSize: 17, fontWeight: FontWeight.w700)),
                ))).toList()),
          ]),
      )),
    );
    if (chosen == null || !mounted) return;
    setState(() {
      overlayGraphic = chosen;
      overlayGraphicType = type;
      overlayImagePath = null;
      overlayPosition = const Offset(0.68, 0.12);
      overlayScale = 1.0;
    });
    showMessage('An saka $chosen a preview. Za a haɗa graphic cikin export a mataki na gaba.');
  }

  Future<void> chooseAspectRatio() async {
    const presets = <String, double>{
      'Original': 0, '9:16 Reels / TikTok / Status': 9/16,
      '16:9 YouTube': 16/9, '1:1 Square': 1,
      '4:5 Instagram portrait': 4/5, '5:4 Landscape': 5/4,
      '4:3 Classic': 4/3, '3:4 Portrait': 3/4,
      '2:3 Poster': 2/3, '3:2 Photo': 3/2, '21:9 Cinema': 21/9,
    };
    final chosen = await showModalBottomSheet<String>(
      context: context, backgroundColor: const Color(0xFF111A2B),
      builder: (sheet) => SafeArea(child: ListView(
        shrinkWrap: true, padding: const EdgeInsets.all(16),
        children: [
          const Text('Video size / aspect ratio',
            style: TextStyle(color: Colors.white, fontSize: 18,
              fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          ...presets.entries.map((entry) => ListTile(
            dense: true, title: Text(entry.key,
              style: const TextStyle(color: Colors.white)),
            trailing: selectedAspectName == entry.key
              ? const Icon(Icons.check_circle, color: Color(0xFF60A5FA)) : null,
            onTap: () => Navigator.pop(sheet, entry.key),
          )),
        ],
      )),
    );
    if (chosen == null || !mounted) return;
    setState(() {
      selectedAspectName = chosen;
      selectedAspectRatio = presets[chosen]!;
    });
    showMessage('An zaɓi $chosen. Wannan zaɓin yana canza preview; fitar da crop ɗin yana cikin mataki na gaba.');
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
      final exportClips = clips
          .map((clip) => {
                'startMs': clip.start.inMilliseconds,
                'endMs': clip.end.inMilliseconds,
              })
          .toList();
      final savedPath = await exportChannel.invokeMethod<String>(
        'exportTrimmedVideo',
        {
          'inputPath': path,
          'outputPath': output.path,
          'clips': exportClips,
          'quality': exportQuality,
          'overlayImagePath': overlayImagePath,
          'overlayGraphic': overlayGraphic,
          'overlayGraphicType': overlayGraphicType,
          'overlayX': overlayPosition.dx,
          'overlayY': overlayPosition.dy,
          'overlayScale': overlayScale,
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
        automaticallyImplyLeading: false,
        titleSpacing: 4,
        leading: IconButton(
          onPressed: () => Navigator.maybePop(context),
          icon: const Icon(Icons.close_rounded, color: white, size: 27)),
        title: const Icon(Icons.search_rounded, color: white, size: 25),
        actions: [
          PopupMenuButton<String>(
            initialValue: exportQuality,
            color: panel,
            tooltip: 'Export resolution',
            onSelected: (value) => setState(() => exportQuality = value),
            itemBuilder: (context) => const [
              PopupMenuItem(value: 'sd', child: Text('SD  •  480p')),
              PopupMenuItem(value: 'hd', child: Text('HD  •  720p')),
              PopupMenuItem(value: 'fhd', child: Text('Full HD  •  1080p')),
              PopupMenuItem(value: 'high', child: Text('High Quality  •  Original')),
            ],
            child: Container(
              margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 5),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: panel2, borderRadius: BorderRadius.circular(9)),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Text(exportQuality == 'sd' ? 'SD'
                  : exportQuality == 'fhd' ? 'FHD'
                  : exportQuality == 'high' ? 'HQ' : 'HD',
                  style: const TextStyle(color: white, fontWeight: FontWeight.w800,
                    fontSize: 12)),
                const Icon(Icons.arrow_drop_down_rounded, color: white, size: 18),
              ]),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 8, left: 3),
            child: FilledButton(
              onPressed: ready && !exporting ? exportVideo : null,
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF08C7D8),
                foregroundColor: const Color(0xFF06111F),
                padding: const EdgeInsets.symmetric(horizontal: 15),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
              child: Text(exporting ? 'Exporting' : 'Export',
                style: const TextStyle(fontWeight: FontWeight.w800)),
            ),
          ),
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
                    TextButton.icon(
                      onPressed: chooseAspectRatio,
                      icon: const Icon(Icons.aspect_ratio_rounded, size: 16),
                      label: Text(selectedAspectName == 'Original'
                        ? 'Size' : selectedAspectName.split(' ').first),
                      style: TextButton.styleFrom(foregroundColor: blueLight,
                        padding: const EdgeInsets.symmetric(horizontal: 7)),
                    ),
                    Text(ready ? 'PROJECT OPEN' : 'NEW PROJECT',
                      style: const TextStyle(color: blueLight, fontSize: 9,
                          fontWeight: FontWeight.w900, letterSpacing: 1)),
                  ]),
                  const SizedBox(height: 10),
                  Container(
                    height: 285,
                    decoration: BoxDecoration(
                      color: const Color(0xFF020617),
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(color: const Color(0xFF263650))),
                    clipBehavior: Clip.antiAlias,
                    child: ready
                      ? LayoutBuilder(builder: (context, previewConstraints) {
                          final previewWidth = previewConstraints.maxWidth;
                          final previewHeight = previewConstraints.maxHeight;
                          return Stack(alignment: Alignment.center, children: [
                          Center(child: AspectRatio(
                            aspectRatio: selectedAspectRatio == 0
                              ? current.value.aspectRatio : selectedAspectRatio,
                            child: FittedBox(
                              fit: BoxFit.cover,
                              child: SizedBox(
                                width: current.value.size.width,
                                height: current.value.size.height,
                                child: VideoPlayer(current),
                              ),
                            ),
                          )),
                          if (overlayImagePath != null || overlayGraphic != null)
                            Positioned(
                              left: (overlayPosition.dx * previewWidth).clamp(0.0, previewWidth - 72),
                              top: (overlayPosition.dy * previewHeight).clamp(0.0, previewHeight - 72),
                              child: GestureDetector(
                                onScaleStart: (_) => gestureStartScale = overlayScale,
                                onScaleUpdate: (details) {
                                  setState(() {
                                    overlayPosition = Offset(
                                      (overlayPosition.dx + details.focalPointDelta.dx / previewWidth).clamp(0.0, 0.88),
                                      (overlayPosition.dy + details.focalPointDelta.dy / previewHeight).clamp(0.0, 0.88),
                                    );
                                    overlayScale = (gestureStartScale * details.scale).clamp(0.35, 3.0);
                                  });
                                },
                                child: Transform.scale(
                                  scale: overlayScale,
                                  child: Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: BoxDecoration(
                                      border: Border.all(color: const Color(0xFF60A5FA), width: 1),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: overlayImagePath != null
                                      ? Image.file(File(overlayImagePath!),
                                          width: 76, height: 76, fit: BoxFit.contain)
                                      : overlayGraphicType == 'shape'
                                        ? Icon(
                                            overlayGraphic == 'circle' ? Icons.circle
                                              : overlayGraphic == 'square' ? Icons.square
                                              : overlayGraphic == 'star' ? Icons.star
                                              : overlayGraphic == 'arrow' ? Icons.arrow_forward
                                              : Icons.favorite,
                                            size: 56, color: const Color(0xFF60A5FA))
                                        : Container(
                                            padding: const EdgeInsets.all(8),
                                            decoration: BoxDecoration(
                                              color: Colors.black45,
                                              borderRadius: BorderRadius.circular(12)),
                                            child: Text(overlayGraphic!,
                                              style: const TextStyle(fontSize: 38,
                                                color: Colors.white))),
                                  ),
                                ),
                              ),
                            ),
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
                        ]);
                        })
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
                      width: double.infinity,
                      padding: const EdgeInsets.fromLTRB(10, 12, 10, 12),
                      decoration: BoxDecoration(
                        color: panel,
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(color: const Color(0xFF263650))),
                      child: LayoutBuilder(builder: (context, timelineBox) {
                        final viewportWidth = timelineBox.maxWidth - 42;
                        final durationMs = current.value.duration.inMilliseconds
                            .clamp(1, 86400000);
                        final calculatedWidth = durationMs / 1000 * 34.0;
                        final timelineWidth = calculatedWidth < viewportWidth
                            ? viewportWidth : calculatedWidth;
                        final playheadX = (current.value.position.inMilliseconds /
                            durationMs * timelineWidth).clamp(0.0, timelineWidth);
                        final tickCount = (current.value.duration.inSeconds / 4)
                            .ceil().clamp(1, 80);
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(children: [
                              const Text('TIMELINE',
                                style: TextStyle(color: white, fontSize: 11,
                                  fontWeight: FontWeight.w900, letterSpacing: 1)),
                              const Spacer(),
                              Text(timeLabel(current.value.position) + ' / ' +
                                  timeLabel(current.value.duration),
                                style: const TextStyle(color: blueLight,
                                  fontSize: 10, fontWeight: FontWeight.w700)),
                            ]),
                            const SizedBox(height: 10),
                            SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: SizedBox(
                                width: timelineWidth,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    SizedBox(height: 22,
                                      child: Stack(children: [
                                        for (int i = 0; i <= tickCount; i++)
                                          Positioned(
                                            left: i / tickCount * (timelineWidth - 25),
                                            top: 0,
                                            child: Text(
                                              timeLabel(Duration(
                                                milliseconds: (durationMs * i /
                                                  tickCount).round())),
                                              style: const TextStyle(
                                                color: muted, fontSize: 8)),
                                          ),
                                      ]),
                                    ),
                                    Stack(children: [
                                      Column(children: [
                                        SizedBox(height: 62,
                                          child: Row(children: [
                                            for (int i = 0; i < clips.length; i++)
                                              GestureDetector(
                                                onTap: () => selectClip(i),
                                                child: Container(
                                                  width: (clips[i].length.inMilliseconds /
                                                    1000 * 34.0).clamp(74.0, timelineWidth),
                                                  margin: const EdgeInsets.only(right: 2),
                                                  decoration: BoxDecoration(
                                                    color: i == selectedClip
                                                      ? const Color(0xFF2459C7)
                                                      : const Color(0xFF263956),
                                                    border: Border.all(
                                                      color: i == selectedClip
                                                        ? blueLight
                                                        : const Color(0xFF405575),
                                                      width: i == selectedClip ? 2 : 1),
                                                    borderRadius: BorderRadius.circular(6)),
                                                  child: Stack(children: [
                                                    Positioned.fill(
                                                      child: Row(children: [
                                                        for (int frame = 0; frame < 5; frame++)
                                                          Expanded(child: Container(
                                                            margin: const EdgeInsets.all(2),
                                                            decoration: BoxDecoration(
                                                              color: frame.isEven
                                                                ? const Color(0xFF4773B7)
                                                                : const Color(0xFF36588F),
                                                              borderRadius: BorderRadius.circular(3)),
                                                            child: const Icon(
                                                              Icons.movie_outlined,
                                                              size: 13,
                                                              color: Color(0xFFBFD7FF)),
                                                          )),
                                                      ]),
                                                    ),
                                                    Align(alignment: Alignment.bottomCenter,
                                                      child: Container(
                                                        width: double.infinity,
                                                        padding: const EdgeInsets.symmetric(
                                                          vertical: 3, horizontal: 4),
                                                        color: const Color(0x99081425),
                                                        child: Text('Clip ${i + 1}  •  ${timeLabel(clips[i].length)}',
                                                          maxLines: 1,
                                                          overflow: TextOverflow.ellipsis,
                                                          style: const TextStyle(
                                                            color: white, fontSize: 8,
                                                            fontWeight: FontWeight.w800)),
                                                      )),
                                                  ]),
                                                ),
                                              ),
                                            GestureDetector(
                                              onTap: importVideo,
                                              child: Container(
                                                width: 40, height: 48,
                                                margin: const EdgeInsets.only(left: 5),
                                                decoration: BoxDecoration(
                                                  color: panel2,
                                                  borderRadius: BorderRadius.circular(7),
                                                  border: Border.all(color: blueLight)),
                                                child: const Icon(Icons.add,
                                                  color: white, size: 20),
                                              ),
                                            ),
                                          ]),
                                        ),
                                        const SizedBox(height: 7),
                                        _trackRow(Icons.music_note_rounded, 'Audio',
                                          audioPath == null ? '＋ Add audio' : audioName,
                                          muted, panel2),
                                        const SizedBox(height: 6),
                                        _trackRow(Icons.text_fields_rounded, 'Text',
                                          overlayText.isEmpty ? '＋ Add text' : overlayText,
                                          muted, panel2),
                                        const SizedBox(height: 6),
                                        _trackRow(Icons.layers_rounded, 'Overlay',
                                          overlayImagePath != null ? 'Image overlay'
                                            : overlayGraphic ?? '＋ Add overlay',
                                          muted, panel2),
                                      ]),
                                      Positioned(
                                        left: playheadX,
                                        top: 0,
                                        bottom: 0,
                                        child: IgnorePointer(
                                          child: Container(
                                            width: 2,
                                            decoration: BoxDecoration(
                                              color: const Color(0xFFFFD166),
                                              boxShadow: const [
                                                BoxShadow(color: Color(0x66FFD166),
                                                  blurRadius: 4, spreadRadius: 1),
                                              ]),
                                          ),
                                        ),
                                      ),
                                    ]),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Row(children: [
                              Expanded(child: OutlinedButton.icon(
                                onPressed: splitClip,
                                icon: const Icon(Icons.content_cut_rounded, size: 15),
                                label: const Text('Split'))),
                              const SizedBox(width: 6),
                              Expanded(child: OutlinedButton.icon(
                                onPressed: deleteClip,
                                icon: const Icon(Icons.delete_outline_rounded, size: 15),
                                label: const Text('Delete'))),
                              const SizedBox(width: 6),
                              IconButton(onPressed: () => moveClip(-1),
                                tooltip: 'Move clip left',
                                icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 16)),
                              IconButton(onPressed: () => moveClip(1),
                                tooltip: 'Move clip right',
                                icon: const Icon(Icons.arrow_forward_ios_rounded, size: 16)),
                            ]),
                          ],
                        );
                      }),
                    ),
                  ],
                ]),
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(4, 10, 4, 12),
            decoration: const BoxDecoration(
              color: panel,
              border: Border(top: BorderSide(color: Color(0xFF263650)))),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: [
                _bottomTool(Icons.content_cut_rounded, 'Edit', ready ? splitClip : null, blueLight),
                _bottomTool(Icons.music_note_rounded, 'Audio', importAudio, blueLight),
                _bottomTool(Icons.text_fields_rounded, 'Text', editTextOverlay, blueLight),
                _bottomTool(Icons.auto_awesome_rounded, 'Effects',
                  () => showMessage('Effects za zo a mataki na gaba.'), blueLight),
                _bottomTool(Icons.layers_rounded, 'Overlay',
                  () => showOverlayMenu(), blueLight),
                _bottomTool(Icons.open_with_rounded, 'Arrange',
                  showOverlayControls, blueLight),
                _bottomTool(Icons.closed_caption_rounded, 'Captions',
                  () => showMessage('Auto captions na kan ginawa.'), blueLight),
                _bottomTool(Icons.tune_rounded, 'Filters',
                  () => showMessage('Filters na kan ginawa.'), blueLight),
                _bottomTool(Icons.speed_rounded, 'Speed',
                  ready ? showSpeedOptions : null, blueLight),
              ]),
            ),
          ),

        ]),
      ),
    );
  }

  Future<void> showOverlayControls() async {
    if (overlayImagePath == null && overlayGraphic == null) {
      showMessage('Da farko ka saka hoto, sticker ko shape.');
      return;
    }
    await showModalBottomSheet<void>(
      context: context, backgroundColor: const Color(0xFF111A2B),
      builder: (sheet) => StatefulBuilder(builder: (context, setSheetState) =>
        SafeArea(child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Overlay size', style: TextStyle(color: Colors.white,
                fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              const Text('Ja abin da ke preview domin matsar da shi. Yi amfani da yatsu biyu domin girma ko ragewa.',
                style: TextStyle(color: Color(0xFFB7C5DC), fontSize: 12)),
              Slider(
                value: overlayScale, min: 0.35, max: 3,
                onChanged: (v) {
                  setState(() => overlayScale = v);
                  setSheetState(() {});
                }),
              Row(children: [
                Text('Scale: ${overlayScale.toStringAsFixed(1)}x',
                  style: const TextStyle(color: Colors.white)),
                const Spacer(),
                TextButton(onPressed: () {
                  setState(() {
                    overlayScale = 1;
                    overlayPosition = const Offset(0.68, 0.12);
                  });
                  setSheetState(() {});
                }, child: const Text('Reset position and size')),
              ]),
            ]),
        )),
      ),
    );
  }

  Future<void> showOverlayMenu() async {
    final choice = await showModalBottomSheet<String>(
      context: context, backgroundColor: const Color(0xFF111A2B),
      builder: (sheet) => SafeArea(child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('Add to video', style: TextStyle(color: Colors.white,
            fontSize: 18, fontWeight: FontWeight.w800)),
          const SizedBox(height: 12),
          ListTile(leading: const Icon(Icons.image_outlined, color: Colors.white),
            title: const Text('Add image', style: TextStyle(color: Colors.white)),
            onTap: () => Navigator.pop(sheet, 'image')),
          ListTile(leading: const Icon(Icons.emoji_emotions_outlined, color: Colors.white),
            title: const Text('Stickers', style: TextStyle(color: Colors.white)),
            onTap: () => Navigator.pop(sheet, 'sticker')),
          ListTile(leading: const Icon(Icons.category_outlined, color: Colors.white),
            title: const Text('Shapes', style: TextStyle(color: Colors.white)),
            onTap: () => Navigator.pop(sheet, 'shape')),
          ListTile(leading: const Icon(Icons.share_outlined, color: Colors.white),
            title: const Text('Social media icons', style: TextStyle(color: Colors.white)),
            onTap: () => Navigator.pop(sheet, 'social')),
        ]),
      )),
    );
    if (choice == 'image') await addOverlayImage();
    if (choice == 'sticker' || choice == 'shape' || choice == 'social') {
      await chooseGraphic(choice!);
    }
  }

  Widget _bottomTool(IconData icon, String label, VoidCallback? onTap,
      Color accent) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(10),
    child: SizedBox(width: 66, child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, color: accent, size: 23),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(color: Colors.white, fontSize: 9,
          fontWeight: FontWeight.w600)),
      ]),
    )),
  );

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
