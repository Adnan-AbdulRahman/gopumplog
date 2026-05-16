import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AddAStation extends StatefulWidget {
  const AddAStation({super.key});

  @override
  State<AddAStation> createState() => _AddAStationState();
}

class _AddAStationState extends State<AddAStation> {
  final TextEditingController _stationController = TextEditingController();
  String? selectedME;
  String? selectedZone;
  bool isLoading = false;

  // Fetch unique MEs from All Stations
  Future<List<String>> _getUniqueMEs() async {
    final snapshot = await FirebaseFirestore.instance.collection('All Stations').get();
    final allMEs = snapshot.docs.map((doc) => doc['ME']?.toString() ?? '').toSet().toList();
    allMEs.removeWhere((element) => element.isEmpty);
    return allMEs;
  }

  // Fetch unique Zones from All Stations
  Future<List<String>> _getUniqueZones() async {
    final snapshot = await FirebaseFirestore.instance.collection('All Stations').get();
    final allZones = snapshot.docs.map((doc) => doc['zone']?.toString() ?? '').toSet().toList();
    allZones.removeWhere((element) => element.isEmpty);
    return allZones;
  }

  Future<void> _saveStation() async {
    if (_stationController.text.isEmpty || selectedME == null || selectedZone == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please fill in all fields")),
      );
      return;
    }

    try {
      setState(() => isLoading = true);

      await FirebaseFirestore.instance.collection('All Stations').add({
        'name': _stationController.text.trim(),
        'ME': selectedME,
        'zone': selectedZone,
        'createdAt': FieldValue.serverTimestamp(),
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("✅ Station added successfully")),
      );

      // Clear form
      _stationController.clear();
      setState(() {
        selectedME = null;
        selectedZone = null;
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("❌ Error adding station: $e")),
      );
    } finally {
      setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Add Station"),
        backgroundColor: Colors.orange,
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: SingleChildScrollView(
          child: Column(
            children: [
              TextField(
                controller: _stationController,
                decoration: const InputDecoration(
                  labelText: "Station Name",
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.local_gas_station),
                ),
              ),
              const SizedBox(height: 20),

              // ME Dropdown
              FutureBuilder<List<String>>(
                future: _getUniqueMEs(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return const Text("Error loading MEs");
                  }
                  if (!snapshot.hasData || snapshot.data!.isEmpty) {
                    return const Text("No MEs found in Firestore");
                  }
                  return DropdownButtonFormField<String>(
                    value: selectedME,
                    items: snapshot.data!
                        .map((me) => DropdownMenuItem(value: me, child: Text(me)))
                        .toList(),
                    onChanged: (value) => setState(() => selectedME = value),
                    decoration: const InputDecoration(
                      labelText: "Select ME",
                      border: OutlineInputBorder(),
                    ),
                  );
                },
              ),
              const SizedBox(height: 20),

              // Zone Dropdown
              FutureBuilder<List<String>>(
                future: _getUniqueZones(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return const Text("Error loading Zones");
                  }
                  if (!snapshot.hasData || snapshot.data!.isEmpty) {
                    return const Text("No Zones found in Firestore");
                  }
                  return DropdownButtonFormField<String>(
                    value: selectedZone,
                    items: snapshot.data!
                        .map((zone) => DropdownMenuItem(value: zone, child: Text(zone)))
                        .toList(),
                    onChanged: (value) => setState(() => selectedZone = value),
                    decoration: const InputDecoration(
                      labelText: "Select Zone",
                      border: OutlineInputBorder(),
                    ),
                  );
                },
              ),
              const SizedBox(height: 30),

              ElevatedButton.icon(
                icon: const Icon(Icons.save),
                label: isLoading
                    ? const SizedBox(
                    height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white))
                    : const Text("Save Station"),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orange,
                  minimumSize: const Size(double.infinity, 50),
                ),
                onPressed: isLoading ? null : _saveStation,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
