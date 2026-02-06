import 'package:flutter/material.dart';

// ekleme ekrani
class AddScreen extends StatelessWidget {
  const AddScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1E1E2E),
      appBar: AppBar(
        backgroundColor: const Color(0xFF2D2D44),
        title: const Text('Ekle'),
      ),
      body: const Center(
        child: Text('Ekle', style: TextStyle(color: Colors.white)),
      ),
    );
  }
}
