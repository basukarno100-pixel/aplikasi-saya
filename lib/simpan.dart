import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<bool> keSdCard() async {
  final p = await SharedPreferences.getInstance();
  return p.getBool('ke_sd') ?? false;
}

Future<void> setKeSdCard(bool v) async {
  final p = await SharedPreferences.getInstance();
  await p.setBool('ke_sd', v);
}

Future<bool> adaSdCard() async {
  final d = await getExternalStorageDirectories(
      type: StorageDirectory.pictures);
  return d != null && d.length > 1;
}

Future<bool> simpanEditan(File f, String nama) async {
  if (await keSdCard()) {
    final d = await getExternalStorageDirectories(
        type: StorageDirectory.pictures);
    if (d != null && d.length > 1) {
      final folder = Directory('${d[1].path}/Editanku');
      await folder.create(recursive: true);
      await f.copy('${folder.path}/$nama');
      return true;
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
