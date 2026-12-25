import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/material.dart';

Future<bool> keSdCard() async {
  final p = await SharedPreferences.getInstance();
  return p.getBool('ke_sd') ?? false;
}

Future<void> setKeSdCard(bool v) async {
  final p = await SharedPreferences.getInstance();
  await p.setBool('ke_sd', v);
}

Future<Directory?> folderSd() async {
  try {
    final dirs = await getExternalStorageDirectories();
    if (dirs == null) return null;
        errorTerakhir = dirs.map((d) => d.path).join(' | ');
    for (final d in dirs) {
      if (d.path.contains('-')) {
        return Directory('${d.path}/PictMemeEditan');
      }
    }
        for (final e in Directory('/storage').listSync()) {
      if (e.path.contains('-')) {
   final f = Directory('${e.path}/Android/data/com.example.galeri_offline/files/PictMemeEditan');
        await f.create(recursive: true);
        return f;
      }
    }
  } catch (e) {
    errorTerakhir = '$e';
  }
  return null;
}

String? errorTerakhir;
Future<bool> adaSdCard() async => await folderSd() != null;

Future<bool> simpanEditan(File f, String nama) async {
  if (await keSdCard()) {
    final folder = await folderSd();
    try {
      if (folder != null) {
        await folder.create(recursive: true);
        await f.copy('${folder.path}/$nama');
        return true;
      }
      errorTerakhir = 'folder SD null';
    } catch (e) {
      errorTerakhir = '$e';
    }
    return false;
  }
  await PhotoManager.editor.saveImageWithPath(
    f.path,
    title: nama,
    relativePath: 'Pictures/Editanku',
  );
  return true;
}

Future<void> dialogSimpan(BuildContext context) async {
  var sd = await keSdCard();
  final ada = await adaSdCard();
  if (!context.mounted) return;
  await showDialog(
    context: context,
    builder: (c) => StatefulBuilder(
      builder: (c, setState) => AlertDialog(
        title: const Text('Simpan editan ke'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            RadioListTile<bool>(
              value: false,
              groupValue: sd,
              title: const Text('Memori internal'),
              subtitle: const Text('Pictures/Editanku'),
              onChanged: (v) async {
                await setKeSdCard(false);
                setState(() => sd = false);
              },
            ),
            RadioListTile<bool>(
              value: true,
              groupValue: sd,
              title: const Text('Kartu SD'),
              subtitle: Text(ada ? 'Folder Editanku di SD' : (errorTerakhir?? 'SD tidak terdeteksi')),
              onChanged: ada
                  ? (v) async {
                      await setKeSdCard(true);
                      setState(() => sd = true);
                    }
                  : null,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: const Text('Tutup'),
          ),
        ],
      ),
    ),
  );
}
