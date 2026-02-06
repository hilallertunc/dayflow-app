import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:image_picker/image_picker.dart';

class EventDetailScreen extends StatefulWidget {
  final Map<String, dynamic> data;
  final String? eventId;

  const EventDetailScreen({super.key, required this.data, this.eventId});

  @override
  State<EventDetailScreen> createState() => _EventDetailScreenState();
}

class _EventDetailScreenState extends State<EventDetailScreen> {
  late Map<String, dynamic> currentData;
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    currentData = widget.data;
  }
  //etkinligi silme
  Future<void> _deleteEvent() async {
    final confirm = await showDialog<bool>(context: context, builder: (c) => AlertDialog(title: const Text("Emin misin?"), content: const Text("Bu kayıt tamamen silinecek."), actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: const Text("İptal")), TextButton(onPressed: () => Navigator.pop(c, true), child: const Text("SİL", style: TextStyle(color: Colors.red))),],),);
    if (confirm == true && widget.eventId != null) {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {await FirebaseFirestore.instance.collection('users').doc(user.uid).collection('events').doc(widget.eventId).delete();}
      Navigator.pop(context);
    }
  }

  // duzenleme penceresi
  Future<void> _showEditDialog() async {
    final bool isMemory = currentData['isMemory'] ?? false;

    // Ortak Controllerlar
    final titleController = TextEditingController(text: currentData['title']);

    // Ani Controllerlar
    final memoryTitleController = TextEditingController(text: currentData['memoryTitle']);
    final descController = TextEditingController(text: currentData['desc']);

    //resim listeleri
    List<dynamic> currentImages = List.from(currentData['images'] ?? []);
    // tekli resim
    if (currentImages.isEmpty && currentData['image'] != null) {
      currentImages.add(currentData['image']);
    }
    List<XFile> newImageFiles = [];

    // Saat ve Tarih
    TimeOfDay selectedTime = TimeOfDay.now();
    if(!isMemory && currentData['startTime'] != null && currentData['startTime'].toString().contains(':')) {
      var parts = currentData['startTime'].split(':');
      selectedTime = TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1]));
    }
    bool isCountdown = currentData['isCountdown'] ?? false;
    DateTime selectedDate = (currentData['date'] as Timestamp).toDate();

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => Container(
          height: MediaQuery.of(context).size.height * (isMemory ? 0.85 : 0.65), // Anı ise daha yüksek
          padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
          decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(30)),),
          child: Column(
            children: [
              Center(child: Container(margin: const EdgeInsets.only(top: 12), width: 50, height: 5, decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(10)))),

              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text("Düzenle", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    TextButton(
                      onPressed: () async {
                        if (widget.eventId != null) {
                          final user = FirebaseAuth.instance.currentUser;
                          if (user != null) {
                            Map<String, dynamic> newData = {};

                            if (isMemory) {
                              // ani guncelleme
                              // yeni resim yollari al
                              List<String> newPaths = newImageFiles.map((e) => e.path).toList();
                              // mevcut yenileri birlestir
                              List<dynamic> finalImages = [...currentImages, ...newPaths];
                              // gorev guncelleme
                              newData = {
                                "title": memoryTitleController.text.isNotEmpty ? memoryTitleController.text : "Anı",
                                "memoryTitle": memoryTitleController.text,
                                "desc": descController.text,
                                "images": finalImages,
                                "date": Timestamp.fromDate(selectedDate),
                              };
                            } else {
                              // gorev guncelle
                              newData = {
                                "title": titleController.text,
                                "date": Timestamp.fromDate(selectedDate),
                                "startTime": "${selectedTime.hour.toString().padLeft(2, '0')}:${selectedTime.minute.toString().padLeft(2, '0')}",
                                "isCountdown": isCountdown,
                              };
                            }

                            await FirebaseFirestore.instance.collection('users').doc(user.uid).collection('events').doc(widget.eventId).update(newData);
                            setState(() { currentData.addAll(newData); });
                          }
                          Navigator.pop(context);
                        }
                      },
                      child: const Text("GÜNCELLE", style: TextStyle(color: Color(0xFFFFC107), fontSize: 16, fontWeight: FontWeight.bold)),
                    ),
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
                      // gorev ise guncellenilecek yerler
                      if (!isMemory) ...[
                        TextField(controller: titleController, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold), decoration: const InputDecoration(labelText: "Başlık", border: InputBorder.none),),
                        const SizedBox(height: 20),
                        Row(children: [GestureDetector(onTap: () async {final d = await showDatePicker(context: context, initialDate: selectedDate, firstDate: DateTime(2020), lastDate: DateTime(2030), locale: const Locale('tr', 'TR')); if (d != null) setDialogState(() => selectedDate = d);}, child: Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(10)), child: Text("${selectedDate.day}.${selectedDate.month}.${selectedDate.year}", style: const TextStyle(fontWeight: FontWeight.bold)),),), const SizedBox(width: 15), GestureDetector(onTap: () async {final t = await showTimePicker(context: context, initialTime: selectedTime, builder: (c, child) => MediaQuery(data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true), child: child!)); if (t != null) setDialogState(() => selectedTime = t);}, child: Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(10)), child: Text("${selectedTime.hour.toString().padLeft(2, '0')}:${selectedTime.minute.toString().padLeft(2, '0')}", style: const TextStyle(fontWeight: FontWeight.bold)),),),]),
                        const SizedBox(height: 20),
                        SwitchListTile(title: const Text("Geri Sayım"), value: isCountdown, activeColor: const Color(0xFFFFC107), onChanged: (val) => setDialogState(() => isCountdown = val),),
                      ],

                      // ani ise
                      if (isMemory) ...[
                        // tarih degistirme
                        GestureDetector(onTap: () async {final d = await showDatePicker(context: context, initialDate: selectedDate, firstDate: DateTime(2020), lastDate: DateTime(2030), locale: const Locale('tr', 'TR')); if (d != null) setDialogState(() => selectedDate = d);}, child: Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(10)), child: Row(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.calendar_today, size: 16), const SizedBox(width: 8), Text("${selectedDate.day} ${_getMonthName(selectedDate.month)} ${selectedDate.year}", style: const TextStyle(fontWeight: FontWeight.bold)),]),),),
                        const SizedBox(height: 20),
                        TextField(controller: memoryTitleController, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold), decoration: const InputDecoration(labelText: "Anı Başlığı", border: OutlineInputBorder()),),
                        const SizedBox(height: 15),
                        TextField(controller: descController, maxLines: 3, decoration: const InputDecoration(labelText: "Açıklama", border: OutlineInputBorder()),),
                        const SizedBox(height: 20),

                        const Text("Fotoğraflar", style: TextStyle(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 10),
                        // fotograf listesi
                        SizedBox(
                          height: 100,
                          child: ListView(
                            scrollDirection: Axis.horizontal,
                            children: [
                              // mevcut fotolar
                              ...currentImages.asMap().entries.map((entry) {
                                int idx = entry.key;
                                String path = entry.value;
                                return Stack(children: [Container(margin: const EdgeInsets.only(right: 10), child: ClipRRect(borderRadius: BorderRadius.circular(10), child: Image.file(File(path), height: 100, width: 100, fit: BoxFit.cover))), Positioned(right: 0, top: 0, child: GestureDetector(onTap: () => setDialogState(() => currentImages.removeAt(idx)), child: Container(padding: const EdgeInsets.all(2), decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle), child: const Icon(Icons.close, size: 14, color: Colors.white)),),)]);
                              }).toList(),
                              // yeni eklenenler
                              ...newImageFiles.asMap().entries.map((entry) {
                                int idx = entry.key;
                                XFile file = entry.value;
                                return Stack(children: [Container(margin: const EdgeInsets.only(right: 10), child: ClipRRect(borderRadius: BorderRadius.circular(10), child: Image.file(File(file.path), height: 100, width: 100, fit: BoxFit.cover))), Positioned(right: 0, top: 0, child: GestureDetector(onTap: () => setDialogState(() => newImageFiles.removeAt(idx)), child: Container(padding: const EdgeInsets.all(2), decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle), child: const Icon(Icons.close, size: 14, color: Colors.white)),),)]);
                              }).toList(),
                              // Ekleme Butonu
                              GestureDetector(
                                onTap: () async {
                                  final List<XFile> picked = await _picker.pickMultiImage();
                                  if (picked.isNotEmpty) setDialogState(() => newImageFiles.addAll(picked));
                                },
                                child: Container(width: 100, height: 100, decoration: BoxDecoration(color: Colors.grey.shade200, borderRadius: BorderRadius.circular(10)), child: const Icon(Icons.add_a_photo, color: Colors.grey),),
                              ),
                            ],
                          ),
                        )
                      ],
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
    final title = currentData['title'] ?? "Başlıksız";
    final time = currentData['startTime'] ?? "";
    final colorValue = currentData['color'] ?? 0xFFFFC107;
    final date = (currentData['date'] as Timestamp).toDate();
    final dateStr = DateFormat('d MMMM yyyy', 'tr_TR').format(date);

    final memoryTitle = currentData['memoryTitle'];
    final desc = currentData['desc'];
    final bool isMemory = currentData['isMemory'] ?? false;

    // resim listesi alma
    List<dynamic> images = currentData['images'] ?? [];
    // eski veri
    if (images.isEmpty && currentData['image'] != null) {
      images.add(currentData['image']);
    }

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(backgroundColor: Colors.white, elevation: 0, leading: IconButton(icon: const Icon(Icons.arrow_back, color: Colors.black), onPressed: () => Navigator.pop(context)), title: const Text("Detaylar", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)), actions: [IconButton(icon: const Icon(Icons.edit, color: Colors.blue), onPressed: _showEditDialog,), IconButton(icon: const Icon(Icons.delete, color: Colors.red), onPressed: _deleteEvent,), const SizedBox(width: 10),],),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [Icon(Icons.circle, color: Color(colorValue), size: 16), const SizedBox(width: 10), Text(dateStr, style: TextStyle(color: Colors.grey.shade600, fontWeight: FontWeight.bold)), const Spacer(), if(!isMemory) Text(time, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),],),
            const SizedBox(height: 20),
            Text(title, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
            const SizedBox(height: 30), const Divider(), const SizedBox(height: 20),

            if (isMemory) ...[
              const Text("ANI KÖŞESİ", style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.pinkAccent, letterSpacing: 1.2)),
              const SizedBox(height: 15),
              if (memoryTitle != null && memoryTitle.toString().isNotEmpty && memoryTitle != title)
                Text(memoryTitle, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w600)),
              const SizedBox(height: 10),
              if (desc != null && desc.toString().isNotEmpty)
                Text(desc, style: const TextStyle(fontSize: 16, height: 1.5, color: Colors.black87)),
              const SizedBox(height: 20),

              // coklu resim
              if (images.isNotEmpty)
                SizedBox(
                  height: 250, // galeri yuksekligi
                  child: PageView.builder(
                    itemCount: images.length,
                    controller: PageController(viewportFraction: 0.9),
                    itemBuilder: (context, index) {
                      return Container(
                        margin: const EdgeInsets.symmetric(horizontal: 5),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: Image.file(File(images[index]), fit: BoxFit.cover),
                        ),
                      );
                    },
                  ),
                ),
            ],

            if (!isMemory) Center(child: Column(children: [const SizedBox(height: 50), Icon(Icons.check_circle_outline, size: 80, color: Colors.grey.shade200), const SizedBox(height: 10), const Text("Sadece bir görev.", style: TextStyle(color: Colors.grey)),],),)
          ],
        ),
      ),
    );
  }
  String _getMonthName(int m) {const months = ["Ocak", "Şubat", "Mart", "Nisan", "Mayıs", "Haziran", "Temmuz", "Ağustos", "Eylül", "Ekim", "Kasım", "Aralık"]; return months[m - 1];}
}