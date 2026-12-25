import 'package:flutter/material.dart';

class LapisanTeks {
  String teks = 'Teks';
  double x = 0.5, y = 0.5, skala = 1, putar = 0, lengkung = 0;
  int font = 10;
  Color warna = Colors.yellow;
  Color garis = Colors.red;
  double tebalGaris = 6;
  bool bayangan = true;
  bool tebal = false, miring = false;
  bool garisBawah = false, coret = false;
  int rata = 1;
  double spasiHuruf = 0, spasiBaris = 1.2;
  double lebar = 0.8, tinggi = 0.2;
  Color latar = Colors.transparent;
  double lengkungLatar = 8, jarakLatar = 8;
  bool gradasi = false;
  Color warna2 = Colors.pink;
  double opasitas = 1;
  double dalam3d = 0;
  Color warna3d = Colors.black;
  double mulai = 0, selesai = 9999;

  LapisanTeks salin() => LapisanTeks()
    ..teks = teks
    ..x = (x + 0.03).clamp(0.0, 1.0)
    ..y = (y + 0.03).clamp(0.0, 1.0)
    ..skala = skala
    ..putar = putar
    ..lengkung = lengkung
    ..font = font
    ..warna = warna
    ..garis = garis
    ..tebalGaris = tebalGaris
    ..bayangan = bayangan
    ..tebal = tebal
    ..miring = miring
    ..garisBawah = garisBawah
    ..coret = coret
    ..rata = rata
    ..spasiHuruf = spasiHuruf
    ..spasiBaris = spasiBaris
    ..lebar = lebar
    ..tinggi = tinggi
    ..latar = latar
    ..lengkungLatar = lengkungLatar
    ..jarakLatar = jarakLatar
    ..gradasi = gradasi
    ..warna2 = warna2
    ..opasitas = opasitas
    ..dalam3d = dalam3d
    ..warna3d = warna3d
    ..mulai = mulai
    ..selesai = selesai;

  Map<String, dynamic> keJson() => {
    'teks': teks, 'x': x, 'y': y, 'skala': skala, 'putar': putar,
    'lengkung': lengkung, 'font': font, 'warna': warna.value,
    'garis': garis.value, 'tebalGaris': tebalGaris,
    'bayangan': bayangan, 'tebal': tebal, 'miring': miring,
    'garisBawah': garisBawah, 'coret': coret, 'rata': rata,
    'spasiHuruf': spasiHuruf, 'spasiBaris': spasiBaris,
    'lebar': lebar, 'tinggi': tinggi, 'latar': latar.value,
    'lengkungLatar': lengkungLatar, 'jarakLatar': jarakLatar,
    'gradasi': gradasi, 'warna2': warna2.value,
    'opasitas': opasitas, 'dalam3d': dalam3d,
    'warna3d': warna3d.value, 'mulai': mulai, 'selesai': selesai,
  };

  static LapisanTeks dariJson(Map<String, dynamic> j) => LapisanTeks()
    ..teks = j['teks'] ?? 'Teks'
    ..x = (j['x'] ?? 0.5).toDouble()
    ..y = (j['y'] ?? 0.5).toDouble()
    ..skala = (j['skala'] ?? 1).toDouble()
    ..putar = (j['putar'] ?? 0).toDouble()
    ..lengkung = (j['lengkung'] ?? 0).toDouble()
    ..font = j['font'] ?? 10
    ..warna = Color(j['warna'] ?? Colors.yellow.value)
    ..garis = Color(j['garis'] ?? Colors.red.value)
    ..tebalGaris = (j['tebalGaris'] ?? 6).toDouble()
    ..bayangan = j['bayangan'] ?? true
    ..tebal = j['tebal'] ?? false
    ..miring = j['miring'] ?? false
    ..garisBawah = j['garisBawah'] ?? false
    ..coret = j['coret'] ?? false
    ..rata = j['rata'] ?? 1
    ..spasiHuruf = (j['spasiHuruf'] ?? 0).toDouble()
    ..spasiBaris = (j['spasiBaris'] ?? 1.2).toDouble()
    ..lebar = (j['lebar'] ?? 0.8).toDouble()
    ..tinggi = (j['tinggi'] ?? 0.2).toDouble()
    ..latar = Color(j['latar'] ?? Colors.transparent.value)
    ..lengkungLatar = (j['lengkungLatar'] ?? 8).toDouble()
    ..jarakLatar = (j['jarakLatar'] ?? 8).toDouble()
    ..gradasi = j['gradasi'] ?? false
    ..warna2 = Color(j['warna2'] ?? Colors.pink.value)
    ..opasitas = (j['opasitas'] ?? 1).toDouble()
    ..dalam3d = (j['dalam3d'] ?? 0).toDouble()
    ..warna3d = Color(j['warna3d'] ?? Colors.black.value)
    ..mulai = (j['mulai'] ?? 0).toDouble()
    ..selesai = (j['selesai'] ?? 9999).toDouble();
}
