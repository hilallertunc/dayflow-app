import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:dayflow/services/notification_service.dart';
import 'event_detail_screen.dart';
import 'search_screen.dart';

class TaskEntry {
  TextEditingController controller = TextEditingController();
  bool isCountdown = false;
}

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  DateTime _focusedMonth = DateTime.now();
  DateTime? _selectedDay = DateTime.now();
  final ImagePicker _picker = ImagePicker();

  final List<Color> _colors = [
    const Color(0xFFFFC107), // Sarı
    const Color(0xFFF44336), // Kırmızı
    const Color(0xFF2196F3), // Mavi
    const Color(0xFF4CAF50), // Yeşil
    const Color(0xFF9C27B0), // Mor
  ];

  Future<TimeOfDay?> _pickTime24h(
    BuildContext context,
    TimeOfDay initialTime,
  ) async {
    return await showTimePicker(
      context: context,
      initialTime: initialTime,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
  }

  // ay secim fonksiyonu
  Future<void> _pickMonth(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _focusedMonth,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      locale: const Locale('tr', 'TR'),
      helpText: "TARİH SEÇİN",
      cancelText: "İPTAL",
      confirmText: "TAMAM",
    );
    if (picked != null) {
      setState(() {
        _focusedMonth = picked;
        _selectedDay = picked;
      });
    }
  }

  // coklu resim secme islemi
  Future<void> _pickMultiImages(Function(List<XFile>) onPicked) async {
    final List<XFile> pickedFileList = await _picker.pickMultiImage();
    if (pickedFileList.isNotEmpty) {
      onPicked(pickedFileList);
    }
  }

  // yeni etkinlik ekleme
  Future<void> _addEventDialog(DateTime date) async {
    final memoryTitleController = TextEditingController();
    final memoryDescController = TextEditingController();

    List<XFile> selectedImages = [];
    List<TaskEntry> taskEntries = [TaskEntry()];
    TimeOfDay selectedTime = TimeOfDay.now();
    int selectedColorIndex = 0;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => Container(
          height: MediaQuery.of(context).size.height * 0.94,
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
          ),
          child: Column(
            children: [
              Center(
                child: Container(
                  margin: const EdgeInsets.only(top: 12),
                  width: 50,
                  height: 5,
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),

              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(context),
                    ),
                    Text(
                      "${date.day} ${_getMonthName(date.month)}",
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.black54,
                      ),
                    ),

                    // kaydet
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFFFC107),
                        foregroundColor: Colors.black,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                      ),
                      onPressed: () async {
                        final user = FirebaseAuth.instance.currentUser;
                        if (user != null) {
                          // gorevleri kaydet
                          for (var task in taskEntries) {
                            if (task.controller.text.isNotEmpty) {
                              int notificationId = Random().nextInt(100000);

                              // takvim ve saat
                              final DateTime fullTargetDate = DateTime(
                                date.year, // takvimden gelen gun
                                date.month,
                                date.day,
                                selectedTime.hour, // secilen saat
                                selectedTime.minute,
                              );

                              await FirebaseFirestore.instance
                                  .collection('users')
                                  .doc(user.uid)
                                  .collection('events')
                                  .add({
                                    "title": task.controller.text,
                                    "memoryTitle": "",
                                    "desc": "",
                                    "images": [],
                                    "date": Timestamp.fromDate(
                                      fullTargetDate,
                                    ), // ARTIK SAAT DE DAHİL
                                    "startTime":
                                        "${selectedTime.hour.toString().padLeft(2, '0')}:${selectedTime.minute.toString().padLeft(2, '0')}",
                                    "color": _colors[selectedColorIndex].value,
                                    "isDone": false,
                                    "isCountdown": task.isCountdown,
                                    "isMemory": false,
                                    "notificationId": notificationId,
                                  });

                              // bildirim
                              if (task.isCountdown) {
                                NotificationService.instance
                                    .scheduleNotification(
                                      id: notificationId,
                                      title:
                                          "Hatırlatma: ${task.controller.text}",
                                      body: "Zamanı geldi!",
                                      scheduledTime:
                                          fullTargetDate, // Tam zamanı kullan
                                    );
                              }
                            }
                          }
                          // Ani kaydetme
                          if (memoryTitleController.text.isNotEmpty ||
                              selectedImages.isNotEmpty) {
                            List<String> imagePaths = selectedImages
                                .map((e) => e.path)
                                .toList();

                            await FirebaseFirestore.instance
                                .collection('users')
                                .doc(user.uid)
                                .collection('events')
                                .add({
                                  "title": memoryTitleController.text.isNotEmpty
                                      ? memoryTitleController.text
                                      : "Anı",
                                  "memoryTitle": memoryTitleController.text,
                                  "desc": memoryDescController.text,
                                  "images": imagePaths,
                                  "date": Timestamp.fromDate(
                                    date,
                                  ), // Anılarda saat genelde önemli değil
                                  "startTime": "",
                                  "color": _colors[selectedColorIndex].value,
                                  "isDone": false,
                                  "isCountdown": false,
                                  "isMemory": true,
                                });
                          }
                        }
                        Navigator.pop(context);
                      },
                      child: const Text("KAYDET"),
                    ),
                  ],
                ),
              ),
              const Divider(),

              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 10,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // gorev listesi
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            "Görevler",
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.black87,
                            ),
                          ),
                          InkWell(
                            onTap: () {
                              setDialogState(() {
                                taskEntries.add(TaskEntry());
                              });
                            },
                            child: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Colors.black,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(
                                Icons.add,
                                size: 20,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 15),
                      ...List.generate(taskEntries.length, (index) {
                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade50,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.grey.shade200),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: taskEntries[index].controller,
                                  decoration: InputDecoration(
                                    hintText: "Görev ${index + 1}...",
                                    border: InputBorder.none,
                                    hintStyle: TextStyle(
                                      color: Colors.grey.shade400,
                                    ),
                                  ),
                                ),
                              ),
                              Tooltip(
                                message: "Geri Sayıma Ekle",
                                child: IconButton(
                                  icon: Icon(
                                    taskEntries[index].isCountdown
                                        ? Icons.hourglass_full
                                        : Icons.hourglass_empty,
                                    color: taskEntries[index].isCountdown
                                        ? const Color(0xFFFFC107)
                                        : Colors.grey,
                                  ),
                                  onPressed: () {
                                    setDialogState(() {
                                      taskEntries[index].isCountdown =
                                          !taskEntries[index].isCountdown;
                                    });
                                  },
                                ),
                              ),
                              if (taskEntries.length > 1)
                                InkWell(
                                  onTap: () => setDialogState(
                                    () => taskEntries.removeAt(index),
                                  ),
                                  child: const Icon(
                                    Icons.close,
                                    size: 18,
                                    color: Colors.redAccent,
                                  ),
                                ),
                            ],
                          ),
                        );
                      }),

                      const SizedBox(height: 20),
                      // Saat ve renk
                      Row(
                        children: [
                          GestureDetector(
                            onTap: () async {
                              final t = await _pickTime24h(
                                context,
                                selectedTime,
                              );
                              if (t != null)
                                setDialogState(() => selectedTime = t);
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.grey.shade100,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.access_time,
                                    size: 18,
                                    color: Colors.black54,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    "${selectedTime.hour.toString().padLeft(2, '0')}:${selectedTime.minute.toString().padLeft(2, '0')}",
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 15),
                          Expanded(
                            child: SizedBox(
                              height: 40,
                              child: ListView.builder(
                                scrollDirection: Axis.horizontal,
                                itemCount: _colors.length,
                                itemBuilder: (context, index) {
                                  return GestureDetector(
                                    onTap: () => setDialogState(
                                      () => selectedColorIndex = index,
                                    ),
                                    child: Container(
                                      margin: const EdgeInsets.only(right: 8),
                                      width: 28,
                                      height: 28,
                                      decoration: BoxDecoration(
                                        color: _colors[index],
                                        shape: BoxShape.circle,
                                        border: selectedColorIndex == index
                                            ? Border.all(
                                                color: Colors.black,
                                                width: 2,
                                              )
                                            : null,
                                      ),
                                      child: selectedColorIndex == index
                                          ? const Icon(
                                              Icons.check,
                                              size: 16,
                                              color: Colors.white,
                                            )
                                          : null,
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 30),
                      const Divider(thickness: 1.5),
                      const SizedBox(height: 10),
                      // ani kosesi
                      const Text(
                        "Anı Köşesi",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.pinkAccent,
                        ),
                      ),
                      const SizedBox(height: 15),

                      TextField(
                        controller: memoryTitleController,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                        decoration: InputDecoration(
                          hintText: "Anı Başlığı",
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          filled: true,
                          fillColor: Colors.pink.shade50.withOpacity(0.2),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),

                      TextField(
                        controller: memoryDescController,
                        maxLines: 4,
                        decoration: InputDecoration(
                          hintText: "Neler hissettin?",
                          contentPadding: const EdgeInsets.all(16),
                          filled: true,
                          fillColor: Colors.pink.shade50.withOpacity(0.2),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),

                      // fotograf ekleme
                      GestureDetector(
                        onTap: () {
                          _pickMultiImages((pickedList) {
                            setDialogState(() {
                              selectedImages.addAll(pickedList);
                            });
                          });
                        },
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: Colors.grey.shade300,
                              style: BorderStyle.solid,
                            ),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.add_a_photo,
                                color: Colors.grey.shade600,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                selectedImages.isEmpty
                                    ? "Fotoğraf Ekle (Çoklu)"
                                    : "Daha Fazla Ekle",
                                style: TextStyle(
                                  color: Colors.grey.shade600,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      // secilen fotografin onizlemesi
                      if (selectedImages.isNotEmpty)
                        Container(
                          height: 120,
                          margin: const EdgeInsets.only(top: 15),
                          child: ListView.builder(
                            scrollDirection: Axis.horizontal,
                            itemCount: selectedImages.length,
                            itemBuilder: (context, index) {
                              return Stack(
                                children: [
                                  Container(
                                    margin: const EdgeInsets.only(right: 10),
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(15),
                                      child: Image.file(
                                        File(selectedImages[index].path),
                                        height: 120,
                                        width: 120,
                                        fit: BoxFit.cover,
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    right: 5,
                                    top: 5,
                                    child: GestureDetector(
                                      onTap: () => setDialogState(
                                        () => selectedImages.removeAt(index),
                                      ),
                                      child: Container(
                                        padding: const EdgeInsets.all(4),
                                        decoration: const BoxDecoration(
                                          color: Colors.red,
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(
                                          Icons.close,
                                          size: 16,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              );
                            },
                          ),
                        ),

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

  void _showMultiEventPicker(
    BuildContext context,
    List<Map<String, dynamic>> events,
    DateTime date,
  ) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                "${date.day} ${_getMonthName(date.month)} - Etkinlikler",
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: events.length,
                  itemBuilder: (context, index) {
                    final event = events[index];
                    return ListTile(
                      leading: Icon(
                        Icons.circle,
                        color: Color(event['color'] ?? 0xFFFFC107),
                      ),
                      title: Text(event['title'] ?? "Başlıksız"),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () {
                          final user = FirebaseAuth.instance.currentUser;
                          if (user != null && event['id'] != null) {
                            FirebaseFirestore.instance
                                .collection('users')
                                .doc(user.uid)
                                .collection('events')
                                .doc(event['id'])
                                .delete();
                          }
                          Navigator.pop(context);
                        },
                      ),
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (c) => EventDetailScreen(
                              data: event,
                              eventId: event['id'],
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
              const SizedBox(height: 20),
              TextButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                  _addEventDialog(date);
                },
                icon: const Icon(Icons.add),
                label: const Text("Yeni Ekle"),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(user?.uid)
          .collection('events')
          .snapshots(),
      builder: (context, snapshot) {
        Map<DateTime, List<Map<String, dynamic>>> eventsMap = {};
        if (snapshot.hasData) {
          for (var doc in snapshot.data!.docs) {
            final data = doc.data() as Map<String, dynamic>;
            DateTime date = (data['date'] as Timestamp).toDate();
            final key = DateTime(date.year, date.month, date.day);
            if (eventsMap[key] == null) eventsMap[key] = [];
            final eventData = Map<String, dynamic>.from(data);
            eventData['id'] = doc.id;
            eventsMap[key]!.add(eventData);
          }
        }
        return Scaffold(
          backgroundColor: Colors.white,
          appBar: AppBar(
            backgroundColor: Colors.white,
            elevation: 0,
            leading: IconButton(
              icon: const Icon(
                Icons.arrow_back_ios,
                size: 20,
                color: Colors.black,
              ),
              onPressed: () {},
            ),
            title: GestureDetector(
              onTap: () => _pickMonth(context),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    "${_getMonthName(_focusedMonth.month)}, ${_focusedMonth.year}",
                    style: const TextStyle(
                      color: Color(0xFFA68D2E),
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Icon(Icons.arrow_drop_down, color: Color(0xFFA68D2E)),
                ],
              ),
            ),
            centerTitle: false,
            actions: [
              IconButton(
                icon: const Icon(
                  Icons.search,
                  size: 28,
                  color: Color(0xFFA68D2E),
                ),
                onPressed: () {
                  // arama ekrani
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const SearchScreen(),
                    ),
                  );
                },
              ),
            ],
          ),
          body: Column(
            children: [
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: ["P", "P", "S", "Ç", "P", "C", "C"]
                      .map(
                        (d) => Expanded(
                          child: Center(
                            child: Text(
                              d,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                                color: Colors.black,
                              ),
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
              ),
              const SizedBox(height: 10),
              Expanded(child: _buildTableCalendar(eventsMap)),
            ],
          ),
          floatingActionButton: FloatingActionButton(
            onPressed: () => _addEventDialog(_selectedDay ?? DateTime.now()),
            backgroundColor: const Color(0xFFFFC107),
            shape: const CircleBorder(),
            child: const Icon(Icons.add, color: Colors.white, size: 32),
          ),
        );
      },
    );
  }

  // takvim gorunumu
  Widget _buildTableCalendar(
    Map<DateTime, List<Map<String, dynamic>>> eventsMap,
  ) {
    final startOfMonth = DateTime(_focusedMonth.year, _focusedMonth.month, 1);
    final daysInMonth = DateTime(
      _focusedMonth.year,
      _focusedMonth.month + 1,
      0,
    ).day;
    final int firstWeekday = startOfMonth.weekday;
    final int firstDayOfWeekIndex = firstWeekday - 1;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: GridView.builder(
        itemCount: 42,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 7,
          childAspectRatio: 0.45,
          crossAxisSpacing: 0,
          mainAxisSpacing: 0,
        ),
        itemBuilder: (context, index) {
          final dayNumber = index - firstDayOfWeekIndex + 1;
          if (dayNumber < 1 || dayNumber > daysInMonth) {
            return Container();
          }
          final currentDate = DateTime(
            _focusedMonth.year,
            _focusedMonth.month,
            dayNumber,
          );
          final key = DateTime(
            currentDate.year,
            currentDate.month,
            currentDate.day,
          );
          final events = eventsMap[key] ?? [];
          final isSelected =
              _selectedDay != null &&
              currentDate.day == _selectedDay!.day &&
              currentDate.month == _selectedDay!.month;
          final isToday =
              currentDate.day == DateTime.now().day &&
              currentDate.month == DateTime.now().month;

          return GestureDetector(
            onTap: () {
              setState(() => _selectedDay = currentDate);
              if (events.isEmpty) {
                _addEventDialog(currentDate);
              } else {
                _showMultiEventPicker(context, events, currentDate);
              }
            },
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                border: isSelected
                    ? Border.all(color: const Color(0xFFFFC107), width: 2)
                    : null,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.all(4.0),
                    child: Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        color: isToday ? Colors.black : Colors.transparent,
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Text(
                          "$dayNumber",
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                            color: isToday ? Colors.white : Colors.black,
                          ),
                        ),
                      ),
                    ),
                  ),

                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: events.take(3).map((event) {
                        List<dynamic> imagesList = event['images'] ?? [];
                        String? firstImage;
                        if (imagesList.isNotEmpty) {
                          firstImage = imagesList.first.toString();
                        } else if (event['image'] is String) {
                          firstImage = event['image'];
                        }

                        if (firstImage != null && firstImage.isNotEmpty) {
                          return Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 2,
                              vertical: 1,
                            ),
                            child: Column(
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(4),
                                  child: Image.file(
                                    File(firstImage),
                                    height: 20,
                                    width: double.infinity,
                                    fit: BoxFit.cover,
                                    errorBuilder: (c, e, s) => Container(
                                      height: 20,
                                      color: Colors.grey.shade300,
                                    ),
                                  ),
                                ),
                                Text(
                                  event['title'] ?? "",
                                  style: const TextStyle(
                                    fontSize: 10,
                                    color: Colors.black,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          );
                        }
                        return Container(
                          width: double.infinity,
                          margin: const EdgeInsets.symmetric(
                            horizontal: 2,
                            vertical: 1,
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 2),
                          decoration: BoxDecoration(
                            color: Color(event['color'] ?? 0xFFFFC107),
                            borderRadius: BorderRadius.circular(2),
                          ),
                          child: Text(
                            event['title'],
                            style: const TextStyle(
                              fontSize: 8,
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  String _getMonthName(int m) {
    const months = [
      "Ocak",
      "Şubat",
      "Mart",
      "Nisan",
      "Mayıs",
      "Haziran",
      "Temmuz",
      "Ağustos",
      "Eylül",
      "Ekim",
      "Kasım",
      "Aralık",
    ];
    return months[m - 1];
  }
}
