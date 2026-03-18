import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class SystemSettingsScreen extends StatefulWidget {
  const SystemSettingsScreen({super.key});

  @override
  State<SystemSettingsScreen> createState() => _SystemSettingsScreenState();
}

class _SystemSettingsScreenState extends State<SystemSettingsScreen> {
  final _durationController = TextEditingController();
  final _maxAttemptsController = TextEditingController();
  final _passMarkController = TextEditingController();

  bool _negativeMarking = false;
  bool _shuffleQuestions = true;
  bool _shuffleOptions = true;
  String _resultVisibility = "Immediate";

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.indigo.shade50,

      // 🔹 AppBar design like Dashboard
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(120),
        child: ClipRRect(
          borderRadius: const BorderRadius.only(bottomRight: Radius.circular(1000)),
          child: AppBar(
            backgroundColor: Colors.indigo,
            elevation: 8,
            automaticallyImplyLeading: true,
            iconTheme: const IconThemeData(color: Colors.white, size: 28),
            title: const Text(
              "System Settings",
              style: TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            _buildCard(
              child: TextField(
                controller: _durationController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: "Exam Duration (minutes)",
                  prefixIcon: Icon(Icons.timer, color: Colors.indigo),
                  border: OutlineInputBorder(),
                ),
              ),
            ),
            const SizedBox(height: 20),

            _buildCard(
              child: TextField(
                controller: _maxAttemptsController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: "Max Attempts",
                  prefixIcon: Icon(Icons.repeat, color: Colors.indigo),
                  border: OutlineInputBorder(),
                ),
              ),
            ),
            const SizedBox(height: 20),

            _buildCard(
              child: TextField(
                controller: _passMarkController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: "Pass Mark (%)",
                  prefixIcon: Icon(Icons.check_circle, color: Colors.indigo),
                  border: OutlineInputBorder(),
                ),
              ),
            ),
            const SizedBox(height: 20),

            _buildCard(
              child: SwitchListTile(
                title: const Text("Enable Negative Marking"),
                value: _negativeMarking,
                activeColor: Colors.indigo,
                onChanged: (val) {
                  setState(() => _negativeMarking = val);
                },
              ),
            ),
            const SizedBox(height: 20),

            _buildCard(
              child: SwitchListTile(
                title: const Text("Shuffle Questions"),
                value: _shuffleQuestions,
                activeColor: Colors.indigo,
                onChanged: (val) {
                  setState(() => _shuffleQuestions = val);
                },
              ),
            ),
            const SizedBox(height: 20),

            _buildCard(
              child: SwitchListTile(
                title: const Text("Shuffle Options"),
                value: _shuffleOptions,
                activeColor: Colors.indigo,
                onChanged: (val) {
                  setState(() => _shuffleOptions = val);
                },
              ),
            ),
            const SizedBox(height: 20),

            _buildCard(
              child: DropdownButtonFormField<String>(
                value: _resultVisibility,
                decoration: const InputDecoration(
                  labelText: "Result Visibility",
                  prefixIcon: Icon(Icons.visibility, color: Colors.indigo),
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(value: "Immediate", child: Text("Immediate")),
                  DropdownMenuItem(value: "Delayed", child: Text("Delayed")),
                ],
                onChanged: (val) {
                  setState(() => _resultVisibility = val!);
                },
              ),
            ),
            const SizedBox(height: 30),

            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.indigo,
                padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () async {
                await FirebaseFirestore.instance.collection('settings').doc('system').set({
                  'examDuration': int.tryParse(_durationController.text) ?? 0,
                  'maxAttempts': int.tryParse(_maxAttemptsController.text) ?? 0,
                  'passMark': int.tryParse(_passMarkController.text) ?? 0,
                  'negativeMarking': _negativeMarking,
                  'shuffleQuestions': _shuffleQuestions,
                  'shuffleOptions': _shuffleOptions,
                  'resultVisibility': _resultVisibility,
                });

                // 🔹 Success Message
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: const Text("✅ Settings Saved Successfully"),
                    backgroundColor: Colors.green,
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                );
              },
              icon: const Icon(Icons.save, color: Colors.white),
              label: const Text(
                "Save Settings",
                style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCard({required Widget child}) {
    return Card(
      elevation: 5,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: Padding(padding: const EdgeInsets.all(16), child: child),
    );
  }
}
