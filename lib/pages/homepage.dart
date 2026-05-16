// lib/pages/homepage/homepage_web.dart
import 'dart:typed_data';
import 'dart:html' as html; // <-- web-only
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:excel/excel.dart' hide Border;
import 'package:cloud_firestore/cloud_firestore.dart';

import 'drawe/drawer.dart';

class Homepage extends StatefulWidget {
  const Homepage({super.key});

  @override
  State<Homepage> createState() => _HomepageState();
}

class _HomepageState extends State<Homepage> with TickerProviderStateMixin {
  String? fileName;
  List<Map<String, dynamic>> reportData = [];
  int numberOfDays = 8;
  bool sortByPercentage = true;
  Map<String, Map<String, String>> stationInfoMap = {};
  List<String> selectedZones = [];

  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;

  // ─── Design tokens ───────────────────────────────────────
  static const _gold = Color(0xFFFFBB00);
  static const _goldLight = Color(0xFFFFF3CC);
  static const _surface = Color(0xFFFAFAFC);
  static const _cardBg = Colors.white;
  static const _ink = Color(0xFF1A1D23);
  static const _inkMuted = Color(0xFF6B7280);
  static const _divider = Color(0xFFE5E7EB);
  static const _green = Color(0xFF10B981);
  static const _orange = Color(0xFFF59E0B);
  static const _red = Color(0xFFEF4444);

  @override
  void initState() {
    super.initState();
    _fadeController =
        AnimationController(vsync: this, duration: const Duration(milliseconds: 500));
    _fadeAnimation =
        CurvedAnimation(parent: _fadeController, curve: Curves.easeOut);
    _loadStationInfo();
  }

  @override
  void dispose() {
    _fadeController.dispose();
    super.dispose();
  }

  // ─── Data / Logic (unchanged) ─────────────────────────────

  Future<void> _loadStationInfo() async {
    try {
      final snapshot =
      await FirebaseFirestore.instance.collection("All Stations").get();
      final Map<String, Map<String, String>> temp = {};
      for (var doc in snapshot.docs) {
        final data = doc.data();
        final station = data["name"]?.toString().trim();
        final zone = data["zone"]?.toString().trim();
        final me = data["ME"]?.toString().trim();
        if (station != null && station.isNotEmpty) {
          temp[station] = {
            "zone": zone ?? "Unknown Zone",
            "ME": me ?? "Unknown ME",
          };
        }
      }
      setState(() => stationInfoMap = temp);
    } catch (e) {
      debugPrint("❌ Error loading stations: $e");
    }
  }

  List<String> getZoneList() {
    final zones =
    stationInfoMap.values.map((e) => e["zone"] ?? "Unknown Zone").toSet().toList();
    zones.sort();
    return zones;
  }

  String getZoneForStation(String station) =>
      stationInfoMap[station]?["zone"] ?? "Unknown Zone";

  String getMEForStation(String station) =>
      stationInfoMap[station]?["ME"] ?? "Unknown ME";

  Future<void> choosePeriod() async {
    final controller = TextEditingController(text: numberOfDays.toString());
    final result = await showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        backgroundColor: _cardBg,
        title: Row(
          children: const [
            Icon(Icons.calendar_today_rounded, color: _gold, size: 22),
            SizedBox(width: 10),
            Text("Reporting Period",
                style: TextStyle(
                    fontWeight: FontWeight.w700, fontSize: 18, color: _ink)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("Enter the number of days to calculate reporting %",
                style: TextStyle(color: _inkMuted, fontSize: 13)),
            const SizedBox(height: 14),
            TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              decoration: InputDecoration(
                filled: true,
                fillColor: _surface,
                hintText: "e.g. 8",
                hintStyle: const TextStyle(color: _inkMuted),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: _divider)),
                enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: _divider)),
                focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: _gold, width: 2)),
                suffixText: "days",
                suffixStyle:
                const TextStyle(color: _inkMuted, fontWeight: FontWeight.w500),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel", style: TextStyle(color: _inkMuted)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: _gold,
              foregroundColor: _ink,
              elevation: 0,
              shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              padding:
              const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
            onPressed: () {
              final days = int.tryParse(controller.text);
              if (days != null && days > 0) Navigator.pop(context, days);
            },
            child: const Text("Confirm",
                style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
    if (result != null) setState(() => numberOfDays = result);
  }

  Future<void> pickAndProcessExcelFile() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['xlsx', 'xls'],
        withData: true,
      );
      if (result == null) {
        _showSnack('No file selected', isError: true);
        return;
      }
      final Uint8List? fileBytes = result.files.single.bytes;
      fileName = result.files.single.name;
      if (fileBytes == null) {
        _showSnack('Could not read file bytes', isError: true);
        return;
      }

      final excel = Excel.decodeBytes(fileBytes);
      final List<Map<String, dynamic>> tempData = [];
      final Sheet sheet = excel.tables[excel.tables.keys.first]!;
      int stationCol = -1;

      if (sheet.maxRows > 0) {
        List<Data?> firstRow = sheet.rows[0];
        for (int i = 0; i < firstRow.length; i++) {
          if ((firstRow[i]?.value ?? "")
              .toString()
              .toLowerCase()
              .contains("station")) {
            stationCol = i;
            break;
          }
        }
      }

      final Map<String, int> stationCounts = {};
      for (var row in sheet.rows.skip(1)) {
        String? station =
        stationCol >= 0 ? row[stationCol]?.value?.toString() : null;
        if (station != null && station.isNotEmpty) {
          stationCounts[station] = (stationCounts[station] ?? 0) + 1;
        }
      }

      stationCounts.forEach((station, count) {
        final int adjustedCount = (count / 2).ceil();
        final double percentage = (adjustedCount / numberOfDays) * 100;
        tempData.add({
          "station": station,
          "zone": getZoneForStation(station),
          "ME": getMEForStation(station),
          "entries": adjustedCount,
          "percentageValue": percentage,
          "percentage": percentage.toStringAsFixed(2),
        });
      });

      tempData.sort((a, b) => b["percentageValue"].compareTo(a["percentageValue"]));
      setState(() => reportData = tempData);
      _fadeController
        ..reset()
        ..forward();
    } catch (e) {
      _showSnack("Error processing Excel: $e", isError: true);
    }
  }

  Future<void> saveReportToFirestore() async {
    try {
      QuerySnapshot snapshot =
      await FirebaseFirestore.instance.collection("reports").get();
      int reportNumber = snapshot.size + 1;
      String reportName = "Report $reportNumber";
      await FirebaseFirestore.instance.collection("reports").doc(reportName).set({
        "fileName": fileName,
        "periodDays": numberOfDays,
        "createdAt": DateTime.now(),
        "data": reportData,
      });
      _showSnack("$reportName saved successfully");
    } catch (e) {
      _showSnack("Error saving report: $e", isError: true);
    }
  }

  List<Map<String, dynamic>> buildMERanking(List<Map<String, dynamic>> data) {
    final Map<String, List<Map<String, dynamic>>> meStations = {};
    for (var item in data) {
      final me = item["ME"] ?? "Unknown ME";
      meStations.putIfAbsent(me, () => []).add(item);
    }
    final List<Map<String, dynamic>> meList = meStations.entries.map((e) {
      final totalPct =
      e.value.fold<double>(0.0, (sum, s) => sum + s["percentageValue"]);
      final avgPct = totalPct / e.value.length;
      final totalEntries =
      e.value.fold<int>(0, (sum, s) => sum + ((s["entries"] ?? 0) as int));
      return {
        "me": e.key,
        "averagePercentage": avgPct,
        "stations": e.value.length,
        "totalEntries": totalEntries,
      };
    }).toList();
    meList.sort((a, b) => b["averagePercentage"].compareTo(a["averagePercentage"]));
    return meList;
  }

  String getPositionSuffix(int n) {
    if (n >= 11 && n <= 13) return "TH";
    switch (n % 10) {
      case 1:
        return "ST";
      case 2:
        return "ND";
      case 3:
        return "RD";
      default:
        return "TH";
    }
  }

  Future<void> downloadReportAsExcel(List<Map<String, dynamic>> data) async {
    final excel = Excel.createExcel();
    final sheet = excel['Report'];
    sheet.appendRow([
      TextCellValue("Station"),
      TextCellValue("Zone"),
      TextCellValue("ME"),
      TextCellValue("Entries"),
      TextCellValue("Percentage"),
    ]);
    for (var item in data) {
      sheet.appendRow([
        TextCellValue(item["station"]),
        TextCellValue(item["zone"]),
        TextCellValue(item["ME"]),
        IntCellValue(item["entries"]),
        TextCellValue("${item["percentage"]}%"),
      ]);
    }
    sheet.appendRow([TextCellValue("")]);
    sheet.appendRow([TextCellValue("ME RANKING (BY AVERAGE PERCENTAGE)")]);
    final meRanking = buildMERanking(data);
    int rank = 0;
    double prevAvg = -1;
    int displayRank = 0;
    for (var me in meRanking) {
      rank++;
      if (me["averagePercentage"] != prevAvg) displayRank = rank;
      prevAvg = me["averagePercentage"];
      sheet.appendRow([
        TextCellValue(
          "${me["me"]} - POSITION: $displayRank${getPositionSuffix(displayRank)}"
              " - Avg: ${me["averagePercentage"].toStringAsFixed(2)}%"
              " - Stations: ${me["stations"]}"
              " - TotalEntries: ${me["totalEntries"]}",
        ),
      ]);
    }
    final bytes = excel.encode()!;
    final blob = html.Blob(
        [bytes], 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet');
    final url = html.Url.createObjectUrlFromBlob(blob);
    html.AnchorElement(href: url)
      ..setAttribute("download", fileName ?? "report.xlsx")
      ..click();
    html.Url.revokeObjectUrl(url);
  }

  Map<String, dynamic> getDashboardSummary() {
    if (reportData.isEmpty) return {};
    double avgPercentage = reportData
        .map((e) => e["percentageValue"] as double)
        .reduce((a, b) => a + b) /
        reportData.length;
    int totalEntries =
    reportData.map((e) => e["entries"] as int).reduce((a, b) => a + b);
    var bestStation = reportData
        .reduce((a, b) => a["percentageValue"] > b["percentageValue"] ? a : b);
    var worstStation = reportData
        .reduce((a, b) => a["percentageValue"] < b["percentageValue"] ? a : b);
    return {
      "average": avgPercentage.toStringAsFixed(2),
      "totalEntries": totalEntries,
      "best": bestStation["station"],
      "worst": worstStation["station"],
    };
  }

  void toggleSorting() {
    setState(() {
      sortByPercentage = !sortByPercentage;
      if (sortByPercentage) {
        reportData
            .sort((a, b) => b["percentageValue"].compareTo(a["percentageValue"]));
      } else {
        reportData.sort((a, b) => a["station"].compareTo(b["station"]));
      }
    });
  }

  void _showSnack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(isError ? Icons.error_outline : Icons.check_circle_outline,
                color: Colors.white, size: 18),
            const SizedBox(width: 10),
            Expanded(child: Text(msg, style: const TextStyle(fontSize: 14))),
          ],
        ),
        backgroundColor: isError ? _red : const Color(0xFF1F2937),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  // ─── UI ───────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final summary = getDashboardSummary();
    final List<Map<String, dynamic>> filteredData = selectedZones.isEmpty
        ? reportData
        : reportData.where((item) => selectedZones.contains(item["zone"])).toList();

    return Scaffold(
      backgroundColor: _surface,
      drawer: Drawer(child: AddDrawer()),
      appBar: _buildAppBar(),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildUploadCard(),
            if (reportData.isNotEmpty) ...[
              const SizedBox(height: 10),
              _buildSummaryCards(summary),
              const SizedBox(height: 16),
              _buildZoneFilterRow(),
              const SizedBox(height: 16),
              _buildActionBar(filteredData),
              const SizedBox(height: 16),
            ],
            const SizedBox(height: 8),
            Expanded(child: _buildStationList(filteredData)),
          ],
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: _cardBg,
      foregroundColor: _ink,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Container(height: 1, color: _divider),
      ),
      title: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: _gold,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.bar_chart_rounded, color: _ink, size: 20),
          ),
          const SizedBox(width: 10),
          const Text(
            "GoSalesLog",
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 20,
              letterSpacing: -0.5,
              color: _ink,
            ),
          ),
        ],
      ),
      actions: [
        if (reportData.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: _PillButton(
              icon: sortByPercentage
                  ? Icons.bar_chart_rounded
                  : Icons.sort_by_alpha_rounded,
              label: sortByPercentage ? "By %" : "A–Z",
              onTap: toggleSorting,
              color: _ink,
              bgColor: _surface,
            ),
          ),
      ],
    );
  }

  Widget _buildUploadCard() {
    return Container(
      decoration: BoxDecoration(
        color: _cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _divider),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 20,
              offset: const Offset(0, 4)),
        ],
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("Import Data",
                        style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 16,
                            color: _ink)),
                    const SizedBox(height: 3),
                    Text(
                      fileName != null
                          ? "📄  $fileName"
                          : "Upload a goEntries Excel sheet to generate your report",
                      style: TextStyle(
                          color: fileName != null ? _ink : _inkMuted,
                          fontSize: 13,
                          fontWeight: fileName != null
                              ? FontWeight.w500
                              : FontWeight.w400),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              _PeriodBadge(days: numberOfDays),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () async {
                await choosePeriod();
                await pickAndProcessExcelFile();
              },
              icon: const Icon(Icons.upload_file_rounded, size: 18),
              label: const Text("Upload goEntries Sheet",
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
              style: ElevatedButton.styleFrom(
                backgroundColor: _gold,
                foregroundColor: _ink,
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCards(Map<String, dynamic> summary) {
    if (summary.isEmpty) return const SizedBox.shrink();
    return Row(
      children: [
        _SummaryCard(
          label: "Avg. Rate",
          value: "${summary["average"]}%",
          icon: Icons.percent_rounded,
          color: _gold,
        ),
        const SizedBox(width: 10),
        _SummaryCard(
          label: "Total Entries",
          value: "${summary["totalEntries"]}",
          icon: Icons.format_list_numbered_rounded,
          color: const Color(0xFF6366F1),
        ),
        const SizedBox(width: 10),
        _SummaryCard(
          label: "Best",
          value: summary["best"] ?? "—",
          icon: Icons.emoji_events_rounded,
          color: _green,
          small: true,
        ),
        const SizedBox(width: 10),
        _SummaryCard(
          label: "Lowest",
          value: summary["worst"] ?? "—",
          icon: Icons.arrow_downward_rounded,
          color: _red,
          small: true,
        ),
      ],
    );
  }

  Widget _buildZoneFilterRow() {
    final zones = getZoneList();
    if (zones.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text("Filter by Zone",
            style: TextStyle(
                fontWeight: FontWeight.w600, fontSize: 13, color: _inkMuted)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: zones.map((zone) {
            final isSelected = selectedZones.contains(zone);
            return GestureDetector(
              onTap: () {
                setState(() {
                  if (isSelected) {
                    selectedZones.remove(zone);
                  } else {
                    selectedZones.add(zone);
                  }
                });
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                decoration: BoxDecoration(
                  color: isSelected ? _gold : _cardBg,
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(
                      color: isSelected ? _gold : _divider, width: 1.5),
                  boxShadow: isSelected
                      ? [
                    BoxShadow(
                        color: _gold.withOpacity(0.3),
                        blurRadius: 6,
                        offset: const Offset(0, 2))
                  ]
                      : [],
                ),
                child: Text(
                  zone,
                  style: TextStyle(
                    color: isSelected ? _ink : _inkMuted,
                    fontWeight:
                    isSelected ? FontWeight.w700 : FontWeight.w500,
                    fontSize: 12,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildActionBar(List<Map<String, dynamic>> filteredData) {
    return Row(
      children: [
        Expanded(
          child: _ActionButton(
            icon: Icons.cloud_upload_rounded,
            label: "Save to Cloud",
            onTap: saveReportToFirestore,
            bgColor: const Color(0xFF1F2937),
            fgColor: Colors.white,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _ActionButton(
            icon: Icons.download_rounded,
            label: "Download Excel",
            onTap: () => downloadReportAsExcel(filteredData),
            bgColor: const Color(0xFF0EA5E9),
            fgColor: Colors.white,
          ),
        ),
      ],
    );
  }

  Widget _buildStationList(List<Map<String, dynamic>> filteredData) {
    if (reportData.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: _goldLight,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.bar_chart_rounded,
                  color: _gold, size: 40),
            ),
            const SizedBox(height: 16),
            const Text("No data yet",
                style: TextStyle(
                    fontSize: 18, fontWeight: FontWeight.w700, color: _ink)),
            const SizedBox(height: 6),
            const Text("Upload a goEntries sheet to see the report",
                style: TextStyle(color: _inkMuted, fontSize: 14)),
          ],
        ),
      );
    }

    if (filteredData.isEmpty) {
      return const Center(
        child: Text("No stations match the selected filters",
            style: TextStyle(color: _inkMuted, fontSize: 14)),
      );
    }

    return FadeTransition(
      opacity: _fadeAnimation,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                "${filteredData.length} Stations",
                style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                    color: _ink),
              ),
              const Spacer(),
              const Text("Ranked by reporting %",
                  style: TextStyle(color: _inkMuted, fontSize: 12)),
            ],
          ),
          const SizedBox(height: 10),

          // ❌ REMOVE Expanded here
          Expanded(
            child: ListView.separated(
              itemCount: filteredData.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final item = filteredData[index];
                return _StationCard(
                  rank: index + 1,
                  item: item,
                );
              },
            ),
          )
        ],
      ),
    );
  }
}

// ─── Reusable UI Components ──────────────────────────────────

class _PeriodBadge extends StatelessWidget {
  final int days;
  const _PeriodBadge({required this.days});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF3CC),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFFFBB00).withOpacity(0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.schedule_rounded,
              size: 13, color: Color(0xFFB45309)),
          const SizedBox(width: 5),
          Text(
            "$days days",
            style: const TextStyle(
                color: Color(0xFFB45309),
                fontWeight: FontWeight.w700,
                fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final bool small;

  const _SummaryCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    this.small = false,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE5E7EB)),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withOpacity(0.03),
                blurRadius: 12,
                offset: const Offset(0, 2)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: color.withOpacity(0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: color, size: 15),
            ),
            const SizedBox(height: 10),
            Text(
              value,
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: small ? 12 : 18,
                color: const Color(0xFF1A1D23),
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 2),
            Text(label,
                style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF6B7280),
                    fontWeight: FontWeight.w500)),
          ],
        ),
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color bgColor;
  final Color fgColor;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
    required this.bgColor,
    required this.fgColor,
  });

  @override
  Widget build(BuildContext context) {
    return ElevatedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 16),
      label: Text(label,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
      style: ElevatedButton.styleFrom(
        backgroundColor: bgColor,
        foregroundColor: fgColor,
        elevation: 0,
        padding: const EdgeInsets.symmetric(vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}

class _PillButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color color;
  final Color bgColor;

  const _PillButton({
    required this.icon,
    required this.label,
    required this.onTap,
    required this.color,
    required this.bgColor,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFE5E7EB)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 6),
            Text(label,
                style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.w600,
                    fontSize: 12)),
          ],
        ),
      ),
    );
  }
}

class _StationCard extends StatelessWidget {
  final int rank;
  final Map<String, dynamic> item;

  const _StationCard({required this.rank, required this.item});

  Color get _rankColor {
    if (rank == 1) return const Color(0xFFFFBB00);
    if (rank == 2) return const Color(0xFF9CA3AF);
    if (rank == 3) return const Color(0xFFCD7F32);
    return const Color(0xFFE5E7EB);
  }

  Color get _pctColor {
    final pct = item["percentageValue"] as double;
    if (pct >= 80) return const Color(0xFF10B981);
    if (pct >= 40) return const Color(0xFFF59E0B);
    return const Color(0xFFEF4444);
  }

  @override
  Widget build(BuildContext context) {
    final pct = (item["percentageValue"] as double).clamp(0.0, 100.0);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE5E7EB)),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.025),
              blurRadius: 10,
              offset: const Offset(0, 2)),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          // Rank badge
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: _rankColor.withOpacity(rank <= 3 ? 0.15 : 0.07),
              shape: BoxShape.circle,
              border: Border.all(
                  color: _rankColor.withOpacity(rank <= 3 ? 0.5 : 0.2),
                  width: 1.5),
            ),
            child: Center(
              child: Text(
                "$rank",
                style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                    color: rank <= 3 ? _rankColor : const Color(0xFF9CA3AF)),
              ),
            ),
          ),
          const SizedBox(width: 12),
          // Details
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item["station"],
                  style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      color: Color(0xFF1A1D23)),
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    _MetaChip(
                        icon: Icons.location_on_rounded,
                        text: item["zone"]),
                    const SizedBox(width: 8),
                    _MetaChip(
                        icon: Icons.person_rounded, text: item["ME"]),
                    const SizedBox(width: 8),
                    _MetaChip(
                        icon: Icons.edit_note_rounded,
                        text: "${item["entries"]} entries"),
                  ],
                ),
                const SizedBox(height: 8),
                // Progress bar
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: pct / 100,
                    minHeight: 5,
                    backgroundColor: const Color(0xFFF3F4F6),
                    valueColor: AlwaysStoppedAnimation<Color>(_pctColor),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          // Percentage
          Container(
            padding:
            const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: _pctColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              "${item["percentage"]}%",
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 14,
                color: _pctColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  final IconData icon;
  final String text;

  const _MetaChip({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 11, color: const Color(0xFF9CA3AF)),
        const SizedBox(width: 3),
        Text(
          text,
          style: const TextStyle(
              fontSize: 11,
              color: Color(0xFF6B7280),
              fontWeight: FontWeight.w500),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}