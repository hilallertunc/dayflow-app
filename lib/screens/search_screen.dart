import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'event_detail_screen.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = "";
  final FocusNode _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    // ekran acilinca klavye gelsin
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _focusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
        title: TextField(
          controller: _searchController,
          focusNode: _focusNode,
          onChanged: (val) {
            setState(() {
              _searchQuery = val.toLowerCase();
            });
          },
          decoration: const InputDecoration(
            hintText: "Görev veya Anı ara...",
            border: InputBorder.none,
            hintStyle: TextStyle(color: Colors.grey),
          ),
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        actions: [
          if (_searchQuery.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.close, color: Colors.grey),
              onPressed: () {
                _searchController.clear();
                setState(() {
                  _searchQuery = "";
                });
              },
            ),
        ],
      ),
      body: _searchQuery.isEmpty
          ? _buildEmptyState()
          : StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .doc(user?.uid)
            .collection('events')
            .orderBy('date', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text("Hiç kayıt bulunamadı."));
          }

          // filtreleme kelimeye gore
          final results = snapshot.data!.docs.where((doc) {
            final data = doc.data() as Map<String, dynamic>;
            final title = (data['title'] ?? "").toString().toLowerCase();
            final memoryTitle = (data['memoryTitle'] ?? "").toString().toLowerCase();

            // hem baslikta hem ani basliginda ara
            return title.contains(_searchQuery) || memoryTitle.contains(_searchQuery);
          }).toList();

          if (results.isEmpty) {
            return const Center(child: Text("Sonuç bulunamadı.", style: TextStyle(color: Colors.grey)));
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: results.length,
            itemBuilder: (context, index) {
              return _buildResultCard(results[index]);
            },
          );
        },
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.search, size: 80, color: Colors.grey.shade200),
          const SizedBox(height: 10),
          const Text(
            "Aramak için yazmaya başla",
            style: TextStyle(color: Colors.grey, fontSize: 16),
          ),
        ],
      ),
    );
  }

  Widget _buildResultCard(QueryDocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final isMemory = data['isMemory'] == true;
    final isDone = data['isDone'] == true;
    final title = data['title'] ?? "Başlıksız";
    final date = (data['date'] as Timestamp).toDate();
    final dateStr = DateFormat('d MMM yyyy', 'tr_TR').format(date);
    final colorVal = data['color'] ?? 0xFFFFC107;

    return GestureDetector(
      onTap: () {
        // detay sayfasina git
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => EventDetailScreen(data: data, eventId: doc.id),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade200),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.03),
              blurRadius: 4,
              offset: const Offset(0, 2),
            )
          ],
        ),
        child: Row(
          children: [
            // ikon
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: isMemory ? Colors.pink.shade50 : Color(colorVal).withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                isMemory ? Icons.photo_library : (isDone ? Icons.check : Icons.circle),
                color: isMemory ? Colors.pinkAccent : Color(colorVal),
                size: 20,
              ),
            ),
            const SizedBox(width: 15),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      decoration: (!isMemory && isDone) ? TextDecoration.lineThrough : null,
                      color: (!isMemory && isDone) ? Colors.grey : Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Text(
                        isMemory ? "Anı" : "Görev",
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: isMemory ? Colors.pinkAccent : Colors.grey,
                        ),
                      ),
                      const SizedBox(width: 5),
                      const Icon(Icons.circle, size: 4, color: Colors.grey),
                      const SizedBox(width: 5),
                      Text(
                        dateStr,
                        style: const TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios, size: 14, color: Colors.grey),
          ],
        ),
      ),
    );
  }
}