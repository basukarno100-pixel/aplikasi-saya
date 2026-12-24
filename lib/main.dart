
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:video_player/video_player.dart';

void main() => runApp(const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Beranda(),
    ));

// ---------- Penyimpanan recycle bin ----------
class Sampah {
  static Future<Directory> folder() async {
    final dasar = await getApplicationDocumentsDirectory();
    final f = Directory('${dasar.path}/recycle_bin');
    if (!await f.exists()) await f.create(recursive: true);
    return f;
  }

  static Future<File> berkasIndeks() async =>
      File('${(await folder()).path}/indeks.json');

  static Future<List<Map<String, dynamic>>> baca() async {
    final f = await berkasIndeks();
    if (!await f.exists()) return [];
    try {
      final daftar = jsonDecode(await f.readAsString()) as List;
      return daftar.cast<Map<String, dynamic>>();
    } catch (_) {
      return [];
    }
  }

  static Future<void> tulis(List<Map<String, dynamic>> daftar) async {
    await (await berkasIndeks()).writeAsString(jsonEncode(daftar));
  }

  static Future<void> bersihkanLama() async {
    final daftar = await baca();
    final batas = DateTime.now().subtract(const Duration(days: 30));
    final sisa = <Map<String, dynamic>>[];
    for (final item in daftar) {
      final tgl = DateTime.tryParse(item['dihapus'] ?? '') ?? DateTime.now();
      if (tgl.isBefore(batas)) {
        final f = File(item['path']);
        if (await f.exists()) await f.delete();
      } else {
        sisa.add(item);
      }
    }
    await tulis(sisa);
  }
}

// ---------- Kerangka tab ----------
class Beranda extends StatefulWidget {
  const Beranda({super.key});
  @override
  State<Beranda> createState() => _BerandaState();
}

class _BerandaState extends State<Beranda> {
  int tab = 0;
  int penyegar = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: tab,
        children: [
          Galeri(key: ValueKey('galeri$penyegar')),
          RecycleBin(key: ValueKey('sampah$penyegar')),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (i) => setState(() {
          tab = i;
          penyegar++;
        }),
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.photo_library_outlined),
              selectedIcon: Icon(Icons.photo_library),
              label: 'Galeri'),
          NavigationDestination(
              icon: Icon(Icons.delete_outline),
              selectedIcon: Icon(Icons.delete),
              label: 'Recycle Bin'),
        ],
      ),
    );
  }
}

// ---------- Galeri ----------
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
    await Sampah.bersihkanLama();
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
    if (mounted) {
      setState(() {
        aset = daftar;
        pesan = '';
      });
    }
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
                  onTap: () async {
                    final berubah = await Navigator.push<bool>(
                      context,
                      MaterialPageRoute(builder: (_) => Pratinjau(aset: a)),
                    );
                    if (berubah == true) muat();
                  },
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

// ---------- Pratinjau ----------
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
      if (mounted) setState(() {});
      pemutar!.play();
    }
  }

  Future<void> keRecycleBin() async {
    final asal = berkas;
    if (asal == null) return;
    final nama = widget.aset.title ?? asal.path.split('/').last;
    final tujuan =
        File('${(await Sampah.folder()).path}/${DateTime.now().millisecondsSinceEpoch}_$nama');
    await asal.copy(tujuan.path);

    final terhapus =
        await PhotoManager.editor.deleteWithIds([widget.aset.id]);
    if (terhapus.isEmpty) {
      // Pengguna membatalkan di dialog sistem, batalkan juga salinannya.
      if (await tujuan.exists()) await tujuan.delete();
      return;
    }
    final daftar = await Sampah.baca();
    daftar.add({
      'path': tujuan.path,
      'nama': nama,
      'video': widget.aset.type == AssetType.video,
      'dihapus': DateTime.now().toIso8601String(),
    });
    await Sampah.tulis(daftar);
    if (mounted) Navigator.pop(context, true);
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
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: keRecycleBin,
          ),
        ],
      ),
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
              child: Icon(
                  pemutar!.value.isPlaying ? Icons.pause : Icons.play_arrow),
            ),
    );
  }
}

// ---------- Recycle bin ----------
class RecycleBin extends StatefulWidget {
  const RecycleBin({super.key});
  @override
  State<RecycleBin> createState() => _RecycleBinState();
}

class _RecycleBinState extends State<RecycleBin> {
  List<Map<String, dynamic>> daftar = [];

  @override
  void initState() {
    super.initState();
    muat();
  }

  Future<void> muat() async {
    final d = await Sampah.baca();
    if (mounted) setState(() => daftar = d.reversed.toList());
  }

  Future<void> pulihkan(Map<String, dynamic> item) async {
    final f = File(item['path']);
    if (item['video'] == true) {
      await PhotoManager.editor.saveVideo(f, title: item['nama']);
    } else {
      await PhotoManager.editor
          .saveImageWithPath(f.path, title: item['nama']);
    }
    await hapusDariDaftar(item);
  }

  Future<void> hapusPermanen(Map<String, dynamic> item) async {
    final f = File(item['path']);
    if (await f.exists()) await f.delete();
    await hapusDariDaftar(item);
  }

  Future<void> hapusDariDaftar(Map<String, dynamic> item) async {
    final semua = await Sampah.baca();
    semua.removeWhere((e) => e['path'] == item['path']);
    await Sampah.tulis(semua);
    muat();
  }

  void pilihan(Map<String, dynamic> item) {
    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.restore),
              title: const Text('Pulihkan ke galeri'),
              onTap: () {
                Navigator.pop(context);
                pulihkan(item);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete_forever, color: Colors.red),
              title: const Text('Hapus permanen'),
              onTap: () {
                Navigator.pop(context);
                hapusPermanen(item);
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Recycle Bin')),
      body: daftar.isEmpty
          ? const Center(child: Text('Recycle bin kosong.'))
          : GridView.builder(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 2,
                mainAxisSpacing: 2,
              ),
              itemCount: daftar.length,
              itemBuilder: (context, i) {
                final item = daftar[i];
                return GestureDetector(
                  onTap: () => pilihan(item),
                  child: item['video'] == true
                      ? Container(
                          color: Colors.black87,
                          child: const Icon(Icons.play_circle_fill,
                              color: Colors.white, size: 36),
                        )
                      : Image.file(File(item['path']), fit: BoxFit.cover),
                );
              },
            ),
    );
  }
}

