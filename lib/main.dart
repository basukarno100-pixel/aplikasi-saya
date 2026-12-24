
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'package:encrypt/encrypt.dart' as enc;
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_player/video_player.dart';

String? pinSesi;

void main() => runApp(const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Beranda(),
    ));

// ---------- PIN ----------
String sidikPin(String pin) =>
    sha256.convert(utf8.encode('galeri:$pin')).toString();

Future<String?> mintaPin(BuildContext context) async {
  final prefs = await SharedPreferences.getInstance();
  final tersimpan = prefs.getString('pin_hash');

  Future<String?> dialog(String judul) async {
    final c = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(judul),
        content: TextField(
          controller: c,
          obscureText: true,
          keyboardType: TextInputType.number,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'PIN'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal')),
          TextButton(
              onPressed: () => Navigator.pop(context, c.text.trim()),
              child: const Text('OK')),
        ],
      ),
    );
  }

  if (tersimpan == null) {
    final pertama = await dialog('Buat PIN brankas');
    if (pertama == null || pertama.length < 4) return null;
    final kedua = await dialog('Ulangi PIN');
    if (kedua != pertama) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('PIN tidak sama, coba lagi.')));
      }
      return null;
    }
    await prefs.setString('pin_hash', sidikPin(pertama));
    return pertama;
  }

  final pin = await dialog('Masukkan PIN brankas');
  if (pin == null) return null;
  if (sidikPin(pin) != tersimpan) {
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('PIN salah.')));
    }
    return null;
  }
  return pin;
}

// ---------- Penyimpanan ----------
class Gudang {
  static Future<Directory> folder(String nama) async {
    final dasar = await getApplicationDocumentsDirectory();
    final f = Directory('${dasar.path}/$nama');
    if (!await f.exists()) await f.create(recursive: true);
    return f;
  }

  static Future<List<Map<String, dynamic>>> bacaIndeks(String nama) async {
    final f = File('${(await folder(nama)).path}/indeks.json');
    if (!await f.exists()) return [];
    try {
      return (jsonDecode(await f.readAsString()) as List)
          .cast<Map<String, dynamic>>();
    } catch (_) {
      return [];
    }
  }

  static Future<void> tulisIndeks(
      String nama, List<Map<String, dynamic>> daftar) async {
    final f = File('${(await folder(nama)).path}/indeks.json');
    await f.writeAsString(jsonEncode(daftar));
  }

  static enc.Encrypter aes(String pin) => enc.Encrypter(enc.AES(
        enc.Key(
            Uint8List.fromList(sha256.convert(utf8.encode(pin)).bytes)),
        mode: enc.AESMode.cbc,
      ));

  static Future<File> enkripsiKe(
      String folderNama, String namaBerkas, List<int> data, String pin) async {
    final iv = enc.IV.fromSecureRandom(16);
    final hasil = aes(pin).encryptBytes(data, iv: iv);
    final f = File('${(await folder(folderNama)).path}/$namaBerkas');
    await f.writeAsBytes([...iv.bytes, ...hasil.bytes]);
    return f;
  }

  static Future<Uint8List> dekripsi(File f, String pin) async {
    final data = await f.readAsBytes();
    final iv = enc.IV(Uint8List.fromList(data.sublist(0, 16)));
    return Uint8List.fromList(aes(pin).decryptBytes(
      enc.Encrypted(Uint8List.fromList(data.sublist(16))),
      iv: iv,
    ));
  }

  static Future<void> bersihkanSampahLama() async {
    final daftar = await bacaIndeks('recycle_bin');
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
    await tulisIndeks('recycle_bin', sisa);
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
          Brankas(key: ValueKey('brankas$penyegar')),
          RecycleBin(key: ValueKey('sampah$penyegar')),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (i) => setState(() {
          tab = i;
          penyegar++;
          if (i != 1) pinSesi = null;
        }),
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.photo_library_outlined),
              selectedIcon: Icon(Icons.photo_library),
              label: 'Galeri'),
          NavigationDestination(
              icon: Icon(Icons.lock_outline),
              selectedIcon: Icon(Icons.lock),
              label: 'Brankas'),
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
    await Gudang.bersihkanSampahLama();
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
    final tujuan = File(
        '${(await Gudang.folder('recycle_bin')).path}/${DateTime.now().millisecondsSinceEpoch}_$nama');
    await asal.copy(tujuan.path);
    final terhapus =
        await PhotoManager.editor.deleteWithIds([widget.aset.id]);
    if (terhapus.isEmpty) {
      if (await tujuan.exists()) await tujuan.delete();
      return;
    }
    final daftar = await Gudang.bacaIndeks('recycle_bin');
    daftar.add({
      'path': tujuan.path,
      'nama': nama,
      'video': widget.aset.type == AssetType.video,
      'dihapus': DateTime.now().toIso8601String(),
    });
    await Gudang.tulisIndeks('recycle_bin', daftar);
    if (mounted) Navigator.pop(context, true);
  }

  Future<void> keBrankas() async {
    final asal = berkas;
    if (asal == null) return;
    final pin = await mintaPin(context);
    if (pin == null) return;
    final nama = widget.aset.title ?? asal.path.split('/').last;
    final cap = DateTime.now().millisecondsSinceEpoch;
    final berkasEnc = await Gudang.enkripsiKe(
        'brankas', '${cap}_$nama.enc', await asal.readAsBytes(), pin);
    final thumb = await widget.aset
        .thumbnailDataWithSize(const ThumbnailSize(200, 200));
    File? thumbEnc;
    if (thumb != null) {
      thumbEnc =
          await Gudang.enkripsiKe('brankas', '${cap}_thumb.enc', thumb, pin);
    }
    final terhapus =
        await PhotoManager.editor.deleteWithIds([widget.aset.id]);
    if (terhapus.isEmpty) {
      if (await berkasEnc.exists()) await berkasEnc.delete();
      if (thumbEnc != null && await thumbEnc.exists()) {
        await thumbEnc.delete();
      }
      return;
    }
    final daftar = await Gudang.bacaIndeks('brankas');
    daftar.add({
      'path': berkasEnc.path,
      'thumb': thumbEnc?.path,
      'nama': nama,
      'video': widget.aset.type == AssetType.video,
    });
    await Gudang.tulisIndeks('brankas', daftar);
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
          if (widget.aset.type == AssetType.image)
            IconButton(
              icon: const Icon(Icons.edit_outlined),
              onPressed: berkas == null
                  ? null
                  : () async {
                      final tersimpan = await Navigator.push<bool>(
                        context,
                        MaterialPageRoute(
                            builder: (_) => EditFoto(berkas: berkas!)),
                      );
                      if (tersimpan == true && mounted) {
                        Navigator.pop(context, true);
                      }
                    },
            ),
          IconButton(
            icon: const Icon(Icons.lock_outline),
            onPressed: keBrankas,
          ),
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

// ---------- Edit foto ----------
class EditFoto extends StatefulWidget {
  final File berkas;
  const EditFoto({super.key, required this.berkas});
  @override
  State<EditFoto> createState() => _EditFotoState();
}

class _EditFotoState extends State<EditFoto> {
  img.Image? gambar;
  bool menyimpan = false;

  @override
  void initState() {
    super.initState();
    muat();
  }

  Future<void> muat() async {
    final data = await widget.berkas.readAsBytes();
    var hasil = img.decodeImage(data);
    if (hasil == null) return;
    hasil = img.bakeOrientation(hasil);
    if (hasil.width > 1600) {
      hasil = img.copyResize(hasil, width: 1600);
    }
    if (mounted) setState(() => gambar = hasil);
  }

  void terapkan(img.Image Function(img.Image) ubah) {
    if (gambar == null) return;
    setState(() => gambar = ubah(gambar!));
  }

  Future<void> tambahTeks() async {
    final c = TextEditingController();
    final teks = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Tambahkan teks'),
        content: TextField(controller: c, autofocus: true),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal')),
          TextButton(
              onPressed: () => Navigator.pop(context, c.text.trim()),
              child: const Text('OK')),
        ],
      ),
    );
    if (teks == null || teks.isEmpty || gambar == null) return;
    terapkan((g) {
      img.drawString(g, teks,
          font: img.arial48,
          x: 24,
          y: g.height - 72,
          color: img.ColorRgb8(255, 255, 255));
      return g;
    });
  }

  Future<void> simpan() async {
    if (gambar == null || menyimpan) return;
    setState(() => menyimpan = true);
    final nama = 'edit_${DateTime.now().millisecondsSinceEpoch}.jpg';
    final sementara =
        File('${(await getTemporaryDirectory()).path}/$nama');
    await sementara.writeAsBytes(img.encodeJpg(gambar!, quality: 92));
    await PhotoManager.editor.saveImageWithPath(sementara.path, title: nama);
    if (await sementara.exists()) await sementara.delete();
    if (mounted) Navigator.pop(context, true);
  }

  Widget tombol(IconData ikon, String label, VoidCallback aksi) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton.filledTonal(onPressed: aksi, icon: Icon(ikon)),
            Text(label, style: const TextStyle(fontSize: 11)),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Foto'),
        actions: [
          TextButton(
            onPressed: menyimpan ? null : simpan,
            child: Text(menyimpan ? 'Menyimpan...' : 'Simpan'),
          ),
        ],
      ),
      body: gambar == null
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Expanded(
                  child: Image.memory(
                    Uint8List.fromList(img.encodeJpg(gambar!)),
                    fit: BoxFit.contain,
                  ),
                ),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      tombol(Icons.rotate_right, 'Putar',
                          () => terapkan((g) => img.copyRotate(g, angle: 90))),
                      tombol(Icons.flip, 'Balik',
                          () => terapkan((g) => img.flipHorizontal(g))),
                      tombol(Icons.crop_square, 'Potong 1:1',
                          () => terapkan((g) {
                                final s =
                                    g.width < g.height ? g.width : g.height;
                                return img.copyCrop(g,
                                    x: (g.width - s) ~/ 2,
                                    y: (g.height - s) ~/ 2,
                                    width: s,
                                    height: s);
                              })),
                      tombol(Icons.brightness_6, 'Cerah',
                          () => terapkan(
                              (g) => img.adjustColor(g, brightness: 1.1))),
                      tombol(Icons.brightness_4, 'Gelap',
                          () => terapkan(
                              (g) => img.adjustColor(g, brightness: 0.9))),
                      tombol(Icons.contrast, 'Kontras',
                          () => terapkan(
                              (g) => img.adjustColor(g, contrast: 1.1))),
                      tombol(Icons.filter_b_and_w, 'Hitam Putih',
                          () => terapkan((g) => img.grayscale(g))),
                      tombol(Icons.text_fields, 'Teks', tambahTeks),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}

// ---------- Brankas ----------
class Brankas extends StatefulWidget {
  const Brankas({super.key});
  @override
  State<Brankas> createState() => _BrankasState();
}

class _BrankasState extends State<Brankas> {
  List<Map<String, dynamic>> daftar = [];

  @override
  void initState() {
    super.initState();
    if (pinSesi != null) muat();
  }

  Future<void> muat() async {
    final d = await Gudang.bacaIndeks('brankas');
    if (mounted) setState(() => daftar = d.reversed.toList());
  }

  Future<void> bukaKunci() async {
    final pin = await mintaPin(context);
    if (pin == null) return;
    setState(() => pinSesi = pin);
    muat();
  }

  Future<void> hapusItem(Map<String, dynamic> item) async {
    for (final kunci in ['path', 'thumb']) {
      final p = item[kunci];
      if (p != null) {
        final f = File(p);
        if (await f.exists()) await f.delete();
      }
    }
    final semua = await Gudang.bacaIndeks('brankas');
    semua.removeWhere((e) => e['path'] == item['path']);
    await Gudang.tulisIndeks('brankas', semua);
    muat();
  }

  Future<void> pulihkan(Map<String, dynamic> item) async {
    final pin = pinSesi;
    if (pin == null) return;
    final data = await Gudang.dekripsi(File(item['path']), pin);
    final sementara =
        File('${(await getTemporaryDirectory()).path}/${item['nama']}');
    await sementara.writeAsBytes(data);
    if (item['video'] == true) {
      await PhotoManager.editor.saveVideo(sementara, title: item['nama']);
    } else {
      await PhotoManager.editor
          .saveImageWithPath(sementara.path, title: item['nama']);
    }
    if (await sementara.exists()) await sementara.delete();
    await hapusItem(item);
  }

  void pilihan(Map<String, dynamic> item) {
    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (item['video'] != true)
              ListTile(
                leading: const Icon(Icons.visibility_outlined),
                title: const Text('Lihat'),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => LihatBrankas(item: item)),
                  );
                },
              ),
            ListTile(
              leading: const Icon(Icons.lock_open_outlined),
              title: const Text('Keluarkan ke galeri'),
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
                hapusItem(item);
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (pinSesi == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Brankas')),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.lock, size: 64),
              const SizedBox(height: 16),
              FilledButton(
                  onPressed: bukaKunci, child: const Text('Buka brankas')),
            ],
          ),
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Brankas')),
      body: daftar.isEmpty
          ? const Center(child: Text('Brankas kosong.'))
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
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      item['thumb'] == null
                          ? Container(color: Colors.grey.shade300)
                          : FutureBuilder<Uint8List>(
                              future: Gudang.dekripsi(
                                  File(item['thumb']), pinSesi!),
                              builder: (context, s) => s.data == null
                                  ? Container(color: Colors.grey.shade300)
                                  : Image.memory(s.data!, fit: BoxFit.cover),
                            ),
                      if (item['video'] == true)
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

class LihatBrankas extends StatelessWidget {
  final Map<String, dynamic> item;
  const LihatBrankas({super.key, required this.item});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
          backgroundColor: Colors.black, foregroundColor: Colors.white),
      body: Center(
        child: FutureBuilder<Uint8List>(
          future: Gudang.dekripsi(File(item['path']), pinSesi!),
          builder: (context, s) => s.data == null
              ? const CircularProgressIndicator()
              : Image.memory(s.data!),
        ),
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
    final d = await Gudang.bacaIndeks('recycle_bin');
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
    final semua = await Gudang.bacaIndeks('recycle_bin');
    semua.removeWhere((e) => e['path'] == item['path']);
    await Gudang.tulisIndeks('recycle_bin', semua);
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
