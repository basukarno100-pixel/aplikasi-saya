import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:pro_video_editor/pro_video_editor.dart' as pve;
import 'package:video_player/video_player.dart';
import 'dart:typed_data';
import 'editor_teks.dart';

class EditorVideo extends StatefulWidget {
  final File berkas;
  const EditorVideo({super.key, required this.berkas});

  @override
  State<EditorVideo> createState() => _EditorVideoState();
}

class _EditorVideoState extends State<EditorVideo> {
  late final VideoPlayerController pemutar;
  Rect _kotak = const Rect.fromLTRB(0.05, 0.05, 0.95, 0.95);
  RangeValues? _trim;
  bool _siap = false;
  bool _proses = false;
  Uint8List? _overlay;
    RangeValues? _waktuTeks;
  int _gerak = 0; // 0 diam, 1 gulir, 2 hujan

  @override
  void initState() {
    super.initState();
    pemutar = VideoPlayerController.file(widget.berkas);
    pemutar.initialize().then((_) {
      if (!mounted) return;
      setState(() {
        _siap = true;
        _trim = RangeValues(0, pemutar.value.duration.inMilliseconds / 1000);
        _waktuTeks = _trim;
      });
      pemutar.setLooping(true);
      pemutar.play();
    });
    pemutar.addListener(_jagaTrim);
  }

  void _jagaTrim() {
    final t = _trim;
    if (t == null || !pemutar.value.isPlaying) return;
    if (pemutar.value.position.inMilliseconds / 1000 >= t.end) {
      pemutar.seekTo(Duration(milliseconds: (t.start * 1000).round()));
    }
  }

  @override
  void dispose() {
    pemutar.removeListener(_jagaTrim);
    pemutar.dispose();
    super.dispose();
  }

  void _geserSudut(int sudut, Offset d, Size tampil) {
    var l = _kotak.left, t = _kotak.top, r = _kotak.right, b = _kotak.bottom;
    final dx = d.dx / tampil.width, dy = d.dy / tampil.height;
    if (sudut == 0 || sudut == 2) l = (l + dx).clamp(0.0, r - 0.1);
    if (sudut == 1 || sudut == 3) r = (r + dx).clamp(l + 0.1, 1.0);
    if (sudut == 0 || sudut == 1) t = (t + dy).clamp(0.0, b - 0.1);
    if (sudut == 2 || sudut == 3) b = (b + dy).clamp(t + 0.1, 1.0);
    setState(() => _kotak = Rect.fromLTRB(l, t, r, b));
  }

  void _geserKotak(Offset d, Size tampil) {
    final dx = d.dx / tampil.width, dy = d.dy / tampil.height;
    final l = (_kotak.left + dx).clamp(0.0, 1 - _kotak.width);
    final t = (_kotak.top + dy).clamp(0.0, 1 - _kotak.height);
    setState(() => _kotak = Rect.fromLTWH(l, t, _kotak.width, _kotak.height));
  }

  String _detik(double s) =>
      '${s.floor() ~/ 60}:${(s.floor() % 60).toString().padLeft(2, '0')}';

    Future<void> _editTeks() async {
    final mentah = pemutar.value.size;
    final ukuran = pemutar.value.rotationCorrection % 180 == 0
    ? mentah
    : Size(mentah.height, mentah.width);
    if (ukuran.width == 0) return;
    final skala = ukuran.width > 1080 ? 1080 / ukuran.width : 1.0;
    final frame =
        await pve.ProVideoEditor.instance.getSingleThumbnail(
      pve.SingleThumbnailConfigs(
        video: pve.EditorVideo.file(widget.berkas),
        outputSize: Size(ukuran.width * skala, ukuran.height * skala),
        position: pve.ThumbnailPosition.first,
      ),
    );
    if (frame == null || !mounted) return;
    final hasil = await Navigator.push<Uint8List>(
      context,
      MaterialPageRoute(
        builder: (_) => EditorTeks(data: frame, overlay: true),
      ),
    );
    if (hasil != null && mounted) {
      setState(() => _overlay = hasil);
    }
  }
  Future<void> _ekspor() async {
    if (_proses || _trim == null) return;
    setState(() => _proses = true);
    await pemutar.pause();
    try {
      final mentah = pemutar.value.size;
      final ukuran = pemutar.value.rotationCorrection % 180 == 0
    ? mentah
    : Size(mentah.height, mentah.width);
      int genap(double v) => math.max(2, (v.round() ~/ 2) * 2);
      final putar = pemutar.value.rotationCorrection;
      final kotakMentah = switch (putar) {
     90 => Rect.fromLTWH(_kotak.top, 1 - _kotak.right, _kotak.height, _kotak.width),
     270 => Rect.fromLTWH(1 - _kotak.bottom, _kotak.left, _kotak.height, _kotak.width),
     180 => Rect.fromLTWH(1 - _kotak.right, 1 - _kotak.bottom, _kotak.width, _kotak.height),
  _ => _kotak,
};
      final data = pve.VideoRenderData(
        videoSegments: [pve.VideoSegment(video: pve.EditorVideo.file(widget.berkas))],
        startTime: Duration(milliseconds: (_trim!.start * 1000).round()),
        endTime: Duration(milliseconds: (_trim!.end * 1000).round()),
        transform: pve.ExportTransform(
        x: (kotakMentah.left * mentah.width).round(),
        y: (kotakMentah.top * mentah.height).round(),
        width: genap(kotakMentah.width * mentah.width),
        height: genap(kotakMentah.height * mentah.height),
        ),
                imageLayers: _overlay == null
            ? []
            : [
                pve.ImageLayer(
                  image: pve.EditorLayerImage.memory(_overlay!),
                  offset: Offset.zero,
                  size: ukuran,
                                  startTime: Duration(
                  milliseconds: (((_waktuTeks?.start ?? _trim!.start) -
                              _trim!.start) *
                          1000)
                      .round()
                      .clamp(0, 1 << 30),
                ),
                endTime: Duration(
                  milliseconds: (((_waktuTeks?.end ?? _trim!.end) -
                              _trim!.start) *
                          1000)
                      .round()
                      .clamp(0, 1 << 30),
                ),
                keyframes: _gerak == 0
                    ? []
                    : [
                        pve.TimelineKeyframe(
                          time: Duration(
                            milliseconds:
                                (((_waktuTeks?.start ?? _trim!.start) -
                                            _trim!.start) *
                                        1000)
                                    .round()
                                    .clamp(0, 1 << 30),
                          ),
                          offset: _gerak == 1
                              ? Offset(ukuran.width, 0)
                              : Offset(0, -ukuran.height),
                          curve: pve.AnimationCurve.linear,
                        ),
                        pve.TimelineKeyframe(
                          time: Duration(
                            milliseconds:
                                (((_waktuTeks?.end ?? _trim!.end) -
                                            _trim!.start) *
                                        1000)
                                    .round()
                                    .clamp(0, 1 << 30),
                          ),
                          offset: _gerak == 1
                              ? Offset(-ukuran.width, 0)
                              : Offset(0, ukuran.height),
                          curve: pve.AnimationCurve.linear,
                        ),
                      ],
                ),
              ],
        imageBytesWithCropping: true,
      );
      final hasil = await pve.ProVideoEditor.instance.renderVideo(data);
      final sementara = File(
        '${Directory.systemTemp.path}/edit_${DateTime.now().millisecondsSinceEpoch}.mp4',
      );
      await sementara.writeAsBytes(hasil);
      await PhotoManager.editor.saveVideo(sementara);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal ekspor: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _proses = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text('${_pemutar.value.size.width.toInt()}x${_pemutar.value.size.height.toInt()} r${_pemutar.value.rotationCorrection}'),
        actions: [
          IconButton(
            icon: _proses
                ? const SizedBox(
                    width: 20, height: 20,
                    child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                  )
                : const Icon(Icons.check),
            onPressed: _siap ? _ekspor : null,
          ),
        ],
      ),
      body: !_siap
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Expanded(child: _areaVideo()),
                _areaTrim(),
              ],
            ),
    );
  }

  Widget _areaVideo() {
    final mentah = pemutar.value.size;
    final ukuran = pemutar.value.rotationCorrection % 180 == 0
    ? mentah
    : Size(mentah.height, mentah.width);
    return LayoutBuilder(
      builder: (_, c) {
        final skala = math.min(c.maxWidth / ukuran.width, c.maxHeight / ukuran.height);
        final tampil = Size(ukuran.width * skala, ukuran.height * skala);
        final asal = Offset((c.maxWidth - tampil.width) / 2, (c.maxHeight - tampil.height) / 2);
        final kotakPx = Rect.fromLTRB(
          asal.dx + _kotak.left * tampil.width,
          asal.dy + _kotak.top * tampil.height,
          asal.dx + _kotak.right * tampil.width,
          asal.dy + _kotak.bottom * tampil.height,
        );
        final sudut = [kotakPx.topLeft, kotakPx.topRight, kotakPx.bottomLeft, kotakPx.bottomRight];
        return Stack(
          children: [
            Positioned(
              left: asal.dx, top: asal.dy,
              width: tampil.width, height: tampil.height,
              child: VideoPlayer(pemutar),
            ),
           if (_overlay != null)
  Positioned(
    left: asal.dx, top: asal.dy,
    width: tampil.width, height: tampil.height,
    child: ClipRect(
      child: ValueListenableBuilder<VideoPlayerValue>(
        valueListenable: pemutar,
        builder: (context, nilai, _) {
          final detik = nilai.position.inMilliseconds / 1000;
          final mulai = _waktuTeks?.start ?? 0.0;
          final selesai =
              _waktuTeks?.end ?? nilai.duration.inMilliseconds / 1000;
          final jalan = nilai.isPlaying;
          final p = selesai > mulai
              ? ((detik - mulai) / (selesai - mulai)).clamp(0.0, 1.0)
              : 0.0;
          final geser = !jalan
              ? Offset.zero
              : _gerak == 1
                  ? Offset(tampil.width * (1 - 2 * p), 0)
                  : _gerak == 2
                      ? Offset(0, tampil.height * (-1 + 2 * p))
                      : Offset.zero;
          final kelihatan =
              !jalan || (detik >= mulai && detik <= selesai);
          return Opacity(
            opacity: kelihatan ? 1 : 0,
            child: Transform.translate(
              offset: geser,
              child: Image.memory(_overlay!, fit: BoxFit.fill),
            ),
          );
        },
      ),
    ),
  ),
            Positioned.fill(child: CustomPaint(painter: _PelukisKotak(kotakPx))),
            Positioned(
              left: kotakPx.left + 24, top: kotakPx.top + 24,
              width: math.max(0, kotakPx.width - 48),
              height: math.max(0, kotakPx.height - 48),
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onPanUpdate: (d) => _geserKotak(d.delta, tampil),
                onTap: () => setState(() =>
                    pemutar.value.isPlaying ? pemutar.pause() : pemutar.play()),
              ),
            ),
            for (var i = 0; i < 4; i++)
              Positioned(
                left: sudut[i].dx - 22, top: sudut[i].dy - 22,
                width: 44, height: 44,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onPanUpdate: (d) => _geserSudut(i, d.delta, tampil),
                  child: Center(
                    child: Container(
                      width: 18, height: 18,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.black54, width: 2),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _areaTrim() {
    final total = pemutar.value.duration.inMilliseconds / 1000;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(_detik(_trim!.start), style: const TextStyle(color: Colors.white)),
                Text('durasi ${_detik(_trim!.end - _trim!.start)}',
                    style: const TextStyle(color: Colors.white70)),
                Text(_detik(_trim!.end), style: const TextStyle(color: Colors.white)),
              ],
            ),
                        TextButton.icon(
              onPressed: _proses ? null : _editTeks,
              icon: const Icon(Icons.text_fields, color: Colors.white),
              label: Text(
                _overlay == null ? 'Tambah teks' : 'Teks terpasang, ubah',
                style: const TextStyle(color: Colors.white),
              ),
            ),
                        Wrap(
              spacing: 8,
              alignment: WrapAlignment.center,
              children: [
                for (final (i, nama) in [
                  (0, 'Diam'),
                  (1, 'Gulir'),
                  (2, 'Hujan'),
                ])
                  ChoiceChip(
                    label: Text(nama),
                    selected: _gerak == i,
                    onSelected: (_) => setState(() => _gerak = i),
                  ),
              ],
            ),
            if (_overlay != null && _waktuTeks != null) ...[
              Text(
                'Waktu teks: ${_detik(_waktuTeks!.start)} - '
                '${_detik(_waktuTeks!.end)}',
                style: const TextStyle(color: Colors.white70),
              ),
              RangeSlider(
                values: _waktuTeks!,
                min: 0,
                max: total,
                activeColor: Colors.amber,
                onChanged: (v) {
                  if (v.end - v.start < 0.5) return;
                  setState(() => _waktuTeks = v);
                },
              ),
            ],
            RangeSlider(
              values: _trim!,
              min: 0,
              max: total,
              onChanged: (v) {
                if (v.end - v.start < 0.5) return;
                setState(() => _trim = v);
              },
              onChangeEnd: (v) =>
                  pemutar.seekTo(Duration(milliseconds: (v.start * 1000).round())),
            ),
          ],
        ),
      ),
    );
  }
}

class _PelukisKotak extends CustomPainter {
  final Rect kotak;
  const _PelukisKotak(this.kotak);

  @override
  void paint(Canvas canvas, Size size) {
    final gelap = Path()
      ..addRect(Offset.zero & size)
      ..addRect(kotak)
      ..fillType = PathFillType.evenOdd;
    canvas.drawPath(gelap, Paint()..color = Colors.black54);
    final garis = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawRect(kotak, garis);
    garis.strokeWidth = 0.7;
    garis.color = Colors.white70;
    for (var i = 1; i < 3; i++) {
      final x = kotak.left + kotak.width * i / 3;
      final y = kotak.top + kotak.height * i / 3;
      canvas.drawLine(Offset(x, kotak.top), Offset(x, kotak.bottom), garis);
      canvas.drawLine(Offset(kotak.left, y), Offset(kotak.right, y), garis);
    }
  }

  @override
  bool shouldRepaint(_PelukisKotak lama) => lama.kotak != kotak;
}
