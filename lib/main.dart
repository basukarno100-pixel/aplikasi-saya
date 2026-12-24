
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:video_player/video_player.dart';

void main() => runApp(const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Galeri(),
    ));

class Galeri extends StatefulWidget {
  const Galeri({super.key});
  @override
  State<Galeri> createState() => _GaleriState();
}

class _GaleriState extends State<Galeri> {
  List<AssetEntity> aset = [];
  String pesan = 'Memuat...';

  @override
  void initState() {
    super.initState();
    muat();
  }

  Future<void> muat() async {
    final izin = await PhotoManager.requestPermissionExtend();
    if (!izin.hasAccess) {
      setState(() => pesan = 'Izin foto dan video belum diberikan.');
      return;
    }
    final album = await PhotoManager.getAssetPathList(
      type: RequestType.common,
      onlyAll: true,
    );
    if (album.isEmpty) {
      setState(() => pesan = 'Tidak ada foto atau video.');
      return;
    }
    final daftar = await album.first.getAssetListPaged(page: 0, size: 5000);
    setState(() {
      aset = daftar;
      pesan = '';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Galeri Saya')),
      body: aset.isEmpty
          ? Center(child: Text(pesan))
          : GridView.builder(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 2,
                mainAxisSpacing: 2,
              ),
              itemCount: aset.length,
              itemBuilder: (context, i) {
                final a = aset[i];
                return GestureDetector(
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => Pratinjau(aset: a)),
                  ),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      FutureBuilder<Uint8List?>(
                        future: a.thumbnailDataWithSize(
                            const ThumbnailSize(200, 200)),
                        builder: (context, s) => s.data == null
                            ? Container(color: Colors.grey.shade300)
                            : Image.memory(s.data!, fit: BoxFit.cover),
                      ),
                      if (a.type == AssetType.video)
                        const Center(
                          child: Icon(Icons.play_circle_fill,
                              color: Colors.white, size: 36),
                        ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}

class Pratinjau extends StatefulWidget {
  final AssetEntity aset;
  const Pratinjau({super.key, required this.aset});
  @override
  State<Pratinjau> createState() => _PratinjauState();
}

class _PratinjauState extends State<Pratinjau> {
  File? berkas;
  VideoPlayerController? pemutar;

  @override
  void initState() {
    super.initState();
    buka();
  }

  Future<void> buka() async {
    final f = await widget.aset.file;
    if (f == null) return;
    setState(() => berkas = f);
    if (widget.aset.type == AssetType.video) {
      pemutar = VideoPlayerController.file(f);
      await pemutar!.initialize();
      setState(() {});
      pemutar!.play();
    }
  }

  @override
  void dispose() {
    pemutar?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(backgroundColor: Colors.black),
      body: Center(
        child: berkas == null
            ? const CircularProgressIndicator()
            : widget.aset.type == AssetType.video
                ? (pemutar != null && pemutar!.value.isInitialized
                    ? AspectRatio(
                        aspectRatio: pemutar!.value.aspectRatio,
                        child: VideoPlayer(pemutar!),
                      )
                    : const CircularProgressIndicator())
                : Image.file(berkas!),
      ),
      floatingActionButton: pemutar == null
          ? null
          : FloatingActionButton(
              onPressed: () => setState(() {
                pemutar!.value.isPlaying ? pemutar!.pause() : pemutar!.play();
              }),
              child: Icon(pemutar!.value.isPlaying
                  ? Icons.pause
                  : Icons.play_arrow),
            ),
    );
  }
}
