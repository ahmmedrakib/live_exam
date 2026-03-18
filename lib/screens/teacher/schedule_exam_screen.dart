import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ScheduleExamScreen extends StatelessWidget {
  const ScheduleExamScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.indigo.shade50,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(100),
        child: ClipRRect(
          borderRadius: const BorderRadius.only(
            bottomRight: Radius.circular(1000),
          ),
          child: AppBar(
            backgroundColor: Colors.indigo,
            elevation: 8,
            iconTheme: const IconThemeData(color: Colors.white, size: 28),
            title: const Text(
              "Schedule Exams",
              style: TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            centerTitle: true,
          ),
        ),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('exams').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text("No Exams Available"));
          }

          final exams = snapshot.data!.docs;

          return ListView.builder(
            itemCount: exams.length,
            itemBuilder: (context, index) {
              final examDoc = exams[index];
              final data = examDoc.data() as Map<String, dynamic>;
              final title = data['title'] ?? "Untitled Exam";

              return ScheduleExamCard(
                examId: examDoc.id,
                title: title,
                existingDuration: data['durationMinutes'],
              );
            },
          );
        },
      ),
    );
  }
}

class ScheduleExamCard extends StatefulWidget {
  final String examId;
  final String title;
  final int? existingDuration;

  const ScheduleExamCard({
    super.key,
    required this.examId,
    required this.title,
    this.existingDuration,
  });

  @override
  State<ScheduleExamCard> createState() => _ScheduleExamCardState();
}

class _ScheduleExamCardState extends State<ScheduleExamCard> {
  DateTime? startDateTime;
  DateTime? endDateTime;
  final _durationController = TextEditingController();

  int? _savedDuration; // 🔹 local state

  @override
  void initState() {
    super.initState();
    _savedDuration = widget.existingDuration; // 🔹 initial value
  }

  Future<void> pickStartTime() async {
    DateTime? date = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime(2100),
    );

    if (date != null) {
      TimeOfDay? time = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.now(),
      );

      if (time != null) {
        setState(() {
          startDateTime = DateTime(
            date.year,
            date.month,
            date.day,
            time.hour,
            time.minute,
          );
        });
      }
    }
  }

  Future<void> pickEndTime() async {
    DateTime? date = await showDatePicker(
      context: context,
      initialDate: startDateTime ?? DateTime.now(),
      firstDate: startDateTime ?? DateTime.now(),
      lastDate: DateTime(2100),
    );

    if (date != null) {
      TimeOfDay? time = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.now(),
      );

      if (time != null) {
        setState(() {
          endDateTime = DateTime(
            date.year,
            date.month,
            date.day,
            time.hour,
            time.minute,
          );
        });
      }
    }
  }

  Future<void> saveSchedule() async {
    if (startDateTime == null || endDateTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please select start & end time")),
      );
      return;
    }

    if (endDateTime!.isBefore(startDateTime!)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("End time must be after start time")),
      );
      return;
    }

    int? durationMinutes = int.tryParse(_durationController.text.trim());
    if (durationMinutes == null || durationMinutes <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please enter valid duration in minutes")),
      );
      return;
    }

    await FirebaseFirestore.instance
        .collection('exams')
        .doc(widget.examId)
        .update({
      "startTime": Timestamp.fromDate(startDateTime!),
      "endTime": Timestamp.fromDate(endDateTime!),
      "durationMinutes": durationMinutes,
    });

    setState(() {
      _savedDuration = durationMinutes; // 🔹 local state update
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Exam scheduled successfully")),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.all(12),
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.title,
                style: const TextStyle(
                    fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),

            ElevatedButton.icon(
              icon: const Icon(Icons.play_arrow),
              label: const Text("Pick Start Time",
                  style: TextStyle(color: Colors.white,fontWeight: FontWeight.bold)),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.black87),
              onPressed: pickStartTime,
            ),
            if (startDateTime != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text("Start: $startDateTime",
                    style: const TextStyle(fontWeight: FontWeight.bold)),
              ),

            const SizedBox(height: 8),

            ElevatedButton.icon(
              icon: const Icon(Icons.stop),
              label: const Text("Pick End Time",
                  style: TextStyle(color: Colors.black,fontWeight: FontWeight.bold)),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.yellow),
              onPressed: pickEndTime,
            ),
            if (endDateTime != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text("End: $endDateTime",
                    style: const TextStyle(fontWeight: FontWeight.bold)),
              ),

            const SizedBox(height: 12),

            TextField(
              controller: _durationController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: "Duration (minutes)",
                border: OutlineInputBorder(),
              ),
            ),

            if (_savedDuration != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  "Duration: $_savedDuration minutes",
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, color: Colors.indigo),
                ),
              ),

            const SizedBox(height: 12),

            ElevatedButton.icon(
              icon: const Icon(Icons.save),
              label: const Text("Save Schedule",
                  style: TextStyle(color: Colors.white,fontWeight: FontWeight.bold)),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.blue),
              onPressed: saveSchedule,
            ),
          ],
        ),
      ),
    );
  }
}
