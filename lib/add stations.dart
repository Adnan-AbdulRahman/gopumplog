import 'dart:convert';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class UploadStationsFromCSV {
  final FirebaseFirestore db = FirebaseFirestore.instance;

  Future<void> pickAndUploadStations() async {
    try {
      // Pick CSV file (works on web + mobile)
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['csv'],
        withData: true, // IMPORTANT for web
      );

      if (result == null) {
        print("❌ No file selected");
        return;
      }

      // Get bytes directly (web-safe)
      Uint8List fileBytes = result.files.single.bytes!;
      String rawData = utf8.decode(fileBytes);

      // Convert CSV text → List of rows
      final List<List<dynamic>> csvData = LineSplitter.split(rawData)
          .map((line) => line.split(","))
          .toList();

      if (csvData.isEmpty) {
        print("❌ CSV file is empty");
        return;
      }

      // Assuming header: [Station Name, Zone, ME]
      for (int i = 1; i < csvData.length; i++) {
        final station = csvData[i][0].trim();
        final zone = csvData[i][1].trim();
        final me = csvData[i][2].trim();

        final docId = station.replaceAll(RegExp(r'[\/\\\[\]#\$]'), '-');

        await db.collection("All Stations").doc(docId).set({
          "name": station,
          "zone": zone,
          "ME": me,
          "createdAt": FieldValue.serverTimestamp(),
        });

        print("✅ Uploaded station: $station");
      }

      print("🎉 All stations uploaded successfully!");
    } catch (e) {
      print("❌ Error uploading stations: $e");
    }
  }
}
