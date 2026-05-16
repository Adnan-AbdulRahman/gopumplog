// lib/pages/final_reports.dart
import 'dart:html' as html;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:excel/excel.dart' hide Border;
import 'package:flutter/material.dart';

class FinalReports extends StatefulWidget {
  const FinalReports({super.key});

  @override
  State<FinalReports> createState() => _FinalReportsState();
}

class _FinalReportsState extends State<FinalReports>
    with SingleTickerProviderStateMixin {
  String? selectedZone;
  List<Map<String, dynamic>> stations = [];
  bool loadingStations = false;

  // ── extras
  String searchQuery = '';
  String sortField = 'entries'; // 'entries' | 'percentage' | 'name'
  bool sortAsc = false;

  late AnimationController _animCtrl;
  late Animation<double> _fadeAnim;

  // ─── Design tokens ──────────────────────────────────────
  static const _blue = Color(0xFF2563EB);
  static const _blueLight = Color(0xFFEFF6FF);
  static const _surface = Color(0xFFF8F9FC);
  static const _cardBg = Colors.white;
  static const _ink = Color(0xFF111827);
  static const _inkMuted = Color(0xFF6B7280);
  static const _divider = Color(0xFFE5E7EB);
  static const _green = Color(0xFF10B981);
  static const _orange = Color(0xFFF59E0B);
  static const _red = Color(0xFFEF4444);

  final List<String> zones = [
    "UpperMiddleBelt",
    "Middle Belt",
    "North North west",
    "South",
    "South east",
    "Tema",
    "Takoradi",
  ];

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 450));
    _fadeAnim =
        CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut);
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    super.dispose();
  }

  // ─── Logic (unchanged) ──────────────────────────────────

  Future<List<Map<String, dynamic>>> fetchStationsWithReports(
      String zone) async {
    setState(() {
      loadingStations = true;
      stations = [];
      searchQuery = '';
    });

    try {
      final firestore = FirebaseFirestore.instance;

      final stationSnapshot = await firestore
          .collection("All Stations")
          .where("zone", isEqualTo: zone)
          .get();

      List<Map<String, dynamic>> stationList =
      stationSnapshot.docs.map((doc) {
        return {
          "name": (doc.data()["name"] ?? '').toString(),
          "zone": (doc.data()["zone"] ?? '').toString(),
          "entries": 0,
          "percentage": 0.0,
          "ME": (doc.data()["ME"] ?? 'Unknown ME').toString(),
        };
      }).toList();

      final reportDoc = await firestore
          .collection("reports")
          .doc("Report 1")
          .get();

      if (reportDoc.exists && reportDoc.data() != null) {
        List<dynamic> reportData =
        List<dynamic>.from(reportDoc.data()!["data"] ?? []);

        final Map<String, Map<String, dynamic>> reportMap = {};
        for (var entry in reportData) {
          if (entry == null) continue;
          final stationName = entry["station"]?.toString() ?? '';
          reportMap[stationName] = {
            "entries": _toIntSafe(entry["entries"]),
            "percentage": _toDoubleSafe(entry["percentage"]),
          };
        }

        for (var station in stationList) {
          final name = station["name"] ?? '';
          if (reportMap.containsKey(name)) {
            station["entries"] = reportMap[name]!["entries"];
            station["percentage"] = reportMap[name]!["percentage"];
          }
        }
      }

      stationList.sort((a, b) {
        final ai = _toIntSafe(a["entries"]);
        final bi = _toIntSafe(b["entries"]);
        return bi.compareTo(ai);
      });

      setState(() => stations = stationList);
      _animCtrl
        ..reset()
        ..forward();
      return stationList;
    } catch (e) {
      debugPrint("Error fetching stations: $e");
      setState(() => stations = []);
      return [];
    } finally {
      setState(() => loadingStations = false);
    }
  }

  int _toIntSafe(dynamic value) {
    if (value == null) return 0;
    if (value is int) return value;
    if (value is double) return value.toInt();
    return int.tryParse(value.toString()) ?? 0;
  }

  double _toDoubleSafe(dynamic value) {
    if (value == null) return 0.0;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    return double.tryParse(value.toString()) ?? 0.0;
  }

  String getPositionSuffix(int number) {
    if (number >= 11 && number <= 13) return "TH";
    switch (number % 10) {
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

  Future<void> exportToExcel(String zone) async {
    if (stations.isEmpty) {
      _showSnack("No data available to export.", isError: true);
      return;
    }
    try {
      final excel = Excel.createExcel();
      const sheetName = 'FinalReports';
      excel.rename(excel.getDefaultSheet()!, sheetName);
      final sheet = excel[sheetName];
      excel.setDefaultSheet(sheetName);

      final titleStyle =
      CellStyle(bold: true, fontSize: 18, horizontalAlign: HorizontalAlign.Center);
      final headerStyle = CellStyle(bold: true, fontSize: 12);
      final normalStyle = CellStyle(fontSize: 11);
      final redTextStyle = CellStyle(fontColorHex: ExcelColor.red);

      sheet.appendRow([TextCellValue("Final Reports - $zone")]);
      sheet.appendRow([TextCellValue("")]);
      sheet.appendRow([
        TextCellValue("Name of Station"),
        TextCellValue("Zone"),
        TextCellValue("Entries"),
        TextCellValue("Percentage"),
        TextCellValue("ME"),
      ]);

      const headerRowIndex = 2;
      for (int col = 0; col < 5; col++) {
        sheet
            .cell(CellIndex.indexByColumnRow(
            columnIndex: col, rowIndex: headerRowIndex))
            .cellStyle = headerStyle;
      }

      int rowIndex = headerRowIndex + 1;
      for (var station in stations) {
        final entries = _toIntSafe(station["entries"]);
        final percentage = _toDoubleSafe(station["percentage"]);
        sheet.appendRow([
          TextCellValue(station["name"]?.toString() ?? ''),
          TextCellValue(station["zone"]?.toString() ?? ''),
          IntCellValue(entries),
          TextCellValue("${percentage.toStringAsFixed(2)}%"),
          TextCellValue(station["ME"]?.toString() ?? ''),
        ]);
        final style = entries == 0 ? redTextStyle : normalStyle;
        for (int col = 0; col < 5; col++) {
          sheet
              .cell(CellIndex.indexByColumnRow(
              columnIndex: col, rowIndex: rowIndex))
              .cellStyle = style;
        }
        rowIndex++;
      }

      sheet.appendRow([TextCellValue("")]);
      rowIndex++;

      final totalStations = stations.length;
      final stationsWithEntries =
          stations.where((s) => _toIntSafe(s["entries"]) > 0).length;
      final stationsWithZero = totalStations - stationsWithEntries;
      final totalEntries = stations.fold<int>(
          0, (sum, s) => sum + _toIntSafe(s["entries"]));

      sheet.appendRow([TextCellValue("SUMMARY:")]);
      rowIndex++;
      sheet
          .cell(CellIndex.indexByColumnRow(
          columnIndex: 0, rowIndex: rowIndex - 1))
          .cellStyle = headerStyle;

      sheet.appendRow(
          [TextCellValue("Total Stations: $totalStations")]);
      sheet.appendRow(
          [TextCellValue("Total Entries: $totalEntries")]);
      sheet.appendRow([
        TextCellValue(
            "Remark: Only $stationsWithEntries out of $totalStations stations made any entry")
      ]);
      sheet.appendRow([
        TextCellValue(
            "NEGATIVE TAKE: $stationsWithZero stations have 0% entries.")
      ]);
      rowIndex += 4;

      sheet.appendRow([TextCellValue("")]);
      sheet.appendRow(
          [TextCellValue("ME'S RANKING (BY AVERAGE PERCENTAGE):")]);
      sheet
          .cell(CellIndex.indexByColumnRow(
          columnIndex: 0, rowIndex: rowIndex + 1))
          .cellStyle = headerStyle;
      rowIndex += 2;

      final Map<String, List<Map<String, dynamic>>> meStations = {};
      for (var st in stations) {
        final meName = st["ME"]?.toString() ?? "Unknown";
        meStations.putIfAbsent(meName, () => []).add(st);
      }

      final List<Map<String, dynamic>> meList =
      meStations.entries.map((e) {
        final totalPct = e.value.fold<double>(
            0.0, (sum, s) => sum + _toDoubleSafe(s["percentage"]));
        final avgPct =
        e.value.isNotEmpty ? totalPct / e.value.length : 0.0;
        final totalEntriesForMe = e.value.fold<int>(
            0, (sum, s) => sum + _toIntSafe(s["entries"]));
        return {
          "me": e.key,
          "averagePercentage": avgPct,
          "stations": e.value.length,
          "totalEntries": totalEntriesForMe,
        };
      }).toList();

      meList.sort((a, b) =>
          b["averagePercentage"].compareTo(a["averagePercentage"]));

      int rankIdx = 0;
      for (var meData in meList) {
        rankIdx++;
        final avg = meData["averagePercentage"] as double;
        sheet.appendRow([
          TextCellValue(
              "${meData["me"]} - POSITION: $rankIdx${getPositionSuffix(rankIdx)} - Avg: ${avg.toStringAsFixed(2)}% - Stations: ${meData["stations"]} - TotalEntries: ${meData["totalEntries"]}"),
        ]);
      }

      final fileBytes = excel.encode();
      if (fileBytes == null) {
        _showSnack("Failed to create Excel file.", isError: true);
        return;
      }

      final blob = html.Blob([fileBytes],
          'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet');
      final url = html.Url.createObjectUrlFromBlob(blob);
      html.AnchorElement(href: url)
        ..setAttribute("download", "FinalReports_$zone.xlsx")
        ..click();
      html.Url.revokeObjectUrl(url);

      _showSnack("Downloaded FinalReports_$zone.xlsx");
    } catch (e) {
      debugPrint("Error exporting: $e");
      _showSnack("Error exporting: $e", isError: true);
    }
  }

  void _showSnack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(children: [
          Icon(
              isError
                  ? Icons.error_outline_rounded
                  : Icons.check_circle_outline_rounded,
              color: Colors.white,
              size: 18),
          const SizedBox(width: 10),
          Expanded(
              child: Text(msg, style: const TextStyle(fontSize: 14))),
        ]),
        backgroundColor:
        isError ? _red : const Color(0xFF1F2937),
        behavior: SnackBarBehavior.floating,
        shape:
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  // ─── Sorting & filtering ─────────────────────────────────

  void _changeSort(String field) {
    setState(() {
      if (sortField == field) {
        sortAsc = !sortAsc;
      } else {
        sortField = field;
        sortAsc = false;
      }
    });
  }

  List<Map<String, dynamic>> get _displayList {
    List<Map<String, dynamic>> list = stations.where((s) {
      if (searchQuery.isEmpty) return true;
      final q = searchQuery.toLowerCase();
      return (s['name'] ?? '').toString().toLowerCase().contains(q) ||
          (s['ME'] ?? '').toString().toLowerCase().contains(q);
    }).toList();

    list.sort((a, b) {
      int cmp;
      if (sortField == 'entries') {
        cmp = _toIntSafe(a['entries'])
            .compareTo(_toIntSafe(b['entries']));
      } else if (sortField == 'percentage') {
        cmp = _toDoubleSafe(a['percentage'])
            .compareTo(_toDoubleSafe(b['percentage']));
      } else {
        cmp = (a['name'] ?? '').toString().compareTo(
            (b['name'] ?? '').toString());
      }
      return sortAsc ? cmp : -cmp;
    });
    return list;
  }

  // ─── Summary helpers ─────────────────────────────────────

  Map<String, dynamic> get _summary {
    if (stations.isEmpty) return {};
    final total = stations.length;
    final active =
        stations.where((s) => _toIntSafe(s['entries']) > 0).length;
    final totalEntries =
    stations.fold<int>(0, (s, e) => s + _toIntSafe(e['entries']));
    final avgPct = stations
        .fold<double>(
        0, (s, e) => s + _toDoubleSafe(e['percentage'])) /
        total;
    return {
      'total': total,
      'active': active,
      'inactive': total - active,
      'totalEntries': totalEntries,
      'avgPct': avgPct,
    };
  }

  // ─── UI ──────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final display = _displayList;
    final summary = _summary;

    return Scaffold(
      backgroundColor: _surface,
      appBar: _buildAppBar(),
      body: Column(
        children: [
          _buildHeader(),
          if (stations.isNotEmpty && !loadingStations) ...[
            _buildSummaryCards(summary),
            _buildSearchAndSort(),
          ],
          Expanded(child: _buildBody(display, summary)),
        ],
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
      title: Row(children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: _blue,
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Icon(Icons.assessment_rounded,
              color: Colors.white, size: 18),
        ),
        const SizedBox(width: 10),
        const Text(
          "Final Reports",
          style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 20,
              letterSpacing: -0.4,
              color: _ink),
        ),
      ]),
      actions: [
        if (selectedZone != null && stations.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: _PillButton(
              icon: Icons.download_rounded,
              label: "Export",
              onTap: () => exportToExcel(selectedZone!),
              bgColor: _blue,
              fgColor: Colors.white,
            ),
          ),
      ],
    );
  }

  Widget _buildHeader() {
    return Container(
      color: _cardBg,
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("Select Zone",
              style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                  color: _inkMuted,
                  letterSpacing: 0.4)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: zones.map((zone) {
              final isSelected = selectedZone == zone;
              return GestureDetector(
                onTap: () {
                  setState(() => selectedZone = zone);
                  fetchStationsWithReports(zone);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 9),
                  decoration: BoxDecoration(
                    color: isSelected ? _blue : _surface,
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(
                        color: isSelected ? _blue : _divider,
                        width: 1.5),
                    boxShadow: isSelected
                        ? [
                      BoxShadow(
                          color: _blue.withOpacity(0.25),
                          blurRadius: 8,
                          offset: const Offset(0, 3))
                    ]
                        : [],
                  ),
                  child: Text(
                    zone,
                    style: TextStyle(
                      color:
                      isSelected ? Colors.white : _inkMuted,
                      fontWeight: isSelected
                          ? FontWeight.w700
                          : FontWeight.w500,
                      fontSize: 13,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCards(Map<String, dynamic> summary) {
    if (summary.isEmpty) return const SizedBox.shrink();
    return Container(
      color: _cardBg,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Column(
        children: [
          Container(height: 1, color: _divider),
          const SizedBox(height: 14),
          Row(children: [
            _StatCard(
              label: "Total",
              value: "${summary['total']}",
              icon: Icons.location_city_rounded,
              color: _blue,
            ),
            const SizedBox(width: 8),
            _StatCard(
              label: "Active",
              value: "${summary['active']}",
              icon: Icons.check_circle_rounded,
              color: _green,
            ),
            const SizedBox(width: 8),
            _StatCard(
              label: "Inactive",
              value: "${summary['inactive']}",
              icon: Icons.cancel_rounded,
              color: _red,
            ),
            const SizedBox(width: 8),
            _StatCard(
              label: "Avg %",
              value:
              "${(summary['avgPct'] as double).toStringAsFixed(1)}%",
              icon: Icons.percent_rounded,
              color: _orange,
            ),
          ]),
        ],
      ),
    );
  }

  Widget _buildSearchAndSort() {
    return Container(
      color: _cardBg,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(height: 1, color: _divider),
          const SizedBox(height: 12),
          // Search bar
          TextField(
            onChanged: (v) => setState(() => searchQuery = v),
            style:
            const TextStyle(fontSize: 14, color: _ink),
            decoration: InputDecoration(
              hintText: "Search station or ME…",
              hintStyle:
              const TextStyle(color: _inkMuted, fontSize: 14),
              prefixIcon: const Icon(Icons.search_rounded,
                  color: _inkMuted, size: 20),
              filled: true,
              fillColor: _surface,
              contentPadding:
              const EdgeInsets.symmetric(vertical: 12),
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: _divider)),
              enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: _divider)),
              focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide:
                  const BorderSide(color: _blue, width: 1.5)),
            ),
          ),
          const SizedBox(height: 10),
          // Sort chips
          Row(children: [
            const Text("Sort",
                style: TextStyle(
                    color: _inkMuted,
                    fontWeight: FontWeight.w600,
                    fontSize: 13)),
            const SizedBox(width: 10),
            _SortChip(
                label: "Entries",
                field: "entries",
                currentSort: sortField,
                asc: sortAsc,
                onTap: _changeSort),
            const SizedBox(width: 6),
            _SortChip(
                label: "%",
                field: "percentage",
                currentSort: sortField,
                asc: sortAsc,
                onTap: _changeSort),
            const SizedBox(width: 6),
            _SortChip(
                label: "Name",
                field: "name",
                currentSort: sortField,
                asc: sortAsc,
                onTap: _changeSort),
          ]),
        ],
      ),
    );
  }

  Widget _buildBody(
      List<Map<String, dynamic>> display,
      Map<String, dynamic> summary) {
    if (selectedZone == null) {
      return _EmptyState(
        icon: Icons.assessment_outlined,
        title: "No Zone Selected",
        subtitle:
        "Select a zone above to load the final report for that area",
        color: _blue,
      );
    }
    if (loadingStations) {
      return const Center(
        child: CircularProgressIndicator(color: _blue),
      );
    }
    if (stations.isEmpty) {
      return _EmptyState(
        icon: Icons.inbox_rounded,
        title: "No Data Found",
        subtitle:
        "No stations or report data found for $selectedZone",
        color: _inkMuted,
      );
    }
    if (display.isEmpty) {
      return const Center(
        child: Text("No results match your search.",
            style: TextStyle(color: _inkMuted, fontSize: 14)),
      );
    }

    // compute max entries for relative bar scaling
    final maxEntries = display
        .map((s) => _toIntSafe(s['entries']))
        .fold<int>(0, (a, b) => a > b ? a : b);

    return FadeTransition(
      opacity: _fadeAnim,
      child: ListView.separated(
        padding:
        const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        itemCount: display.length,
        separatorBuilder: (_, __) => const SizedBox(height: 8),
        itemBuilder: (context, index) {
          final station = display[index];
          return _StationCard(
            rank: index + 1,
            station: station,
            maxEntries: maxEntries,
            toIntSafe: _toIntSafe,
            toDoubleSafe: _toDoubleSafe,
          );
        },
      ),
    );
  }
}

// ─── Reusable Components ─────────────────────────────────────

class _PillButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color bgColor;
  final Color fgColor;

  const _PillButton(
      {required this.icon,
        required this.label,
        required this.onTap,
        required this.bgColor,
        required this.fgColor});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding:
        const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 15, color: fgColor),
          const SizedBox(width: 6),
          Text(label,
              style: TextStyle(
                  color: fgColor,
                  fontWeight: FontWeight.w700,
                  fontSize: 13)),
        ]),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _StatCard(
      {required this.label,
        required this.value,
        required this.icon,
        required this.color});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFE5E7EB)),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withOpacity(0.025),
                blurRadius: 10,
                offset: const Offset(0, 2))
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                  color: color.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(7)),
              child: Icon(icon, color: color, size: 14),
            ),
            const SizedBox(height: 8),
            Text(value,
                style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                    color: color)),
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

class _SortChip extends StatelessWidget {
  final String label;
  final String field;
  final String currentSort;
  final bool asc;
  final void Function(String) onTap;

  static const _blue = Color(0xFF2563EB);
  static const _inkMuted = Color(0xFF6B7280);
  static const _divider = Color(0xFFE5E7EB);
  static const _surface = Color(0xFFF8F9FC);

  const _SortChip(
      {required this.label,
        required this.field,
        required this.currentSort,
        required this.asc,
        required this.onTap});

  @override
  Widget build(BuildContext context) {
    final active = currentSort == field;
    return GestureDetector(
      onTap: () => onTap(field),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding:
        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: active ? _blue.withOpacity(0.1) : _surface,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
              color: active ? _blue : _divider, width: 1.5),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Text(label,
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: active ? _blue : _inkMuted)),
          if (active) ...[
            const SizedBox(width: 4),
            Icon(
                asc
                    ? Icons.arrow_upward_rounded
                    : Icons.arrow_downward_rounded,
                size: 12,
                color: _blue),
          ],
        ]),
      ),
    );
  }
}

class _StationCard extends StatelessWidget {
  final int rank;
  final Map<String, dynamic> station;
  final int maxEntries;
  final int Function(dynamic) toIntSafe;
  final double Function(dynamic) toDoubleSafe;

  static const _blue = Color(0xFF2563EB);
  static const _ink = Color(0xFF111827);
  static const _inkMuted = Color(0xFF6B7280);
  static const _divider = Color(0xFFE5E7EB);
  static const _green = Color(0xFF10B981);
  static const _orange = Color(0xFFF59E0B);
  static const _red = Color(0xFFEF4444);

  const _StationCard({
    required this.rank,
    required this.station,
    required this.maxEntries,
    required this.toIntSafe,
    required this.toDoubleSafe,
  });

  Color get _pctColor {
    final pct = toDoubleSafe(station['percentage']);
    if (pct >= 80) return _green;
    if (pct >= 40) return _orange;
    return _red;
  }

  Color get _rankColor {
    if (rank == 1) return const Color(0xFFFFBB00);
    if (rank == 2) return const Color(0xFF9CA3AF);
    if (rank == 3) return const Color(0xFFCD7F32);
    return _divider;
  }

  @override
  Widget build(BuildContext context) {
    final entries = toIntSafe(station['entries']);
    final pct =
    toDoubleSafe(station['percentage']).clamp(0.0, 100.0);
    final barWidth =
    maxEntries > 0 ? entries / maxEntries : 0.0;
    final isInactive = entries == 0;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
            color:
            isInactive ? _red.withOpacity(0.25) : _divider),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.025),
              blurRadius: 10,
              offset: const Offset(0, 2))
        ],
      ),
      padding:
      const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Rank badge
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: _rankColor.withOpacity(rank <= 3 ? 0.14 : 0.06),
              shape: BoxShape.circle,
              border: Border.all(
                  color: _rankColor
                      .withOpacity(rank <= 3 ? 0.45 : 0.18),
                  width: 1.5),
            ),
            child: Center(
              child: Text("$rank",
                  style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                      color: rank <= 3
                          ? _rankColor
                          : const Color(0xFF9CA3AF))),
            ),
          ),
          const SizedBox(width: 12),
          // Main info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Expanded(
                    child: Text(station['name'] ?? '—',
                        style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                            color: _ink),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis),
                  ),
                  if (isInactive) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: _red.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Text("No Entry",
                          style: TextStyle(
                              color: _red,
                              fontSize: 10,
                              fontWeight: FontWeight.w700)),
                    ),
                  ],
                ]),
                const SizedBox(height: 4),
                Row(children: [
                  _MetaChip(
                      icon: Icons.person_rounded,
                      text: station['ME'] ?? '—'),
                  const SizedBox(width: 8),
                  _MetaChip(
                      icon: Icons.location_on_rounded,
                      text: station['zone'] ?? '—'),
                ]),
                const SizedBox(height: 8),
                // Entries bar
                Row(children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: barWidth.toDouble(),
                        minHeight: 5,
                        backgroundColor:
                        const Color(0xFFF3F4F6),
                        valueColor:
                        AlwaysStoppedAnimation<Color>(
                            _pctColor),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text("$entries entries",
                      style: const TextStyle(
                          fontSize: 11,
                          color: _inkMuted,
                          fontWeight: FontWeight.w500)),
                ]),
              ],
            ),
          ),
          const SizedBox(width: 12),
          // Percentage pill
          Container(
            padding: const EdgeInsets.symmetric(
                horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: _pctColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              "${pct.toStringAsFixed(1)}%",
              style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                  color: _pctColor),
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
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, size: 11, color: const Color(0xFF9CA3AF)),
      const SizedBox(width: 3),
      Text(text,
          style: const TextStyle(
              fontSize: 11,
              color: Color(0xFF6B7280),
              fontWeight: FontWeight.w500),
          maxLines: 1,
          overflow: TextOverflow.ellipsis),
    ]);
  }
}

class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;

  const _EmptyState(
      {required this.icon,
        required this.title,
        required this.subtitle,
        required this.color});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  shape: BoxShape.circle),
              child: Icon(icon, color: color, size: 38),
            ),
            const SizedBox(height: 16),
            Text(title,
                style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF111827))),
            const SizedBox(height: 6),
            Text(subtitle,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    color: Color(0xFF6B7280),
                    fontSize: 14,
                    height: 1.5)),
          ],
        ),
      ),
    );
  }
}