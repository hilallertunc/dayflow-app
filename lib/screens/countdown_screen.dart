import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:dayflow/services/notification_service.dart';
import 'package:intl/intl.dart';

class CountdownScreen extends StatefulWidget {
  const CountdownScreen({super.key});

  @override
  State<CountdownScreen> createState() => _CountdownScreenState();
}

class _CountdownScreenState extends State<CountdownScreen> {
  Timer? _timer;
  late Stream<QuerySnapshot> _countdownStream;


  final Color _goldYellow = const Color(0xFFFFC107);
  final Color _darkBg = const Color(0xFFFFFBE6);

  @override
  void initState() {
    super.initState();
    _initStream();

    // saniye basi ekran yenile
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) setState(() {});
    });
  }
  //firebase veri akisini baslatma
  void _initStream() {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      // sadece iscountdown true olanlari cek
      _countdownStream = FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('events')
          .where('isCountdown', isEqualTo: true)
          .orderBy('date', descending: false) // en yakin tarih ustte
          .snapshots();
    } else {
      _countdownStream = const Stream.empty();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  // ekleme ekrani
  void _showAddSheet() {
    TextEditingController titleController = TextEditingController();
    DateTime selectedDate = DateTime.now().add(const Duration(hours: 1));
    TimeOfDay selectedTime = TimeOfDay.fromDateTime(selectedDate);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheetState) => Container(
          height: MediaQuery.of(context).size.height * 0.60,
          padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
          ),
          child: Column(
            children: [

              Center(child: Container(margin: const EdgeInsets.only(top: 12), width: 50, height: 5, decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(10)))),

              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text("Yeni Geri Sayım", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                    IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(context)),
                  ],
                ),
              ),
              const Divider(),

              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text("Başlık", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)),
                      TextField(
                        controller: titleController,
                        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                        decoration: const InputDecoration(
                          hintText: "Örn: Final Sınavı",
                          border: InputBorder.none,
                          hintStyle: TextStyle(color: Colors.grey),
                        ),
                      ),
                      const SizedBox(height: 30),

                      // tarih secic
                      Row(
                        children: [
                          Expanded(
                            child: GestureDetector(
                              onTap: () async {
                                final d = await showDatePicker(
                                  context: context,
                                  initialDate: selectedDate,
                                  firstDate: DateTime.now(),
                                  lastDate: DateTime(2030),
                                  locale: const Locale('tr', 'TR'),
                                );
                                if (d != null) setSheetState(() => selectedDate = d);
                              },
                              child: Container(
                                padding: const EdgeInsets.all(15),
                                decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(12)),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text("TARİH", style: TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.bold)),
                                    const SizedBox(height: 5),
                                    Text("${selectedDate.day}.${selectedDate.month}.${selectedDate.year}", style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 15),

                          // saat secici
                          Expanded(
                            child: GestureDetector(
                              onTap: () async {
                                final t = await showTimePicker(
                                    context: context,
                                    initialTime: selectedTime,
                                    builder: (c, child) => MediaQuery(data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true), child: child!)
                                );
                                if (t != null) setSheetState(() => selectedTime = t);
                              },
                              child: Container(
                                padding: const EdgeInsets.all(15),
                                decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(12)),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text("SAAT", style: TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.bold)),
                                    const SizedBox(height: 5),
                                    Text("${selectedTime.hour.toString().padLeft(2,'0')}:${selectedTime.minute.toString().padLeft(2,'0')}", style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 40),

                      // kaydet butonu
                      SizedBox(
                        width: double.infinity,
                        height: 55,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _goldYellow,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                            elevation: 0,
                          ),
                          onPressed: () async {
                            if (titleController.text.isNotEmpty) {
                              final user = FirebaseAuth.instance.currentUser;
                              if (user != null) {
                                // Tarih ve Saati birlestir
                                final finalDateTime = DateTime(
                                  selectedDate.year, selectedDate.month, selectedDate.day,
                                  selectedTime.hour, selectedTime.minute,
                                );

                                int notificationId = Random().nextInt(100000);

                                // Firebase'e kaydet
                                await FirebaseFirestore.instance
                                    .collection('users')
                                    .doc(user.uid)
                                    .collection('events')
                                    .add({
                                  'title': titleController.text,
                                  'date': Timestamp.fromDate(finalDateTime),
                                  'startTime': "${finalDateTime.hour.toString().padLeft(2, '0')}:${finalDateTime.minute.toString().padLeft(2, '0')}",
                                  'isCountdown': true,
                                  'isDone': false,
                                  'isMemory': false,
                                  'notificationId': notificationId,
                                  'color': _goldYellow.value,
                                });

                                // bildirim
                                NotificationService.instance.scheduleNotification(
                                  id: notificationId,
                                  title: "Zaman Doldu!",
                                  body: "${titleController.text} için süre bitti.",
                                  scheduledTime: finalDateTime,
                                );

                                Navigator.pop(context);
                              }
                            }
                          },
                          child: const Text("SAYACI BAŞLAT", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _darkBg,
      appBar: AppBar(
        title: const Text("Geri Sayım", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 24)),
        centerTitle: false,
        backgroundColor: _darkBg,
        elevation: 0,
        actions: [

        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _countdownStream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.timer_off_outlined, size: 80, color: Colors.grey.shade400),
                  const SizedBox(height: 20),
                  Text("Aktif geri sayım yok.", style: TextStyle(color: Colors.grey.shade600, fontSize: 16)),
                ],
              ),
            );
          }

          final docs = snapshot.data!.docs;
          // ilk eleman en yakin tarihli
          final mainDoc = docs.first;
          final otherDocs = docs.length > 1 ? docs.sublist(1) : [];

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              // en yakin kart
              const Text("EN YAKIN", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey, letterSpacing: 1.2)),
              const SizedBox(height: 10),
              _buildBigCountDownCard(mainDoc),

              if (otherDocs.isNotEmpty) ...[
                const SizedBox(height: 30),
                const Text("SIRADAKİLER", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey, letterSpacing: 1.2)),
                const SizedBox(height: 10),
                // diger kartlar
                ...otherDocs.map((doc) => _buildSmallCountDownCard(doc)).toList(),
              ],
              const SizedBox(height: 80), // Fab altında kalsın diye boşluk
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddSheet,
        backgroundColor: _goldYellow,
        shape: const CircleBorder(),
        child: const Icon(Icons.add, color: Colors.white, size: 32),
      ),
    );
  }

  // buyuk geri sayim karti
  Widget _buildBigCountDownCard(QueryDocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    DateTime targetDate = (data['date'] as Timestamp).toDate();
    String title = data['title'] ?? "Başlıksız";

    // sure hesabi
    final now = DateTime.now();
    final diff = targetDate.difference(now);

    if (diff.isNegative) {
      return _buildFinishedCard(title, isBig: true, docId: doc.id);
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(25),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [_goldYellow, Colors.orangeAccent], begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(30),
        boxShadow: [BoxShadow(color: _goldYellow.withOpacity(0.4), blurRadius: 15, offset: const Offset(0, 10))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white), textAlign: TextAlign.center),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _timeUnit(diff.inDays, "GÜN"),
              _colon(),
              _timeUnit(diff.inHours % 24, "SAAT"),
              _colon(),
              _timeUnit(diff.inMinutes % 60, "DK"),
              _colon(),
              _timeUnit(diff.inSeconds % 60, "SN"),
            ],
          ),
          const SizedBox(height: 10),
          Text(DateFormat('d MMMM yyyy, HH:mm', 'tr_TR').format(targetDate), style: const TextStyle(color: Colors.white70, fontSize: 12)),
        ],
      ),
    );
  }

  // kucuk geri sayim karti
  Widget _buildSmallCountDownCard(QueryDocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    DateTime targetDate = (data['date'] as Timestamp).toDate();
    String title = data['title'] ?? "Başlıksız";

    final now = DateTime.now();
    final diff = targetDate.difference(now);

    if (diff.isNegative) {
      return Padding(padding: const EdgeInsets.only(bottom: 10), child: _buildFinishedCard(title, isBig: false, docId: doc.id));
    }

    // kisa gosterim
    String timeText = "";
    if (diff.inDays > 0) {
      timeText = "${diff.inDays} Gün ${diff.inHours % 24} Saat";
    } else {
      timeText = "${diff.inHours}:${(diff.inMinutes % 60).toString().padLeft(2,'0')}:${(diff.inSeconds % 60).toString().padLeft(2,'0')}";
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87)),
                const SizedBox(height: 4),
                Text(DateFormat('d MMM, HH:mm', 'tr_TR').format(targetDate), style: TextStyle(fontSize: 12, color: Colors.grey.shade500)),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(color: Colors.orange.shade50, borderRadius: BorderRadius.circular(10)),
            child: Text(timeText, style: TextStyle(fontWeight: FontWeight.bold, color: Colors.orange.shade800)),
          ),
        ],
      ),
    );
  }

  // Sure bitince cikan kart
  Widget _buildFinishedCard(String title, {required bool isBig, required String docId}) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(20)),
      child: Row(
        children: [
          const Icon(Icons.check_circle, color: Colors.grey),
          const SizedBox(width: 10),
          Expanded(child: Text("$title (Süre Doldu)", style: const TextStyle(color: Colors.black54, fontWeight: FontWeight.bold))),
          IconButton(
            icon: const Icon(Icons.delete, color: Colors.redAccent),
            onPressed: () async {
              // veritabanindan sil
              final user = FirebaseAuth.instance.currentUser;
              if (user != null) {
                await FirebaseFirestore.instance.collection('users').doc(user.uid).collection('events').doc(docId).update({'isCountdown': false});
              }
            },
          )
        ],
      ),
    );
  }

  // Zaman birimi
  Widget _timeUnit(int value, String label) {
    return Column(
      children: [
        Text(value.toString().padLeft(2, '0'), style: const TextStyle(fontSize: 30, fontWeight: FontWeight.bold, color: Colors.white)),
        Text(label, style: const TextStyle(fontSize: 10, color: Colors.white70, fontWeight: FontWeight.bold)),
      ],
    );
  }

  Widget _colon() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 0),
      child: Text(":", style: TextStyle(fontSize: 30, color: Colors.white.withOpacity(0.5), fontWeight: FontWeight.bold)),
    );
  }
}