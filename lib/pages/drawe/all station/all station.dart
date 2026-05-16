import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:excel/excel.dart' hide Border;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'dart:html' as html;

class ZoneReportPage extends StatefulWidget {
  const ZoneReportPage({super.key});

  @override
  State<ZoneReportPage> createState() => _ZoneReportPageState();
}

class _ZoneReportPageState extends State<ZoneReportPage>
    with SingleTickerProviderStateMixin {
  String? selectedZone;
  bool isLoading = false;
  bool isLoadingPreview = false;
  List<Map<String, dynamic>> previewStations = [];
  String sortBy = "me"; // "me" | "name" | "zone"
  SortOrder sortOrder = SortOrder.ascending;

  late AnimationController _listAnimController;
  late Animation<double> _listFade;

  // ─── Design tokens ───────────────────────────────────────
  static const _orange = Color(0xFFE67E22);
  static const _orangeLight = Color(0xFFFFF3E8);
  static const _surface = Color(0xFFFAFAFC);
  static const _cardBg = Colors.white;
  static const _ink = Color(0xFF1A1D23);
  static const _inkMuted = Color(0xFF6B7280);
  static const _divider = Color(0xFFE5E7EB);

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
    _listAnimController = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 450));
    _listFade =
        CurvedAnimation(parent: _listAnimController, curve: Curves.easeOut);
  }

  @override
  void dispose() {
    _listAnimController.dispose();
    super.dispose();
  }

  // ─── Sort logic ──────────────────────────────────────────

  void _applySort() {
    previewStations.sort((a, b) {
      String va = '';
      String vb = '';
      if (sortBy == 'me') {
        va = (a['ME'] ?? '').toString().toLowerCase();
        vb = (b['ME'] ?? '').toString().toLowerCase();
      } else if (sortBy == 'name') {
        va = (a['name'] ?? '').toString().toLowerCase();
        vb = (b['name'] ?? '').toString().toLowerCase();
      } else {
        va = (a['zone'] ?? '').toString().toLowerCase();
        vb = (b['zone'] ?? '').toString().toLowerCase();
      }
      return sortOrder == SortOrder.ascending
          ? va.compareTo(vb)
          : vb.compareTo(va);
    });
  }

  void _changeSortBy(String field) {
    setState(() {
      if (sortBy == field) {
        sortOrder = sortOrder == SortOrder.ascending
            ? SortOrder.descending
            : SortOrder.ascending;
      } else {
        sortBy = field;
        sortOrder = SortOrder.ascending;
      }
      _applySort();
    });
  }

  // ─── Load preview when zone changes ─────────────────────

  Future<void> _loadPreview(String zone) async {
    setState(() {
      isLoadingPreview = true;
      previewStations = [];
    });
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('All Stations')
          .where('zone', isEqualTo: zone)
          .get();
      final stations = snapshot.docs.map((d) => d.data()).toList();
      setState(() {
        previewStations = stations;
        _applySort();
        isLoadingPreview = false;
      });
      _listAnimController
        ..reset()
        ..forward();
    } catch (e) {
      setState(() => isLoadingPreview = false);
      _showSnack("Failed to load preview: $e", isError: true);
    }
  }

  // ─── Export logic (unchanged) ────────────────────────────

  Future<void> _exportZoneReport(String zone) async {
    setState(() => isLoading = true);
    try {
      final querySnapshot = await FirebaseFirestore.instance
          .collection('All Stations')
          .where('zone', isEqualTo: zone)
          .get();

      final stations = querySnapshot.docs.map((doc) => doc.data()).toList();

      if (stations.isEmpty) {
        _showSnack("No stations found for $zone zone.", isError: true);
        setState(() => isLoading = false);
        return;
      }

      stations.sort((a, b) {
        final meA = (a['ME'] ?? '').toString().toLowerCase();
        final meB = (b['ME'] ?? '').toString().toLowerCase();
        return meA.compareTo(meB);
      });

      final Map<String, List<Map<String, dynamic>>> groupedByME = {};
      for (var station in stations) {
        final me = station['ME'] ?? 'Unknown';
        groupedByME.putIfAbsent(me, () => []).add(station);
      }

      final excel = Excel.createExcel();
      const sheetName = 'Zone Report';
      excel.rename(excel.getDefaultSheet()!, sheetName);
      final sheet = excel[sheetName];

      final titleCell = sheet.cell(CellIndex.indexByString("A1"));
      titleCell.value =
          TextCellValue("GOIL STATIONS REPORT — $zone ZONE");
      sheet.merge(
          CellIndex.indexByString("A1"), CellIndex.indexByString("C1"));
      titleCell.cellStyle = CellStyle(
        bold: true,
        fontSize: 16,
        horizontalAlign: HorizontalAlign.Center,
      );

      sheet.appendRow([TextCellValue('')]);

      final headerRow = ["ME", "Station Name", "Zone"];
      sheet.appendRow(headerRow.map((e) => TextCellValue(e)).toList());

      for (int i = 0; i < headerRow.length; i++) {
        final cell = sheet.cell(
            CellIndex.indexByColumnRow(columnIndex: i, rowIndex: 3));
        cell.cellStyle = CellStyle(
          bold: true,
          backgroundColorHex: ExcelColor.cyan,
          fontColorHex: ExcelColor.cyan,
          horizontalAlign: HorizontalAlign.Center,
        );
      }

      for (var station in stations) {
        sheet.appendRow([
          TextCellValue(station['ME'] ?? ''),
          TextCellValue(station['name'] ?? ''),
          TextCellValue(station['zone'] ?? ''),
        ]);
      }

      sheet.appendRow([TextCellValue('')]);
      sheet.appendRow(
          [TextCellValue("ME SUMMARY (${zone.toUpperCase()} ZONE)")]);
      final summaryHeader = ["ME", "Total Stations"];
      sheet
          .appendRow(summaryHeader.map((e) => TextCellValue(e)).toList());

      for (int i = 0; i < summaryHeader.length; i++) {
        final cell = sheet.cell(
            CellIndex.indexByColumnRow(
                columnIndex: i, rowIndex: sheet.maxRows - 1));
        cell.cellStyle = CellStyle(
          bold: true,
          backgroundColorHex: ExcelColor.cyan,
          fontColorHex: ExcelColor.cyan,
          horizontalAlign: HorizontalAlign.Center,
        );
      }

      final sortedMEs = groupedByME.keys.toList()..sort();
      for (var me in sortedMEs) {
        sheet.appendRow([
          TextCellValue(me),
          IntCellValue(groupedByME[me]!.length),
        ]);
      }

      sheet.appendRow([TextCellValue('')]);
      sheet.appendRow([
        TextCellValue(
          "Generated on: ${DateFormat('yyyy-MM-dd – kk:mm').format(DateTime.now())}",
        )
      ]);

      final bytes = excel.encode();

      if (kIsWeb) {
        final blob = html.Blob([bytes],
            'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet');
        final url = html.Url.createObjectUrlFromBlob(blob);
        html.AnchorElement(href: url)
          ..setAttribute(
              "download", "GOIL_${zone}_Stations_Report.xlsx")
          ..click();
        html.Url.revokeObjectUrl(url);
      } else {
        final dir = await getApplicationDocumentsDirectory();
        final filePath =
            "${dir.path}/GOIL_${zone}_Stations_Report.xlsx";
        final file = File(filePath);
        await file.writeAsBytes(bytes!);
        await Share.shareXFiles(
          [XFile(filePath)],
          text: "GOIL $zone Zone Stations Report",
        );
      }

      _showSnack("Report for $zone exported successfully!");
    } catch (e) {
      debugPrint("Error exporting report: $e");
      _showSnack("Error: $e", isError: true);
    } finally {
      setState(() => isLoading = false);
    }
  }

  void _showSnack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
                isError
                    ? Icons.error_outline_rounded
                    : Icons.check_circle_outline_rounded,
                color: Colors.white,
                size: 18),
            const SizedBox(width: 10),
            Expanded(
                child: Text(msg,
                    style: const TextStyle(fontSize: 14))),
          ],
        ),
        backgroundColor:
        isError ? const Color(0xFFEF4444) : const Color(0xFF1F2937),
        behavior: SnackBarBehavior.floating,
        shape:
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  // ─── Helpers ─────────────────────────────────────────────

  Map<String, int> get _meCounts {
    final counts = <String, int>{};
    for (var s in previewStations) {
      final me = s['ME']?.toString() ?? 'Unknown';
      counts[me] = (counts[me] ?? 0) + 1;
    }
    return counts;
  }

  // ─── UI ──────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _surface,
      appBar: _buildAppBar(),
      body: Column(
        children: [
          _buildTopPanel(),
          if (previewStations.isNotEmpty) ...[
            _buildMEChipsRow(),
            _buildSortBar(),
          ],
          Expanded(child: _buildBody()),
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
      title: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: _orange,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.map_rounded,
                color: Colors.white, size: 18),
          ),
          const SizedBox(width: 10),
          const Text(
            "Zone Reports",
            style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 20,
                letterSpacing: -0.4,
                color: _ink),
          ),
        ],
      ),
    );
  }

  Widget _buildTopPanel() {
    return Container(
      color: _cardBg,
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Section label
          const Text("Select a Zone",
              style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                  color: _inkMuted,
                  letterSpacing: 0.5)),
          const SizedBox(height: 10),

          // Zone grid chips
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: zones.map((zone) {
              final isSelected = selectedZone == zone;
              return GestureDetector(
                onTap: () {
                  setState(() => selectedZone = zone);
                  _loadPreview(zone);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 9),
                  decoration: BoxDecoration(
                    color: isSelected ? _orange : _surface,
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(
                        color:
                        isSelected ? _orange : _divider,
                        width: 1.5),
                    boxShadow: isSelected
                        ? [
                      BoxShadow(
                          color:
                          _orange.withOpacity(0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 3))
                    ]
                        : [],
                  ),
                  child: Text(
                    zone,
                    style: TextStyle(
                      color: isSelected
                          ? Colors.white
                          : _inkMuted,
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

          if (selectedZone != null) ...[
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: isLoading || isLoadingPreview
                    ? null
                    : () => _exportZoneReport(selectedZone!),
                icon: isLoading
                    ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white))
                    : const Icon(Icons.download_rounded,
                    size: 18),
                label: Text(
                  isLoading
                      ? "Exporting…"
                      : "Download $selectedZone Report",
                  style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _orange,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor:
                  _orange.withOpacity(0.5),
                  elevation: 0,
                  padding:
                  const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMEChipsRow() {
    final meCounts = _meCounts;
    final mes = meCounts.keys.toList()..sort();

    return Container(
      color: _cardBg,
      padding:
      const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(height: 1, color: _divider),
          const SizedBox(height: 12),
          Row(
            children: [
              const Text("ME Breakdown",
                  style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                      color: _inkMuted)),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: _orangeLight,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  "${previewStations.length} stations",
                  style: const TextStyle(
                      color: _orange,
                      fontWeight: FontWeight.w700,
                      fontSize: 12),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: mes.map((me) {
                return Container(
                  margin: const EdgeInsets.only(right: 8),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(
                    color: _surface,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: _divider),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.person_rounded,
                          size: 13, color: _inkMuted),
                      const SizedBox(width: 5),
                      Text(me,
                          style: const TextStyle(
                              color: _ink,
                              fontWeight: FontWeight.w600,
                              fontSize: 12)),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: _orange.withOpacity(0.12),
                          borderRadius:
                          BorderRadius.circular(10),
                        ),
                        child: Text(
                          "${meCounts[me]}",
                          style: const TextStyle(
                              color: _orange,
                              fontWeight: FontWeight.w800,
                              fontSize: 11),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSortBar() {
    return Container(
      color: _cardBg,
      padding:
      const EdgeInsets.fromLTRB(20, 0, 20, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(height: 1, color: _divider),
          const SizedBox(height: 12),
          Row(
            children: [
              const Text("Sort by",
                  style: TextStyle(
                      color: _inkMuted,
                      fontWeight: FontWeight.w600,
                      fontSize: 13)),
              const SizedBox(width: 10),
              _SortChip(
                  label: "ME",
                  field: "me",
                  currentSort: sortBy,
                  order: sortOrder,
                  onTap: _changeSortBy),
              const SizedBox(width: 6),
              _SortChip(
                  label: "Name",
                  field: "name",
                  currentSort: sortBy,
                  order: sortOrder,
                  onTap: _changeSortBy),
              const SizedBox(width: 6),
              _SortChip(
                  label: "Zone",
                  field: "zone",
                  currentSort: sortBy,
                  order: sortOrder,
                  onTap: _changeSortBy),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (selectedZone == null) {
      return _buildEmptyState(
        icon: Icons.map_outlined,
        title: "No Zone Selected",
        subtitle:
        "Pick a zone above to preview and download its station report",
      );
    }

    if (isLoadingPreview) {
      return const Center(
        child: CircularProgressIndicator(color: _orange),
      );
    }

    if (previewStations.isEmpty) {
      return _buildEmptyState(
        icon: Icons.search_off_rounded,
        title: "No Stations Found",
        subtitle:
        "There are no stations registered under $selectedZone",
      );
    }

    return FadeTransition(
      opacity: _listFade,
      child: ListView.separated(
        padding:
        const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        itemCount: previewStations.length,
        separatorBuilder: (_, __) => const SizedBox(height: 8),
        itemBuilder: (context, index) {
          final station = previewStations[index];
          return _StationPreviewCard(
            rank: index + 1,
            station: station,
          );
        },
      ),
    );
  }

  Widget _buildEmptyState(
      {required IconData icon,
        required String title,
        required String subtitle}) {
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
                  color: _orangeLight, shape: BoxShape.circle),
              child: Icon(icon, color: _orange, size: 38),
            ),
            const SizedBox(height: 16),
            Text(title,
                style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: _ink)),
            const SizedBox(height: 6),
            Text(subtitle,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    color: _inkMuted, fontSize: 14, height: 1.5)),
          ],
        ),
      ),
    );
  }
}

// ─── Sort Order enum ─────────────────────────────────────────

enum SortOrder { ascending, descending }

// ─── Sort Chip ───────────────────────────────────────────────

class _SortChip extends StatelessWidget {
  final String label;
  final String field;
  final String currentSort;
  final SortOrder order;
  final void Function(String) onTap;

  static const _orange = Color(0xFFE67E22);
  static const _ink = Color(0xFF1A1D23);
  static const _inkMuted = Color(0xFF6B7280);
  static const _divider = Color(0xFFE5E7EB);
  static const _surface = Color(0xFFFAFAFC);

  const _SortChip({
    required this.label,
    required this.field,
    required this.currentSort,
    required this.order,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isActive = currentSort == field;
    return GestureDetector(
      onTap: () => onTap(field),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding:
        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isActive
              ? _orange.withOpacity(0.1)
              : _surface,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
              color: isActive ? _orange : _divider, width: 1.5),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: isActive ? _orange : _inkMuted),
            ),
            if (isActive) ...[
              const SizedBox(width: 4),
              Icon(
                order == SortOrder.ascending
                    ? Icons.arrow_upward_rounded
                    : Icons.arrow_downward_rounded,
                size: 12,
                color: _orange,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ─── Station Preview Card ────────────────────────────────────

class _StationPreviewCard extends StatelessWidget {
  final int rank;
  final Map<String, dynamic> station;

  static const _orange = Color(0xFFE67E22);
  static const _ink = Color(0xFF1A1D23);
  static const _inkMuted = Color(0xFF6B7280);
  static const _divider = Color(0xFFE5E7EB);

  const _StationPreviewCard(
      {required this.rank, required this.station});

  @override
  Widget build(BuildContext context) {
    final name = station['name']?.toString() ?? '—';
    final me = station['ME']?.toString() ?? '—';
    final zone = station['zone']?.toString() ?? '—';

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _divider),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.025),
              blurRadius: 10,
              offset: const Offset(0, 2)),
        ],
      ),
      padding:
      const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      child: Row(
        children: [
          // Rank
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: _orange.withOpacity(0.08),
              shape: BoxShape.circle,
              border: Border.all(
                  color: _orange.withOpacity(0.25), width: 1.5),
            ),
            child: Center(
              child: Text(
                "$rank",
                style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                    color: _orange),
              ),
            ),
          ),
          const SizedBox(width: 12),
          // Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name,
                    style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        color: _ink)),
                const SizedBox(height: 5),
                Wrap(
                  spacing: 10,
                  runSpacing: 4,
                  children: [
                    _MetaChip(
                        icon: Icons.person_rounded, text: me),
                    _MetaChip(
                        icon: Icons.location_on_rounded,
                        text: zone),
                  ],
                ),
              ],
            ),
          ),
          // Orange dot accent
          Container(
            width: 8,
            height: 8,
            decoration: const BoxDecoration(
              color: _orange,
              shape: BoxShape.circle,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Meta Chip ───────────────────────────────────────────────

class _MetaChip extends StatelessWidget {
  final IconData icon;
  final String text;

  static const _inkMuted = Color(0xFF6B7280);

  const _MetaChip({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 11, color: _inkMuted),
        const SizedBox(width: 3),
        Text(text,
            style: const TextStyle(
                fontSize: 12,
                color: _inkMuted,
                fontWeight: FontWeight.w500)),
      ],
    );
  }
}