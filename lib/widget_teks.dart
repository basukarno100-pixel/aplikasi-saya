import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'lapisan_teks.dart';

final daftarFont = [
  GoogleFonts.roboto, GoogleFonts.poppins, GoogleFonts.bebasNeue,
  GoogleFonts.oswald, GoogleFonts.playfairDisplay, GoogleFonts.pacifico,
  GoogleFonts.dancingScript, GoogleFonts.permanentMarker, GoogleFonts.lobster,
  GoogleFonts.amiri, GoogleFonts.anton, GoogleFonts.luckiestGuy,
  GoogleFonts.montserrat, GoogleFonts.caveat, GoogleFonts.righteous,
  GoogleFonts.alfaSlabOne, GoogleFonts.archivoBlack, GoogleFonts.inter,
  GoogleFonts.openSans, GoogleFonts.lato, GoogleFonts.raleway,
  GoogleFonts.nunito, GoogleFonts.quicksand, GoogleFonts.comfortaa,
  GoogleFonts.fredoka, GoogleFonts.bangers, GoogleFonts.amaticSc,
  GoogleFonts.satisfy, GoogleFonts.greatVibes, GoogleFonts.cinzel,
  GoogleFonts.merriweather, GoogleFonts.scheherazadeNew, GoogleFonts.cairo,
  GoogleFonts.tajawal, GoogleFonts.almarai, GoogleFonts.arefRuqaa,
  GoogleFonts.lateef, GoogleFonts.reemKufi,
];

Widget widgetTeks(LapisanTeks l, double lebarKanvas,
    {bool terpilih = false, bool tampilBingkai = true}) {
  final dasar = daftarFont[l.font](
    fontSize: 42 * l.skala,
    fontWeight: l.tebal ? FontWeight.bold : FontWeight.normal,
    fontStyle: l.miring ? FontStyle.italic : FontStyle.normal,
    height: l.spasiBaris,
    letterSpacing: l.spasiHuruf * l.skala,
    decoration: TextDecoration.combine([
      if (l.garisBawah) TextDecoration.underline,
      if (l.coret) TextDecoration.lineThrough,
    ]),
    decorationColor: l.warna,
    shadows: l.bayangan
        ? [Shadow(color: Colors.black54, blurRadius: 4 * l.skala,
            offset: Offset(2 * l.skala, 2 * l.skala))]
        : null,
  );
  final gaya = dasar.copyWith(color: l.warna);
  final rata = [TextAlign.left, TextAlign.center, TextAlign.right][l.rata];

  Widget buatTeks(TextStyle s) {
    if (l.lengkung.abs() < 0.05) {
      return Text(l.teks, textAlign: rata, style: s);
    }
    final huruf = l.teks.split('');
    final tengah = (huruf.length - 1) / 2;
    return Wrap(
      alignment: WrapAlignment.center,
      children: [
        for (int i = 0; i < huruf.length; i++)
          Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..translate(0.0, -l.lengkung * 2.2 * l.skala *
                  (1 - math.pow((i - tengah) / (tengah == 0 ? 1 : tengah), 2)))
              ..rotateZ((i - tengah) * l.lengkung * 0.04),
            child: Text(huruf[i] == ' ' ? '\u00A0' : huruf[i], style: s),
          ),
      ],
    );
  }

  Widget isi = Stack(
    children: [
      for (int i = l.dalam3d.round(); i >= 1; i--)
        Transform.translate(
          offset: Offset(i * l.skala, i * l.skala),
          child: buatTeks(dasar.copyWith(color: l.warna3d)),
        ),
      if (l.tebalGaris > 0)
        buatTeks(dasar.copyWith(
          foreground: Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = l.tebalGaris * l.skala
            ..color = l.garis,
        )),
      buatTeks(gaya),
    ],
  );

  if (l.gradasi) {
    isi = ShaderMask(
      shaderCallback: (r) =>
          LinearGradient(colors: [l.warna, l.warna2]).createShader(r),
      blendMode: BlendMode.srcIn,
      child: isi,
    );
  }

  return Opacity(
    opacity: l.opasitas,
    child: Container(
      constraints: BoxConstraints(maxWidth: l.lebar * lebarKanvas * l.skala),
      padding: EdgeInsets.symmetric(
        horizontal: l.jarakLatar * l.skala,
        vertical: l.jarakLatar * 0.6 * l.skala,
      ),
      decoration: BoxDecoration(
        color: l.latar,
        borderRadius: BorderRadius.circular(l.lengkungLatar * l.skala),
        border: (terpilih && tampilBingkai)
            ? Border.all(color: Colors.cyanAccent, width: 1.5)
            : null,
      ),
      child: isi,
    ),
  );
}
