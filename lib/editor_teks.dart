import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:path_provider/path_provider.dart';
import 'package:photo_manager/photo_manager.dart';
import 'dart:typed_data';
import 'lapisan_teks.dart';
import 'widget_teks.dart';
import 'simpan.dart';
import 'halaman_potong.dart';

class EditorTeks extends StatefulWidget {
  final Uint8List data;
  final bool overlay;
  const EditorTeks({super.key, required this.data, this.overlay = false});
  @override
  State<EditorTeks> createState() => _EditorTeksState();
}

class _EditorTeksState extends State<EditorTeks> {
  final _kunci = GlobalKey();
  final List<LapisanTeks> _lapisan = [LapisanTeks()];
  int _pilih = 0;
  int _tab = 0;
  Size? _ukuranGambar;
  late Uint8List _data;
  double? _rasioPotong;
  List<double>? _filter;
  double _lebarKanvas = 1;
  bool _menyimpan = false;
  double _skalaAwal = 1, _putarAwal = 0;

static const _namaFont = [
  'Roboto', 'Poppins', 'Bebas Neue', 'Oswald', 'Playfair Display',
  'Pacifico', 'Dancing Script', 'Permanent Marker', 'Lobster', 'Amiri',
  'Anton', 'Luckiest Guy', 'Montserrat', 'Caveat', 'Righteous',
  'Alfa Slab One', 'Archivo Black', 'Inter', 'Open Sans', 'Lato',
  'Raleway', 'Nunito', 'Quicksand', 'Comfortaa', 'Fredoka', 'Bangers',
  'Amatic SC', 'Satisfy', 'Great Vibes', 'Cinzel', 'Merriweather',
  'Scheherazade New', 'Cairo', 'Tajawal', 'Almarai', 'Aref Ruqaa',
  'Lateef', 'Reem Kufi',
];
static final _font = <TextStyle Function()>[
  for (final n in _namaFont) () => TextStyle(fontFamily: n),
];
  final _warna = [
    Colors.white, Colors.black, Colors.yellow, Colors.orange,
    Colors.red, Colors.pink, Colors.purple, Colors.blue,
    Colors.cyan, Colors.green, Colors.lime, Colors.brown,
  ];

  @override
  void initState() {
    super.initState();
    _data = widget.data;
      ui.decodeImageFromList(_data, (img) {
        if (mounted) {
          setState(() =>
              _ukuranGambar = Size(img.width.toDouble(), img.height.toDouble()));
        }
      });
  }

  LapisanTeks? get _aktif =>
      _lapisan.isEmpty ? null : _lapisan[_pilih.clamp(0, _lapisan.length - 1)];

  Future<void> _editTeks(LapisanTeks l) async {
    final c = TextEditingController(
    text: l.teks == 'Teks' ? '' : l.teks);
    final hasil = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Tulis teks'),
        content: TextField(
  controller: c,
  autofocus: true,
  decoration: const InputDecoration(
      hintText: 'Ketik di sini...'),
),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal')),
          TextButton(
              onPressed: () => Navigator.pop(context, c.text),
              child: const Text('OK')),
        ],
      ),
    );
    if (hasil != null && hasil.trim().isNotEmpty) {
      setState(() => l.teks = hasil.trim());
    }
  }
  
  bool _sembunyi = false;
  Future<void> _simpan() async {
    setState(() => _menyimpan = true);
        if (widget.overlay) {
      setState(() => _sembunyi = true);
    }
    await WidgetsBinding.instance.endOfFrame;
    try {
      final batas =
          _kunci.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final rasio = _rasioPotong ??
        (_ukuranGambar == null
        ? 1.0
        : _ukuranGambar!.width / _ukuranGambar!.height);
      final gambar = await batas.toImage(pixelRatio: rasio.clamp(1, 4));
      final data = await gambar.toByteData(format: ui.ImageByteFormat.png);
            if (widget.overlay) {
        if (mounted) {
          Navigator.pop(context, data!.buffer.asUint8List());
        }
        return;
      }
      final nama = 'edit_${DateTime.now().millisecondsSinceEpoch}.png';
      final sementara =
          File('${(await getTemporaryDirectory()).path}/$nama');
      await sementara.writeAsBytes(data!.buffer.asUint8List());
      final ok = await simpanEditan(sementara, nama);
if (await sementara.exists()) await sementara.delete();
if (!mounted) return;
if (ok) {
  Navigator.pop(context, true);
} else {
  ScaffoldMessenger.of(context).showSnackBar(
SnackBar(content: Text('Gagal: $errorTerakhir'), duration: Duration(seconds: 10)),
  );
}
    } finally {
      if (mounted) setState(() => _menyimpan = false);
    }
  }

  Widget _teksWidget(LapisanTeks l, bool terpilih) {
    final dasar = _font[l.font]().copyWith(fontSize: 42 * l.skala, height: 1.1);
Widget buatTeks(LapisanTeks l, TextStyle gaya) {
  if (l.lengkung == 0) {
    return Text(l.teks, textAlign: TextAlign.center, style: gaya);
  }
  final huruf = l.teks.split('');
  return Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (var i = 0; i < huruf.length; i++)
        Builder(builder: (_) {
          final t = i - (huruf.length - 1) / 2;
          return Transform.translate(
            offset: Offset(0, t * t * l.lengkung * 2.5),
            child: Transform.rotate(
              angle: t * l.lengkung * 0.12,
              child: Text(huruf[i], style: gaya),
            ),
          );
        }),
    ],
  );
}
    return Opacity(
  opacity: l.opasitas,
  child: Transform.rotate(
    angle: l.putar,
    child: Container(
      padding: const EdgeInsets.all(6),
      decoration: terpilih && !_menyimpan
          ? BoxDecoration(
              border: Border.all(color: Colors.cyanAccent, width: 1.5))
          : null,
      child: Stack(
        children: [
          if (l.tebalGaris > 0)
          buatTeks(l,
           dasar.copyWith(
                    foreground: Paint()
                      ..style = PaintingStyle.stroke
                      ..strokeWidth = l.tebalGaris * l.skala
                      ..strokeJoin = StrokeJoin.round
                      ..color = l.garis)),
           buatTeks(l,
            dasar.copyWith(
                  color: l.warna,
                  shadows: l.bayangan
                      ? const [
                          Shadow(
                              color: Colors.black54,
                              offset: Offset(3, 3),
                              blurRadius: 4)
                        ]
                      : null)),
        ],
      ),
    )));
  }

  Widget _barisWarna(void Function(Color) ambil) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: _warna
            .map((w) => GestureDetector(
                  onTap: () => setState(() => ambil(w)),
                  child: Container(
                    width: 42,
                    height: 42,
                    margin: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                        color: w,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white54)),
                  ),
                ))
            .toList(),
      ),
    );
  }

  Widget _panel() {
    final l = _aktif;
    if (l == null) return const Center(child: Text('Tekan + Teks'));
    switch (_tab) {
      case 0:
        final gaya = <(String, void Function())>[
          ('Kuning Merah', () {
            l.font = 10; l.warna = Colors.yellow;
            l.garis = Colors.red; l.tebalGaris = 6; l.bayangan = true;
          }),
          ('Putih Hitam', () {
            l.font = 10; l.warna = Colors.white;
            l.garis = Colors.black; l.tebalGaris = 6; l.bayangan = false;
          }),
          ('Hitam Putih', () {
            l.font = 2; l.warna = Colors.black;
            l.garis = Colors.white; l.tebalGaris = 6; l.bayangan = true;
          }),
          ('Neon', () {
            l.font = 11; l.warna = Colors.pinkAccent;
            l.garis = Colors.cyan; l.tebalGaris = 4; l.bayangan = true;
          }),
          ('Emas', () {
            l.font = 4; l.warna = const Color(0xFFFFD700);
            l.garis = Colors.brown; l.tebalGaris = 3; l.bayangan = true;
          }),
        ];
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: gaya
                .map((g) => Padding(
                      padding: const EdgeInsets.all(6),
                      child: ElevatedButton(
                          onPressed: () => setState(g.$2),
                          child: Text(g.$1)),
                    ))
                .toList(),
          ),
        );
      case 1:
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: List.generate(
                _font.length,
                (i) => Padding(
                      padding: const EdgeInsets.all(6),
                      child: ChoiceChip(
                        label: Text(_namaFont[i], style: _font[i]()),
                        selected: l.font == i,
                        onSelected: (_) => setState(() => l.font = i),
                      ),
                    )),
          ),
        );
      case 2:
        return _barisWarna((w) => l.warna = w);
      case 3:
        return Column(children: [
          _barisWarna((w) => l.garis = w),
          Slider(
              value: l.tebalGaris,
              min: 0,
              max: 14,
              onChanged: (v) => setState(() => l.tebalGaris = v)),
        ]);
         case 5:
        return Wrap(spacing: 8, children: [
          FilterChip(label: const Text('Tebal'), selected: l.tebal, onSelected: (v) => setState(() => l.tebal = v)),
          FilterChip(label: const Text('Miring'), selected: l.miring, onSelected: (v) => setState(() => l.miring = v)),
          FilterChip(label: const Text('Garis bawah'), selected: l.garisBawah, onSelected: (v) => setState(() => l.garisBawah = v)),
          FilterChip(label: const Text('Coret'), selected: l.coret, onSelected: (v) => setState(() => l.coret = v)),
          ChoiceChip(label: const Text('Kiri'), selected: l.rata == 0, onSelected: (_) => setState(() => l.rata = 0)),
          ChoiceChip(label: const Text('Tengah'), selected: l.rata == 1, onSelected: (_) => setState(() => l.rata = 1)),
          ChoiceChip(label: const Text('Kanan'), selected: l.rata == 2, onSelected: (_) => setState(() => l.rata = 2)),
        ]);
      case 6:
        return SingleChildScrollView(child: Column(children: [
          _barisWarna((w) => l.latar = w),
          TextButton(onPressed: () => setState(() => l.latar = Colors.transparent), child: const Text('Tanpa latar')),
          const Text('Lengkung latar'),
          Slider(value: l.lengkungLatar, min: 0, max: 40, onChanged: (v) => setState(() => l.lengkungLatar = v)),
          const Text('Jarak latar'),
          Slider(value: l.jarakLatar, min: 0, max: 40, onChanged: (v) => setState(() => l.jarakLatar = v)),
          SwitchListTile(title: const Text('Gradasi teks'), value: l.gradasi, onChanged: (v) => setState(() => l.gradasi = v)),
          if (l.gradasi) _barisWarna((w) => l.warna2 = w),
          const Text('Opasitas'),
          Slider(value: l.opasitas, min: 0.1, max: 1, onChanged: (v) => setState(() => l.opasitas = v)),
        ]));
      case 7:
        return SingleChildScrollView(child: Column(children: [
          const Text('Spasi huruf'),
          Slider(value: l.spasiHuruf, min: 0, max: 12, onChanged: (v) => setState(() => l.spasiHuruf = v)),
          const Text('3D'),
          Slider(value: l.dalam3d, min: 0, max: 20, onChanged: (v) => setState(() => l.dalam3d = v)),
          const Text('Warna 3D'),
          _barisWarna((w) => l.warna3d = w),
          const Text('Spasi baris'),
          Slider(value: l.spasiBaris, min: 0.8, max: 2.5, onChanged: (v) => setState(() => l.spasiBaris = v)),
          const Text('Lengkung'),
          Slider(value: l.lengkung, min: -100, max: 100, onChanged: (v) => setState(() => l.lengkung = v)),
        ]));
       case 8:
      return SingleChildScrollView(child: Column(children: [
        const Text('Putar'),
        Slider(
          value: l.putar,
          min: -3.14,
          max: 3.14,
          onChanged: (v) => setState(() => l.putar = v),
        ),
        const Text('Transparansi teks'),
        Slider(
          value: l.opasitas,
          min: 0.1,
          max: 1,
          onChanged: (v) => setState(() => l.opasitas = v),
        ),
        TextButton(
          onPressed: () => setState(() => l.putar = 0),
          child: const Text('Luruskan'),
        ),
                  Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            TextButton.icon(
              onPressed: () => setState(() {
                _lapisan.insert(_pilih + 1, l.salin());
                _pilih++;
              }),
              icon: const Icon(Icons.copy),
              label: const Text('Duplikat'),
            ),
            TextButton.icon(
              onPressed: _pilih >= _lapisan.length - 1
                  ? null
                  : () => setState(() {
                        final t = _lapisan[_pilih];
                        _lapisan[_pilih] = _lapisan[_pilih + 1];
                        _lapisan[_pilih + 1] = t;
                        _pilih++;
                      }),
              icon: const Icon(Icons.arrow_upward),
              label: const Text('Ke depan'),
            ),
            TextButton.icon(
              onPressed: _pilih <= 0
                  ? null
                  : () => setState(() {
                        final t = _lapisan[_pilih];
                        _lapisan[_pilih] = _lapisan[_pilih - 1];
                        _lapisan[_pilih - 1] = t;
                        _pilih--;
                      }),
              icon: const Icon(Icons.arrow_downward),
              label: const Text('Ke belakang'),
            ),
          ],
        ),
                Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            TextButton.icon(
              onPressed: () => setState(() => l.x = 0.5),
              icon: const Icon(Icons.align_horizontal_center),
              label: const Text('Tengah X'),
            ),
            TextButton.icon(
              onPressed: () => setState(() => l.y = 0.5),
              icon: const Icon(Icons.align_vertical_center),
              label: const Text('Tengah Y'),
            ),
          ],
        ),
      ]));
      default:
        return Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          const Text('Bayangan'),
          Switch(
              value: l.bayangan,
              onChanged: (v) => setState(() => l.bayangan = v)),
          const SizedBox(width: 24),
          ElevatedButton.icon(
              onPressed: () => _editTeks(l),
              icon: const Icon(Icons.edit),
              label: const Text('Ubah teks')),
        ]);
    }
  }

  Widget _tombolKecil(IconData ikon, VoidCallback aksi) {
    final l = (_pilih >= 0 && _pilih < _lapisan.length)
        ? _lapisan[_pilih]
        : null;
    final s = l?.skala ?? 1;
    final p = l?.putar ?? 0;
    return Transform.rotate(
      angle: -p,
        child: Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (_) => aksi(),
      child: Container(
        width: 44,
        height: 44,
        decoration: const BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          boxShadow: [BoxShadow(color: Colors.black38, blurRadius: 4)],
        ),
        child: Icon(ikon, size: 20, color: Colors.black87),
      ),
    ));
  }
    Widget _teksWidget2(LapisanTeks l, bool terpilih, double lebarKanvas) {
    final gaya = _font[l.font]().copyWith(
      fontSize: 42 * l.skala,
      height: l.spasiBaris,
      letterSpacing: l.spasiHuruf * l.skala,
      fontWeight: l.tebal ? FontWeight.w900 : FontWeight.w500,
      fontStyle: l.miring ? FontStyle.italic : FontStyle.normal,
      decoration: TextDecoration.combine([
        if (l.garisBawah) TextDecoration.underline,
        if (l.coret) TextDecoration.lineThrough,
      ]),
      decorationColor: l.warna,
      color: l.gradasi ? Colors.white : l.warna,
      shadows: [
  if (l.bayangan) Shadow(color: Colors.black54, blurRadius: 6 * l.skala, offset: Offset(2 * l.skala, 2 * l.skala)),
  for (var i = 1; i <= l.dalam3d; i++) Shadow(color: l.warna3d, offset: Offset(i * l.skala, i * l.skala)),
],
    );
    final rataTeks = l.rata == 0 ? TextAlign.left : (l.rata == 2 ? TextAlign.right : TextAlign.center);
      Widget buatTeks(LapisanTeks l, TextStyle gaya) {
  if (l.lengkung == 0) {
    return Text(l.teks, textAlign: rataTeks, style: gaya);
  }
  final huruf = l.teks.split('');
  return Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (var i = 0; i < huruf.length; i++)
        Builder(builder: (_) {
          final t = i - (huruf.length - 1) / 2;
          return Transform.translate(
            offset: Offset(0, t * t * l.lengkung * 2.5),
            child: Transform.rotate(
              angle: t * l.lengkung * 0.12,
              child: Text(huruf[i], style: gaya),
            ),
          );
        }),
    ],
  );
}
    Widget isi = Stack(children: [
      if (l.tebalGaris > 0)
        buatTeks(l, gaya.copyWith(
          foreground: Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = l.tebalGaris * l.skala
            ..color = l.garis,
        )),
      buatTeks(l, gaya),
    ]);
    if (l.gradasi) {
      isi = ShaderMask(
        shaderCallback: (r) => LinearGradient(colors: [l.warna, l.warna2]).createShader(r),
        blendMode: BlendMode.srcIn,
        child: isi,
      );
    }
    return Opacity(
      opacity: l.opasitas,
      child: Container(
        constraints: BoxConstraints(
  maxWidth: l.lebar * lebarKanvas * l.skala,
),
        padding: EdgeInsets.symmetric(
          horizontal: l.jarakLatar * l.skala,
          vertical: l.jarakLatar * 0.6 * l.skala,
        ),
        decoration: BoxDecoration(
          color: l.latar,
          borderRadius: BorderRadius.circular(l.lengkungLatar * l.skala),
                    border: (terpilih && !_menyimpan) ? Border.all(color: Colors.cyanAccent, width: 1.5) : null,
        ),
        child: isi,
      ),
    );
  }
  
Future<void> _pilihPotong() async {
  final ukuran = _ukuranGambar;
  if (ukuran == null) return;
  final hasil = await Navigator.push<HasilPotong>(
    context,
    MaterialPageRoute(
      builder: (_) => HalamanPotong(data: _data, ukuran: ukuran),
    ),
  );
  if (hasil == null || !mounted) return;
  setState(() {
    _data = hasil.data;
    _ukuranGambar = hasil.ukuran;
    _rasioPotong = null;
  });
}

Future<void> _pilihFilter() async {
  final pilihan = <String, List<double>?>{
    'Asli': null,
    'Hitam-putih': [0.33,0.33,0.33,0,0, 0.33,0.33,0.33,0,0, 0.33,0.33,0.33,0,0, 0,0,0,1,0],
    'Hangat': [0.39,0.77,0.19,0,0, 0.35,0.69,0.17,0,0, 0.27,0.53,0.13,0,0, 0,0,0,1,0],
    'Dingin': [0.9,0,0,0,0, 0,1,0,0,0, 0,0,1.15,0,0, 0,0,0,1,0],
    'Cerah': [1.2,0,0,0,-10, 0,1.2,0,0,-10, 0,0,1.2,0,-10, 0,0,0,1,0],
  };
  await showModalBottomSheet<void>(
    context: context,
    builder: (c) => SafeArea(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        for (final e in pilihan.entries)
          ListTile(
            title: Text(e.key),
            trailing: _filter == e.value
                ? const Icon(Icons.check) : null,
            onTap: () {
              setState(() => _filter = e.value);
              Navigator.pop(c);
            },
          ),
      ]),
    ),
  );
}
  @override
  Widget build(BuildContext context) {
    final rasio = _rasioPotong ??
      (_ukuranGambar == null
        ? 1.0
        : _ukuranGambar!.width / _ukuranGambar!.height);
    final tab = [
      (Icons.auto_awesome, 'Gaya'),
      (Icons.font_download, 'Font'),
      (Icons.palette, 'Warna'),
      (Icons.border_color, 'Garis'),
      (Icons.blur_on, 'Bayangan'),
      (Icons.format_bold, 'Format'),
      (Icons.format_color_fill, 'Latar'),
      (Icons.format_line_spacing, 'Spasi'),
      (Icons.open_with, 'Posisi'),
    ];
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: const Text('Edit Teks'),
        actions: [
          IconButton(tooltip: 'Potong', icon: const Icon(Icons.crop), onPressed: _pilihPotong),
          IconButton(tooltip: 'Filter', icon: const Icon(Icons.auto_fix_high), onPressed: _pilihFilter),
          IconButton(tooltip: 'Simpan', icon: const Icon(Icons.check), onPressed: _simpan),
        ],
      ),
      body: Column(children: [
        Expanded(
          child: Center(
            child: AspectRatio(
              aspectRatio: rasio,
              child: LayoutBuilder(builder: (_, c) {
                _lebarKanvas = c.maxWidth;
                return RepaintBoundary(
                  key: _kunci,
                  child: Stack(fit: StackFit.expand, children: [
                    Opacity(
                      opacity: _sembunyi ? 0 : 1,
                      child: ColorFiltered(
  colorFilter: ColorFilter.matrix(_filter ??
      const [1,0,0,0,0, 0,1,0,0,0, 0,0,1,0,0, 0,0,0,1,0]),
  child: Image.memory(_data, fit: BoxFit.cover),
)),
                    for (var i = 0; i < _lapisan.length; i++)
                      Positioned(
                        left: _lapisan[i].x * c.maxWidth,
                        top: _lapisan[i].y * c.maxHeight,
                        child: FractionalTranslation(
                          translation: const Offset(-0.5, -0.5),
                          child: Transform.rotate(
                            angle: _lapisan[i].putar,
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => setState(() => _pilih = i),
                            onDoubleTap: () {
                              setState(() => _pilih = i);
                              _editTeks(_lapisan[i]);
                            },
                            onScaleStart: (_) {
                              _pilih = i;
                              _skalaAwal = _lapisan[i].skala;
                              _putarAwal = _lapisan[i].putar;
                            },
                            onScaleUpdate: (d) => setState(() {
                              final l = _lapisan[i];
                              l.x = (l.x + d.focalPointDelta.dx / c.maxWidth)
                                  .clamp(0, 1);
                              l.y = (l.y + d.focalPointDelta.dy / c.maxHeight)
                                  .clamp(0, 1);
                              l.skala = (_skalaAwal * d.scale).clamp(0.3, 5);
                              l.putar = _putarAwal + d.rotation;
                            }),
                            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Padding(
                  padding: const EdgeInsets.all(28),
                  child: widgetTeks(_lapisan[i], c.maxWidth, terpilih: i == _pilih, tampilBingkai: !_menyimpan),
                ),
                        if (i == _pilih && !_menyimpan) ...[
                  Positioned(
                    left: 14,
                    top: 14,
                    child: _tombolKecil(Icons.close, () {
                      setState(() {
                        _lapisan.removeAt(i);
                        if (_pilih >= _lapisan.length) {
                          _pilih = _lapisan.length - 1;
                        }
                      });
                    }),
                  ),
                  Positioned(
                    right: 14,
                    top: 14,
                    child: _tombolKecil(Icons.content_copy, () {
                      setState(() {
                        _lapisan.insert(i + 1, _lapisan[i].salin());
                        _pilih = i + 1;
                      });
                    }),
                  ),
                  Positioned(
                    left: 14,
                    bottom: 14,
                    child: _tombolKecil(Icons.keyboard, () {
                      setState(() => _pilih = i);
                      _editTeks(_lapisan[i]);
                    }),
                  ),
                  Positioned(
                    right: 14,
                    bottom: 14,
                    child: GestureDetector(
  behavior: HitTestBehavior.opaque,
  onPanUpdate: (d) {
    setState(() => _lapisan[i].putar +=
        (d.delta.dy - d.delta.dx) * 0.01);
  },
  child: _tombolKecil(Icons.rotate_right, () {}),
),
                    ),
                ],
              ],
            ),
                            ),
                          ),
                        ),
                      ),
                  ]),
                );
              }),
            ),
          ),
        ),
        SizedBox(height: 120, child: Center(child: _panel())),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            IconButton(
                icon: const Icon(Icons.add),
                tooltip: 'Teks',
                onPressed: () => setState(() {
                      _lapisan.add(LapisanTeks());
                      _pilih = _lapisan.length - 1;
                    })),
            for (var i = 0; i < tab.length; i++)
              InkWell(
                onTap: () => setState(() => _tab = i),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Icon(tab[i].$1,
                      color: _tab == i ? Colors.cyanAccent : Colors.white),
                  Text(tab[i].$2,
                      style: TextStyle(
                          fontSize: 11,
                          color:
                              _tab == i ? Colors.cyanAccent : Colors.white)),
                ]),
              ),
            IconButton(
                icon: const Icon(Icons.delete),
                onPressed: _lapisan.isEmpty
                    ? null
                    : () => setState(() {
                          _lapisan.removeAt(_pilih);
                          _pilih = 0;
                        })),
          ],
        ),
        const SizedBox(height: 10),
      ]),
    );
  }
}
