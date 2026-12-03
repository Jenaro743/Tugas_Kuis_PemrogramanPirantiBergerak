import 'package:cross_file/cross_file.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

class MikrofonPage extends StatefulWidget {
  const MikrofonPage({super.key});

  @override
  State<MikrofonPage> createState() => _MikrofonPageState();
}

class _MikrofonPageState extends State<MikrofonPage> {
  late final AudioRecorder _audioRecorder;
  bool _isRecording = false;
  bool _isBusy = false;
  String? _filePath;
  String _statusText = 'Siap merekam suara';

  @override
  void initState() {
    super.initState();
    _audioRecorder = AudioRecorder();
  }

  @override
  void dispose() {
    _audioRecorder.dispose();
    super.dispose();
  }

  Future<void> _toggleRekam() async {
    if (_isBusy) return;
    setState(() => _isBusy = true);

    try {
      if (_isRecording) {
        final path = await _audioRecorder.stop();
        if (!mounted) return;
        if (path == null || path.isEmpty) {
          setState(() {
            _isRecording = false;
            _statusText = 'File rekaman tidak berhasil dibuat.';
          });
          return;
        }

        final filename = 'rekaman_${DateTime.now().millisecondsSinceEpoch}.wav';
        final savedPath = kIsWeb
            ? await _unduhRekaman(path, filename)
            : path;
        setState(() {
          _isRecording = false;
          _filePath = savedPath;
          _statusText = 'Rekaman selesai disimpan!';
        });
      } else {
        if (!await _audioRecorder.hasPermission()) {
          if (!mounted) return;
          setState(
            () => _statusText = kIsWeb
                ? 'Izin mikrofon ditolak. Izinkan mikrofon untuk situs ini di Chrome/Edge, lalu coba lagi.'
                : 'Izin mikrofon ditolak. Periksa izin mikrofon di pengaturan perangkat.',
          );
          return;
        }

        const config = RecordConfig(encoder: AudioEncoder.wav);
        if (!await _audioRecorder.isEncoderSupported(config.encoder)) {
          throw StateError('Format WAV tidak didukung pada perangkat ini.');
        }

        final filename = 'rekaman_${DateTime.now().millisecondsSinceEpoch}.wav';
        final path = kIsWeb
            ? ''
            : '${(await getApplicationDocumentsDirectory()).path}/$filename';

        await _audioRecorder.start(config, path: path);
        if (!mounted) return;
        setState(() {
          _isRecording = true;
          _filePath = null;
          _statusText = 'Sedang merekam suara...';
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _statusText = 'Error mikrofon: $e');
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<String> _unduhRekaman(String path, String filename) async {
    await XFile(
      path,
      mimeType: 'audio/wav',
      name: filename,
    ).saveTo(filename);
    return 'Diunduh oleh browser (periksa folder Unduhan): $filename';
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: _isRecording ? Colors.red[50] : Colors.grey[100],
              border: Border.all(
                color: _isRecording ? Colors.red : Colors.blue,
                width: 2,
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                Icon(
                  _isRecording ? Icons.mic : Icons.mic_none,
                  size: 64,
                  color: _isRecording ? Colors.red : Colors.blue,
                ),
                const SizedBox(height: 12),
                Text(
                  _statusText,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                if (_filePath != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    'Lokasi File:\n$_filePath',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 12, color: Colors.black54),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: _isBusy ? null : _toggleRekam,
            style: ElevatedButton.styleFrom(
              backgroundColor: _isRecording ? Colors.red : Colors.blue,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
            icon: Icon(_isRecording ? Icons.stop : Icons.fiber_manual_record),
            label: Text(
              _isBusy
                  ? 'Memproses...'
                  : _isRecording
                      ? 'Stop Rekam'
                      : 'Mulai Rekam',
            ),
          ),
        ],
      ),
    );
  }
}
