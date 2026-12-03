import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

class KameraPage extends StatefulWidget {
  const KameraPage({super.key});

  @override
  State<KameraPage> createState() => _KameraPageState();
}

class _KameraPageState extends State<KameraPage> {
  CameraController? _cameraController;
  final List<CameraDescription> _cameras = [];
  XFile? _imageFile;
  String? _selectedCameraName;
  String? _savedPath;
  String? _errorMessage;
  bool _isStartingCamera = false;
  bool _isTakingPicture = false;
  bool _isChangingVideoState = false;

  Future<void> _bukaKamera() async {
    setState(() {
      _isStartingCamera = true;
      _errorMessage = null;
    });

    CameraController? controller;
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        throw StateError('Tidak ada kamera yang terdeteksi.');
      }

      final selectedCamera = cameras.firstWhere(
        (camera) => camera.name == _selectedCameraName,
        orElse: () => cameras.first,
      );
      if (mounted) {
        setState(() {
          _cameras
            ..clear()
            ..addAll(cameras);
          _selectedCameraName = selectedCamera.name;
        });
      }

      controller = CameraController(
        selectedCamera,
        ResolutionPreset.medium,
        enableAudio: false,
      );
      await controller.initialize();

      if (!mounted) {
        await controller.dispose();
        return;
      }

      setState(() {
        _cameraController = controller;
        _savedPath = null;
        _errorMessage = null;
      });
    } catch (error) {
      await controller?.dispose();
      if (mounted) {
        _tampilkanError(_pesanErrorKamera(error));
      }
    } finally {
      if (mounted) {
        setState(() => _isStartingCamera = false);
      }
    }
  }

  Future<void> _tutupKamera() async {
    final controller = _cameraController;
    setState(() => _cameraController = null);
    await controller?.dispose();
  }

  Future<void> _ambilFoto() async {
    final controller = _cameraController;
    if (controller == null || !controller.value.isInitialized) return;

    setState(() => _isTakingPicture = true);
    try {
      final photo = await controller.takePicture();
      final filename = 'foto_${DateTime.now().millisecondsSinceEpoch}.jpg';
      String savedLocation;
      if (kIsWeb) {
        final downloadablePhoto = XFile(
          photo.path,
          mimeType: 'image/jpeg',
          name: filename,
        );
        await downloadablePhoto.saveTo(filename);
        savedLocation = 'Foto diunduh oleh browser (periksa folder Unduhan).';
      } else {
        final documentsDirectory = await getApplicationDocumentsDirectory();
        final photoDirectory =
            Directory('${documentsDirectory.path}${Platform.pathSeparator}KuisKamera');
        await photoDirectory.create(recursive: true);

        final savedFile = File(
          '${photoDirectory.path}${Platform.pathSeparator}$filename',
        );
        await File(photo.path).copy(savedFile.path);
        savedLocation = savedFile.path;
      }

      if (!mounted) return;
      setState(() {
        _imageFile = photo;
        _savedPath = savedLocation;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Foto berhasil disimpan: $savedLocation')),
      );
    } catch (error) {
      if (mounted) {
        _tampilkanError('Gagal mengambil atau menyimpan foto: $error');
      }
    } finally {
      if (mounted) setState(() => _isTakingPicture = false);
    }
  }

  Future<void> _toggleRekamVideo() async {
    if (_isChangingVideoState) return;
    setState(() => _isChangingVideoState = true);

    try {
      if (_cameraController == null) {
        await _bukaKamera();
      }

      final controller = _cameraController;
      if (controller == null || !controller.value.isInitialized) return;

      if (controller.value.isRecordingVideo) {
        final video = await controller.stopVideoRecording();
        final savedLocation = await _simpanVideo(video);
        if (!mounted) return;
        setState(() {
          _savedPath = savedLocation;
          _errorMessage = null;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Video berhasil disimpan: $savedLocation')),
        );
      } else {
        await controller.startVideoRecording();
        if (!mounted) return;
        setState(() {
          _savedPath = null;
          _errorMessage = null;
        });
      }
    } catch (error) {
      if (mounted) _tampilkanError('Gagal merekam atau menyimpan video: $error');
    } finally {
      if (mounted) setState(() => _isChangingVideoState = false);
    }
  }

  Future<String> _simpanVideo(XFile video) async {
    final extension = _ekstensiVideo(video);
    final filename = 'video_${DateTime.now().millisecondsSinceEpoch}$extension';
    final mimeType = video.mimeType ?? _mimeTypeVideo(extension);

    if (kIsWeb) {
      final downloadableVideo = XFile(
        video.path,
        mimeType: mimeType,
        name: filename,
      );
      await downloadableVideo.saveTo(filename);
      return 'Video diunduh oleh browser (periksa folder Unduhan).';
    }

    final documentsDirectory = await getApplicationDocumentsDirectory();
    final videoDirectory =
        Directory('${documentsDirectory.path}${Platform.pathSeparator}KuisKamera');
    await videoDirectory.create(recursive: true);

    final savedFile = File(
      '${videoDirectory.path}${Platform.pathSeparator}$filename',
    );
    await File(video.path).copy(savedFile.path);
    return savedFile.path;
  }

  String _ekstensiVideo(XFile video) {
    final name = video.name;
    final dotIndex = name.lastIndexOf('.');
    if (dotIndex >= 0 && dotIndex < name.length - 1) {
      return name.substring(dotIndex);
    }

    final mimeType = video.mimeType;
    if (mimeType == 'video/webm') return '.webm';
    if (mimeType == 'video/quicktime') return '.mov';
    if (mimeType == 'video/mp4') return '.mp4';
    return kIsWeb ? '.webm' : '.mp4';
  }

  String _mimeTypeVideo(String extension) {
    if (extension == '.webm') return 'video/webm';
    if (extension == '.mov') return 'video/quicktime';
    return 'video/mp4';
  }

  String _pesanErrorKamera(Object error) {
    if (error is CameraException) {
      if (error.code == 'CameraAccessDenied') {
        return kIsWeb
            ? 'Izin kamera ditolak. Izinkan kamera untuk situs ini melalui ikon gembok di Chrome/Edge, lalu coba lagi.'
            : 'Izin kamera ditolak. Aktifkan akses kamera untuk aplikasi desktop di Windows Settings > Privacy & security > Camera.';
      }
      if (error.code == 'camera_error') {
        return 'Kamera gagal dibuka. Tutup aplikasi lain yang sedang memakai kamera, lalu coba lagi. Detail: ${error.description ?? error.code}';
      }
      return 'Kamera gagal dibuka (${error.code}): ${error.description ?? 'periksa izin dan koneksi kamera.'}';
    }

    if (error is StateError) {
      return '${error.message} Pastikan kamera terpasang dan tidak sedang digunakan aplikasi lain.';
    }
    return 'Kamera gagal dibuka: $error';
  }

  void _tampilkanError(String message) {
    setState(() => _errorMessage = message);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  void dispose() {
    _cameraController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _cameraController;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: double.infinity,
            height: 280,
            decoration: BoxDecoration(
              color: Colors.grey[200],
              border: Border.all(color: Colors.blue, width: 2),
              borderRadius: BorderRadius.circular(12),
            ),
            clipBehavior: Clip.antiAlias,
            child: controller != null && controller.value.isInitialized
                ? Center(
                    child: AspectRatio(
                      aspectRatio: controller.value.aspectRatio,
                      child: CameraPreview(controller),
                    ),
                  )
                : _imageFile != null
                    ? kIsWeb
                        ? Image.network(_imageFile!.path, fit: BoxFit.cover)
                        : Image.file(File(_imageFile!.path), fit: BoxFit.cover)
                    : Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.camera_alt_outlined,
                            size: 64,
                            color: Colors.grey,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _isStartingCamera
                                ? 'Menghubungkan ke kamera...'
                                : 'Kamera belum dibuka',
                            style: const TextStyle(color: Colors.grey),
                          ),
                        ],
                      ),
          ),
          if (_savedPath != null) ...[
            const SizedBox(height: 8),
            SelectableText(
              'Tersimpan di:\n$_savedPath',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, color: Colors.black54),
            ),
          ],
          if (_errorMessage != null) ...[
            const SizedBox(height: 12),
            Text(
              _errorMessage!,
              textAlign: TextAlign.center,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
          const SizedBox(height: 24),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 12,
            runSpacing: 12,
            children: [
              if (controller == null)
                ElevatedButton.icon(
                  onPressed: _isStartingCamera ? null : _bukaKamera,
                  icon: _isStartingCamera
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.camera_alt),
                  label: Text(_isStartingCamera ? 'Menghubungkan...' : 'Aktifkan Kamera'),
                )
              else ...[
                ElevatedButton.icon(
                  onPressed: _isTakingPicture ||
                          controller.value.isRecordingVideo ||
                          _isChangingVideoState
                      ? null
                      : _ambilFoto,
                  icon: const Icon(Icons.photo_camera),
                  label: Text(_isTakingPicture ? 'Menyimpan...' : 'Ambil Foto'),
                ),
                OutlinedButton.icon(
                  onPressed: controller.value.isRecordingVideo ||
                          _isChangingVideoState
                      ? null
                      : _tutupKamera,
                  icon: const Icon(Icons.videocam_off),
                  label: const Text('Matikan Kamera'),
                ),
              ],
              OutlinedButton.icon(
                onPressed: _isStartingCamera ||
                        _isChangingVideoState ||
                        _isTakingPicture
                    ? null
                    : _toggleRekamVideo,
                icon: Icon(
                  controller?.value.isRecordingVideo == true
                      ? Icons.stop_circle
                      : Icons.videocam,
                ),
                label: Text(
                  _isChangingVideoState
                      ? 'Memproses Video...'
                      : controller?.value.isRecordingVideo == true
                          ? 'Stop Video'
                          : 'Aktifkan Video',
                ),
              ),
            ],
          ),
          if (_cameras.length > 1) ...[
            const SizedBox(height: 16),
            DropdownButton<String>(
              value: _selectedCameraName,
              hint: const Text('Pilih kamera'),
              isExpanded: true,
              items: _cameras
                  .map(
                    (camera) => DropdownMenuItem<String>(
                      value: camera.name,
                      child: Text(camera.name, overflow: TextOverflow.ellipsis),
                    ),
                  )
                  .toList(),
              onChanged: _isStartingCamera ||
                      _isChangingVideoState ||
                      controller?.value.isRecordingVideo == true
                  ? null
                  : (name) async {
                      if (name == null) return;
                      setState(() => _selectedCameraName = name);
                      if (controller != null) {
                        await _tutupKamera();
                        await _bukaKamera();
                      }
                    },
            ),
          ],
        ],
      ),
    );
  }
}
