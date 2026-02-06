import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:dayflow/services/notification_service.dart';
import 'event_detail_screen.dart';
import 'search_screen.dart'; // YENİ EKLENDİ

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Timer _timer;
  late Stream<QuerySnapshot> _eventsStream;

  final List<Color> _colors = [
    const Color(0xFFFFC107), const Color(0xFFF44336), const Color(0xFF2196F3), const Color(0xFF4CAF50), const Color(0xFF9C27B0),
  ];

  @override
  void initState() {
    super.initState();
    // kullanici oturum kontrolu
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      _eventsStream = FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('events')
          .orderBy('date')
          .snapshots();
    } else {
      _eventsStream = const Stream.empty();
    }
    // ekran guncellemesi icin zamanlayici
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }
  // Tarih basligi bicimlendirme fonksiyonu
  String _formatDateHeader(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    final eventDate = DateTime(date.year, date.month, date.day);

    if (eventDate == today) return "Bugün";
    if (eventDate == tomorrow) return "Yarın";
    return DateFormat('d MMMM EEEE', 'tr_TR').format(date);
  }
  // gorev durumunu degistirme fonksiyonu
  void _toggleTaskStatus(String docId, bool currentStatus) {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      FirebaseFirestore.instance.collection('users').doc(user.uid).collection('events').doc(docId).update({'isDone': !currentStatus});
    }
  }

  Future<void> _showAddDialog() async {
    final titleController = TextEditingController();
    TimeOfDay selectedTime = TimeOfDay.now();
    int selectedColorIndex = 0;
    bool addToCountdown = false;
    DateTime selectedDate = DateTime.now();

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => Container(
          height: MediaQuery.of(context).size.height * 0.65,
          padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
          decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
          child: Column(
            children: [
              Center(child: Container(margin: const EdgeInsets.only(top: 12), width: 50, height: 5, decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(10)))),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(context)),
                    const Text("Yeni Görev", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    TextButton(
                        onPressed: () async {
                          if (titleController.text.isNotEmpty) {
                            final user = FirebaseAuth.instance.currentUser;
                            if (user != null) {
                              int notificationId = Random().nextInt(100000);
                              final DateTime fullTargetDate = DateTime(
                                selectedDate.year, selectedDate.month, selectedDate.day,
                                selectedTime.hour, selectedTime.minute,
                              );

                              await FirebaseFirestore.instance.collection('users').doc(user.uid).collection('events').add({
                                "title": titleController.text,
                                "memoryTitle": "",
                                "desc": "",
                                "image": null,
                                "date": Timestamp.fromDate(fullTargetDate),
                                "startTime": "${selectedTime.hour.toString().padLeft(2, '0')}:${selectedTime.minute.toString().padLeft(2, '0')}",
                                "color": _colors[selectedColorIndex].value,
                                "isDone": false,
                                "isCountdown": addToCountdown,
                                "isMemory": false,
                                "notificationId": notificationId,
                              });

                              if (addToCountdown) {
                                NotificationService.instance.scheduleNotification(
                                  id: notificationId,
                                  title: "Hatırlatma: ${titleController.text}",
                                  body: "Zamanı geldi!",
                                  scheduledTime: fullTargetDate,
                                );
                              }
                            }
                            Navigator.pop(context);
                          }
                        },
                        child: const Text("KAYDET", style: TextStyle(color: Color(0xFFFFC107), fontSize: 16, fontWeight: FontWeight.bold))
                    ),
                  ],
                ),
              ),
              const Divider(),
              //ekleme formu icerigi
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text("Ne yapacaksın?", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black54)),
                      TextField(controller: titleController, autofocus: true, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold), decoration: const InputDecoration(hintText: "Örn: Toplantı...", border: InputBorder.none, hintStyle: TextStyle(color: Colors.grey)),),
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          GestureDetector(
                            onTap: () async {
                              final DateTime? d = await showDatePicker(
                                  context: context,
                                  initialDate: selectedDate,
                                  firstDate: DateTime(2020),
                                  lastDate: DateTime(2030)
                              );
                              if (d != null) setDialogState(() => selectedDate = d);
                            },
                            child: Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(10)), child: Row(children: [const Icon(Icons.calendar_today, color: Color(0xFFFFC107), size: 18), const SizedBox(width: 8), Text("${selectedDate.day}.${selectedDate.month}.${selectedDate.year}", style: const TextStyle(fontWeight: FontWeight.bold)),]),),
                          ),
                          const SizedBox(width: 15),
                          GestureDetector(
                            onTap: () async {
                              final TimeOfDay? t = await showTimePicker(
                                  context: context,
                                  initialTime: selectedTime,
                                  builder: (context, child) => MediaQuery(data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true), child: child!)
                              );
                              if (t != null) setDialogState(() => selectedTime = t);
                            },
                            child: Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(10)), child: Row(children: [const Icon(Icons.access_time, color: Colors.grey, size: 18), const SizedBox(width: 8), Text("${selectedTime.hour.toString().padLeft(2, '0')}:${selectedTime.minute.toString().padLeft(2, '0')}", style: const TextStyle(fontWeight: FontWeight.bold)),]),),
                          ),
                        ],
                      ),
                      const SizedBox(height: 25),
                      const Text("Öncelik Rengi", style: TextStyle(fontSize: 14, color: Colors.grey)),
                      const SizedBox(height: 10),
                      Row(children: List.generate(_colors.length, (index) {return GestureDetector(onTap: () => setDialogState(() => selectedColorIndex = index), child: Container(margin: const EdgeInsets.only(right: 15), width: 32, height: 32, decoration: BoxDecoration(color: _colors[index], shape: BoxShape.circle, border: selectedColorIndex == index ? Border.all(color: Colors.black, width: 2) : null,), child: selectedColorIndex == index ? const Icon(Icons.check, size: 18, color: Colors.white) : null,),);}),),
                      const SizedBox(height: 25),
                      Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5), decoration: BoxDecoration(border: Border.all(color: Colors.grey.shade200), borderRadius: BorderRadius.circular(12)), child: SwitchListTile(contentPadding: EdgeInsets.zero, activeColor: const Color(0xFFFFC107), title: const Text("Geri Sayıma Ekle", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)), subtitle: const Text("Zamanı gelince bildirim al"), value: addToCountdown, onChanged: (val) => setDialogState(() => addToCountdown = val),),),
                      const SizedBox(height: 50),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text("Görevlerim", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 24)),
        actions: [
          // arama ekrani butonu
          IconButton(
            icon: const Icon(Icons.search, color: Colors.black, size: 28),
            onPressed: () {
              Navigator.push(context, MaterialPageRoute(builder: (context) => const SearchScreen()));
            },
          ),
          const SizedBox(width: 10),
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _eventsStream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) return const Center(child: Text("Henüz bir plan yok.", style: TextStyle(color: Colors.grey)));

          var docs = snapshot.data!.docs;

          // yaklasan ve tamamlanan gorevleri ayirma
          final upcomingEvents = docs.where((doc) {final data = doc.data() as Map<String, dynamic>; bool isMemory = data['isMemory'] == true; return data['isDone'] != true && !isMemory;}).toList();
          final doneEvents = docs.where((doc) {final data = doc.data() as Map<String, dynamic>; bool isMemory = data['isMemory'] == true; return data['isDone'] == true && !isMemory;}).toList();

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (upcomingEvents.isNotEmpty) ...[const Text("YAKLAŞANLAR", style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.grey, letterSpacing: 1.2)), const SizedBox(height: 10), ..._buildGroupedList(upcomingEvents),],
              if (upcomingEvents.isEmpty && doneEvents.isEmpty) const Padding(padding: EdgeInsets.only(top: 50), child: Center(child: Text("Planın yok, keyfine bak!"))),
              const SizedBox(height: 20),
              if (doneEvents.isNotEmpty) ...[const Divider(height: 40), const Text("TAMAMLANDI", style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.green, letterSpacing: 1.2)), const SizedBox(height: 10), ...doneEvents.map((doc) => _buildTaskCard(doc, isDoneCard: true)).toList(),],
              const SizedBox(height: 80),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton(onPressed: _showAddDialog, backgroundColor: const Color(0xFFFFC107), shape: const CircleBorder(), child: const Icon(Icons.add, color: Colors.white, size: 32),),
    );
  }

  // listeyi tarihe gore grupla
  List<Widget> _buildGroupedList(List<QueryDocumentSnapshot> docs) {
    List<Widget> widgets = [];
    DateTime? lastDate;
    for (var doc in docs) {
      final data = doc.data() as Map<String, dynamic>;
      final date = (data['date'] as Timestamp).toDate();
      final dateKey = DateTime(date.year, date.month, date.day);
      if (lastDate == null || dateKey != lastDate) {widgets.add(Padding(padding: const EdgeInsets.only(top: 16, bottom: 8), child: Text(_formatDateHeader(date), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87)))); lastDate = dateKey;}
      widgets.add(_buildTaskCard(doc));
    }
    return widgets;
  }
  // gorev karti widgeti
  Widget _buildTaskCard(QueryDocumentSnapshot doc, {bool isDoneCard = false}) {
    final data = doc.data() as Map<String, dynamic>;
    final color = Color(data['color'] ?? 0xFFFFC107);
    final title = data['title'] ?? "Başlıksız";
    final timeStr = data['startTime'] ?? "";
    final isCountdown = data['isCountdown'] == true;

    Widget timeWidget;
    DateTime? fullDate;

    if (!isDoneCard && isCountdown) {
      final date = (data['date'] as Timestamp).toDate();
      if (timeStr.contains(':')) {
        final parts = timeStr.split(':');
        if (date.hour == 0 && date.minute == 0) {
          fullDate = DateTime(date.year, date.month, date.day, int.parse(parts[0]), int.parse(parts[1]));
        } else {
          fullDate = date;
        }
      } else {
        fullDate = date;
      }

      final diff = fullDate.difference(DateTime.now());

      if (!diff.isNegative && diff.inHours < 24) {
        final hours = diff.inHours.toString().padLeft(2, '0');
        final minutes = (diff.inMinutes % 60).toString().padLeft(2, '0');
        final seconds = (diff.inSeconds % 60).toString().padLeft(2, '0');
        timeWidget = Row(
          children: [
            const Icon(Icons.timer, size: 14, color: Colors.red),
            const SizedBox(width: 4),
            Text("$hours:$minutes:$seconds", style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.red)),
          ],
        );
      } else {
        timeWidget = Text(timeStr, style: TextStyle(fontSize: 13, color: Colors.grey.shade500));
      }
    } else {
      timeWidget = Text(timeStr, style: TextStyle(fontSize: 13, color: Colors.grey.shade500));
    }

    return GestureDetector(
      onTap: () {Navigator.push(context, MaterialPageRoute(builder: (context) => EventDetailScreen(data: data, eventId: doc.id)));},
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: isDoneCard ? Colors.grey.shade200 : Colors.grey.shade300), boxShadow: isDoneCard ? [] : [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 8, offset: const Offset(0, 4))],),
        child: Row(
          children: [
            Container(width: 4, height: 40, decoration: BoxDecoration(color: isDoneCard ? Colors.grey : color, borderRadius: BorderRadius.circular(10))),
            const SizedBox(width: 15),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, decoration: isDoneCard ? TextDecoration.lineThrough : null, color: isDoneCard ? Colors.grey : Colors.black87)), if (timeStr.isNotEmpty) timeWidget,],),
            ),
            GestureDetector(onTap: () => _toggleTaskStatus(doc.id, isDoneCard), child: Container(width: 28, height: 28, decoration: BoxDecoration(color: isDoneCard ? Colors.green : Colors.transparent, shape: BoxShape.circle, border: Border.all(color: isDoneCard ? Colors.green : Colors.grey.shade400, width: 2),), child: isDoneCard ? const Icon(Icons.check, size: 18, color: Colors.white) : null,),),
          ],
        ),
      ),
    );
  }
}