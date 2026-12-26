import 'dart:io';
import 'package:photo_manager/photo_manager.dart';
import 'package:flutter/material.dart';

String? errorTerakhir;

Future<bool> simpanEditan(File f, String nama) async {
  try {
    await PhotoManager.editor.saveImageWithPath(
      f.path,
      title: nama,
      relativePath: 'Pictures/Editanku',
    );
    return true;
  } catch (e) {
    errorTerakhir = '$e';
    return false;
  }
}

Future<void> dialogSimpan(BuildContext context) async {
  await showDialog(
    context: context,
    builder: (c) => AlertDialog(
      title: const Text('Simpan editan ke'),
      content: const Text('Memori internal\nPictures/Editanku'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(c),
          child: const Text('Tutup'),
        ),
      ],
    ),
  );
}
