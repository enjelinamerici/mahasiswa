import 'package:flutter/material.dart';

/// Tampilan pesan error dengan tombol "Coba lagi". Dipakai bersama oleh banyak halaman.
class PesanError extends StatelessWidget {
  final String pesan;
  final VoidCallback ulangi;
  const PesanError({super.key, required this.pesan, required this.ulangi});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 48),
            const SizedBox(height: 12),
            Text(pesan, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton(onPressed: ulangi, child: const Text('Coba lagi')),
          ],
        ),
      ),
    );
  }
}
