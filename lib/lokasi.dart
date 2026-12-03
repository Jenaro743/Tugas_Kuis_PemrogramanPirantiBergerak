import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

class LokasiPage extends StatefulWidget {
  const LokasiPage({super.key});

  @override
  State<LokasiPage> createState() => _LokasiPageState();
}

class _LokasiPageState extends State<LokasiPage> {
  String _statusLokasi = 'Tekan tombol untuk mendeteksi lokasi';
  String _latitude = '-';
  String _longitude = '-';
  bool _isLoading = false;

  Future<void> _dapatkanLokasi() async {
    if (_isLoading) return;
    setState(() {
      _isLoading = true;
      _statusLokasi = 'Mencari koordinat GPS...';
    });

    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (!mounted) return;
        setState(() => _statusLokasi = 'Layanan GPS (Location) mati. Harap aktifkan.');
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          if (!mounted) return;
          setState(() => _statusLokasi = 'Izin lokasi ditolak oleh pengguna.');
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        if (!mounted) return;
        setState(
          () => _statusLokasi = 'Izin lokasi ditolak permanen. Ubah di Pengaturan HP.',
        );
        return;
      }

      Position position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );

      if (!mounted) return;
      setState(() {
        _latitude = position.latitude.toString();
        _longitude = position.longitude.toString();
        _statusLokasi = 'Lokasi berhasil ditemukan!';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _statusLokasi = 'Terjadi kesalahan: $e';
      });
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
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
              color: Colors.blue[50],
              border: Border.all(color: Colors.blue, width: 2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                const Icon(Icons.location_pin, size: 64, color: Colors.red),
                const SizedBox(height: 12),
                Text(
                  _statusLokasi,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontWeight: FontWeight.w500),
                ),
                const Divider(height: 24),
                Text('Latitude : $_latitude', style: const TextStyle(fontSize: 16)),
                const SizedBox(height: 4),
                Text('Longitude : $_longitude', style: const TextStyle(fontSize: 16)),
              ],
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: _isLoading ? null : _dapatkanLokasi,
            icon: _isLoading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.my_location),
            label: Text(_isLoading ? 'Memproses...' : 'Cek Lokasi Sekarang'),
          ),
        ],
      ),
    );
  }
}
