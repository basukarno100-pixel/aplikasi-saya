import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:pro_video_editor/pro_video_editor.dart' as pve;
import 'package:video_player/video_player.dart';

import 'simpan.dart';

class EditorVideo extends StatefulWidget {
  final File berkas;
  const EditorVideo({super.key, required this.berkas});

  @override
  State<EditorVideo> createState() => _EditorVideoState();
}

class _EditorVideoState extends State<EditorVideo> {
  VideoPlayerController? _kontrol;
  double _mulai = 0;
  double _selesai = 1;
  bool _suara = true;
  bool _proses = false;

  @override
  void initState() {
    super.initState();
    _kontrol = VideoPlayerController.file(widget.berkas)
      ..initialize().then((_) {
        if (mounted) setState(() {});
      });
  }

  @override
  void dispose() {
    _kontrol?.dispose();
    super.dispose();
  }

  String _format(Duration d) {
    final m = d.inMinutes.toString().padLeft(2, '0');
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  Future<void> _simpan() async {
    final durasi = _kontrol!.value.duration;
    await _kontrol!.pause();
    setState(() => _proses = true);
    try {
      final dir = await getTemporaryDirectory();
      final nama = 'edit_${DateTime.now().millisecondsSinceEpoch}.mp4';
      final keluaran = File('${dir.path}/$nama');
      final data = pve.VideoRenderData(
        video: pve.EditorVideo.file(widget.berkas),
        enableAudio: _suara,
        startTime: durasi * _mulai,
        endTime: durasi * _selesai,
      );
      await pve.ProVideoEditor.instance
          .renderVideoToFile(keluaran.path, data);
      final hasil = await PhotoManager.editor.saveVideo(
        keluaran,
        title: nama,
        relativePath: 'Movies/Editanku',
      );
      if (!mounted) return;
      if (hasil != null) {
        Navigator.pop(context, true);
      } else {
        errorTerakhir = 'Galeri menolak menyimpan video';
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gagal menyimpan video')),
        );
      }
    } catch (e) {
      errorTerakhir = e.toString();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _proses = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final kontrol = _kontrol;
    final siap = kontrol != null && kontrol.value.isInitialized;
    final durasi = siap ? kontrol.value.duration : Duration.zero;
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text('Edit Video'),
        actions
