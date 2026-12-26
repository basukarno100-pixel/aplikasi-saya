import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

class HasilPotong {
  final Uint8List data;
  final Size ukuran;
  const HasilPotong(this.data, this.ukuran);
}

class HalamanPotong extends StatefulWidget {
  final Uint8List data;
  final Size ukuran;
  const HalamanPotong({super.key, required this.data, required this.ukuran});

  @override
  State<HalamanPotong> createState() => _HalamanPotongState();
}

class _HalamanPotongState extends State<HalamanPotong> {
  Rect _kotak = const Rect.fromLTRB(0.05, 0.05, 0.95, 0.95);
  bool _proses = false;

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

  Future<void> _selesai() async {
    if (_proses) return;
    setState(() => _proses = true);
    final codec = await ui.instantiateImageCodec(widget.data);
    final frame = await codec.getNextFrame();
    final gambar = frame.image;
    final src = Rect.fromLTRB(
      _kotak.left * gambar.width,
      _kotak.top * gambar.height,
      _kotak.right * gambar.width,
      _kotak.bottom * gambar.height,
    );
    final lebar = math.max(1, src.width.round());
    final tinggi = math.max(1, src.height.round());
    final perekam = ui.PictureRecorder();
    final kanvas = Canvas(perekam);
    kanvas.drawImageRect(
      gambar,
      src,
      Rect.fromLTWH(0, 0, lebar.toDouble(), tinggi.toDouble()),
      Paint(),
    );
    final hasil = await perekam.endRecording().toImage(lebar, tinggi);
    final byte = await hasil.toByteData(format: ui.ImageByteFormat.png);
    if (!mounted || byte == null) return;
    Navigator.pop(
      context,
      HasilPotong(byte.buffer.asUint8List(), Size(lebar.toDouble(), tinggi.toDouble())),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text('Potong'),
        actions: [
          IconButton(
            icon: _proses
                ? const SizedBox(
                    width: 20, height: 20,
                    child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                  )
                : const Icon(Icons.check),
            onPressed: _selesai,
          ),
        ],
      ),
      body: LayoutBuilder(
        builder: (_, c) {
          final skala = math.min(
            c.maxWidth / widget.ukuran.width,
            c.maxHeight / widget.ukuran.height,
          );
          final tampil = Size(widget.ukuran.width * skala, widget.ukuran.height * skala);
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
                child: Image.memory(widget.data, fit: BoxFit.fill),
              ),
              Positioned.fill(
                child: CustomPaint(painter: _PelukisKotak(kotakPx)),
              ),
              Positioned(
                left: kotakPx.left + 24, top: kotakPx.top + 24,
                width: math.max(0, kotakPx.width - 48),
                height: math.max(0, kotakPx.height - 48),
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onPanUpdate: (d) => _geserKotak(d.delta, tampil),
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
