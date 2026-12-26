import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

void main() => runApp(const YahayaVideoEditorApp());

const navy = Color(0xFF101B36);
const orange = Color(0xFFFF8A00);
const page = Color(0xFF080D18);
const panel = Color(0xFF151E31);

class YahayaVideoEditorApp extends StatelessWidget {
  const YahayaVideoEditorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'YAHAYA VIDEO EDITOR',
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: page,
        colorScheme: ColorScheme.fromSeed(
          seedColor: orange,
          brightness: Brightness.dark,
          primary: orange,
          surface: panel,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: navy,
          foregroundColor: Colors.white,
          elevation: 0,
        ),
      ),
      home: const EditorHome(),
    );
  }
}

class EditorHome extends StatefulWidget {
  const EditorHome({super.key});

  @override
  State<EditorHome> createState() => _EditorHomeState();
}

class _EditorHomeState extends State<EditorHome> {
  String? videoPath;
  String videoName = 'Babu bidiyon da aka zaɓa';
  VideoPlayerController? controller;
  bool loading = false;

  Future<void> importVideo() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.video,
      allowMultiple: false,
    );
    if (result == null || result.files.single.path == null) return;

    final path = result.files.single.path!;
    final next = VideoPlayerController.file(File(path));
    setState(() => loading = true);
    try {
      await next.initialize();
      await controller?.dispose();
      if (!mounted) return;
      setState(() {
        controller = next;
        videoPath = path;
        videoName = result.files.single.name;
        loading = false;
      });
    } catch (_) {
      await next.dispose();
      if (!mounted) return;
      setState(() => loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('An kasa buɗe wannan bidiyon. Gwada wani bidiyo.')),
      );
    }
  }

  @override
  void dispose() {
    controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('YAHAYA', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, letterSpacing: 1.4)),
            Text('VIDEO EDITOR', style: TextStyle(fontSize: 10, color: orange, letterSpacing: 2.1, fontWeight: FontWeight.bold)),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Saituna',
            onPressed: () => showAboutDialog(
              context: context,
              applicationName: 'YAHAYA VIDEO EDITOR',
              applicationVersion: '0.1.0',
              applicationLegalese: 'Made by YAHAYA GRAPHICS',
            ),
            icon: const Icon(Icons.settings_outlined),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
          children: [
            const Text('Barka da zuwa!', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w800)),
            const SizedBox(height: 5),
            Text('Ƙirƙiri bidiyo cikin sauƙi.', style: TextStyle(color: Colors.white.withValues(alpha: .65))),
            const SizedBox(height: 22),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [navy, Color(0xFF202E4D)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: Colors.white.withValues(alpha: .08)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.movie_creation_outlined, color: orange, size: 26),
                      SizedBox(width: 9),
                      Text('Sabon aikin bidiyo', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text('Zaɓi bidiyo daga wayarka domin fara gyarawa.', style: TextStyle(color: Colors.white.withValues(alpha: .72))),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(backgroundColor: orange, foregroundColor: Colors.black, padding: const EdgeInsets.symmetric(vertical: 14)),
                      onPressed: loading ? null : importVideo,
                      icon: const Icon(Icons.add),
                      label: Text(loading ? 'Ana buɗewa...' : 'Zaɓi bidiyo'),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Container(
              height: 220,
              width: double.infinity,
              decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(18), border: Border.all(color: Colors.white12)),
              clipBehavior: Clip.antiAlias,
              child: controller != null && controller!.value.isInitialized
                  ? Stack(
                      alignment: Alignment.center,
                      children: [
                        AspectRatio(aspectRatio: controller!.value.aspectRatio, child: VideoPlayer(controller!)),
                        IconButton.filled(
                          style: IconButton.styleFrom(backgroundColor: orange, foregroundColor: Colors.black),
                          onPressed: () => setState(() => controller!.value.isPlaying ? controller!.pause() : controller!.play()),
                          icon: Icon(controller!.value.isPlaying ? Icons.pause : Icons.play_arrow),
                        ),
                      ],
                    )
                  : const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.video_library_outlined, size: 48, color: orange),
                        SizedBox(height: 10),
                        Text('Preview na bidiyo', style: TextStyle(fontWeight: FontWeight.bold)),
                        SizedBox(height: 4),
                        Text('Bidiyon da ka zaɓa zai bayyana a nan', style: TextStyle(color: Colors.white54, fontSize: 12)),
                      ],
                    ),
            ),
            const SizedBox(height: 12),
            Text(videoName, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white70)),
            const SizedBox(height: 22),
            const Text('Kayan aikin gyara', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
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
              decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(16)),
              child: const Row(
                children: [
                  Icon(Icons.info_outline, color: orange),
                  SizedBox(width: 10),
                  Expanded(child: Text('Wannan sigar farko ce. Ana gina kayan yanke bidiyo da fitar da shi a mataki na gaba.', style: TextStyle(fontSize: 12, color: Colors.white70))),
                ],
              ),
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
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(15), border: Border.all(color: Colors.white.withValues(alpha: .06))),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: orange, size: 25),
          const SizedBox(height: 8),
          Text(label, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12)),
        ],
      ),
    );
  }
}
