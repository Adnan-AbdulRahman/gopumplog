import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:excel/excel.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:officialgopumpreport/pages/drawe/reports/homepage.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../add stations.dart';
import '../stations/edit stations/editstations.dart';
import '../stations/stations tiers/station tiers.dart';
import 'add a station/homepage.dart';
import 'all station/all station.dart';
import 'finalreports/homepage.dart';

class AddDrawer extends StatefulWidget {
  const AddDrawer({super.key});

  @override
  State<AddDrawer> createState() => _AddDrawerState();
}

class _AddDrawerState extends State<AddDrawer> {
  static const _primary = Colors.deepOrange;
  static const _bg = Color(0xFFF8FAFC);
  static const _card = Colors.white;

  @override
  Widget build(BuildContext context) {
    return Drawer(
      backgroundColor: _bg,
      child: SafeArea(
        child: Column(
          children: [
            _buildHeader(),

            const SizedBox(height: 10),

            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                children: [
                  _sectionTitle("Reports"),
                  _buildMenuCard(
                    icon: Icons.insert_chart_outlined,
                    title: 'All Reports',
                    onTap: () {
                      Navigator.push(context,
                          MaterialPageRoute(builder: (_) => ReportsPage()));
                    },
                  ),
                  _buildMenuCard(
                    icon: Icons.report,
                    title: 'Final Reports',
                    onTap: () {
                      Navigator.push(context,
                          MaterialPageRoute(builder: (_) => FinalReports()));
                    },
                  ),

                  const SizedBox(height: 12),

                  _sectionTitle("Stations"),
                  _buildMenuCard(
                    icon: Icons.map,
                    title: 'Individual Zones Info',
                    onTap: () {
                      Navigator.push(context,
                          MaterialPageRoute(builder: (_) => ZoneReportPage()));
                    },
                  ),
                  _buildMenuCard(
                    icon: Icons.edit,
                    title: 'Edit Stations',
                    onTap: () {
                      Navigator.push(context,
                          MaterialPageRoute(builder: (_) => Stations()));
                    },
                  ),

                  const SizedBox(height: 12),

                  _sectionTitle("Actions"),
                  _buildMenuCard(
                    icon: Icons.download,
                    title: 'Download All Stations',
                    onTap: () async {
                      await _shareStations();
                    },
                  ),

                  const SizedBox(height: 20),

                  _buildLogoutCard(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Header ─────────────────────────────────────
  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.deepOrange, Colors.orange],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(24),
          bottomRight: Radius.circular(24),
        ),
      ),
      child: Row(
        children: const [
          CircleAvatar(
            radius: 26,
            backgroundColor: Colors.white,
            child: Icon(Icons.bar_chart, color: Colors.deepOrange, size: 28),
          ),
          SizedBox(width: 14),
          Expanded(
            child: Text(
              "Go Sales Reports",
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─── Section Title ─────────────────────────────
  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: Colors.grey,
        ),
      ),
    );
  }

  // ─── Menu Card ─────────────────────────────
  Widget _buildMenuCard({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: ListTile(
        leading: Icon(icon, color: _primary),
        title: Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
        ),
        trailing: const Icon(Icons.arrow_forward_ios, size: 14),
        onTap: onTap,
      ),
    );
  }

  // ─── Logout Card ─────────────────────────────
  Widget _buildLogoutCard() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.red.withOpacity(0.08),
        borderRadius: BorderRadius.circular(14),
      ),
      child: ListTile(
        leading: const Icon(Icons.logout, color: Colors.red),
        title: const Text(
          "Log Out",
          style: TextStyle(
            color: Colors.red,
            fontWeight: FontWeight.w600,
          ),
        ),
        onTap: () {
          FirebaseAuth.instance.signOut();
        },
      ),
    );
  }

  // ─── YOUR ORIGINAL LOGIC (UNCHANGED) ─────────────────────────────
  Future<void> _shareStations() async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection("All Stations")
          .get();

      if (snapshot.docs.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("No stations found")),
        );
        return;
      }

      final excel = Excel.createExcel();
      const sheetName = 'Stations';
      excel.rename(excel.getDefaultSheet()!, sheetName);
      final sheet = excel[sheetName];

      sheet.appendRow([
        TextCellValue("ME"),
        TextCellValue("Station Name"),
        TextCellValue("Zone"),
      ]);

      for (final doc in snapshot.docs) {
        final data = doc.data();
        sheet.appendRow([
          TextCellValue((data['ME'] ?? '').toString()),
          TextCellValue((data['name'] ?? '').toString()),
          TextCellValue((data['zone'] ?? '').toString()),
        ]);
      }

      final bytes = excel.encode();
      if (bytes == null) throw Exception("Failed to encode Excel file");

      final tempDir = await getTemporaryDirectory();
      final filePath = "${tempDir.path}/All_Stations.xlsx";
      final file = File(filePath);
      await file.writeAsBytes(bytes);

      await Share.shareXFiles(
        [XFile(filePath)],
        text: "Goil Stations List",
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error: $e")),
      );
    }
  }
}