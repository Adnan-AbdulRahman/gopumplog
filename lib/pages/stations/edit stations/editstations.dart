import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

// ══════════════════════════════════════════════════════════════════════════════
//  STATIONS PAGE
// ══════════════════════════════════════════════════════════════════════════════

class Stations extends StatefulWidget {
  const Stations({super.key});

  @override
  State<Stations> createState() => _StationsState();
}

class _StationsState extends State<Stations> {
  // ─── THEME ──────────────────────────────────────────────────────────────────
  static const Color _primary    = Color(0xFFE65100);   // deep orange
  static const Color _accent     = Color(0xFFFF9800);   // orange
  static const Color _bgPage     = Color(0xFFF5F5F5);
  static const Color _cardWhite  = Color(0xFFFFFFFF);
  static const Color _textDark   = Color(0xFF1A1A2E);
  static const Color _textMid    = Color(0xFF5A6070);
  static const Color _success    = Color(0xFF2ECC71);
  static const Color _navy       = Color(0xFF0A1628);

  // ─── FILTER STATE ───────────────────────────────────────────────────────────
  String? selectedME;
  String? selectedZone;
  String searchQuery = '';

  final TextEditingController _searchController = TextEditingController();

  // ─── FETCH: ME → count map ───────────────────────────────────────────────
  Future<Map<String, dynamic>> _fetchMeta() async {
    final snapshot =
    await FirebaseFirestore.instance.collection('All Stations').get();

    final docs = snapshot.docs;

    // ME → count
    final Map<String, int> meCounts = {};
    final Map<String, int> zoneCounts = {};
    final Set<String> meSet   = {};
    final Set<String> zoneSet = {};

    for (final doc in docs) {
      final me   = doc['ME']?.toString()   ?? '';
      final zone = doc['zone']?.toString() ?? '';

      if (me.isNotEmpty) {
        meSet.add(me);
        meCounts[me] = (meCounts[me] ?? 0) + 1;
      }
      if (zone.isNotEmpty) {
        zoneSet.add(zone);
        zoneCounts[zone] = (zoneCounts[zone] ?? 0) + 1;
      }
    }

    final meList = meSet.toList()..sort();
    final zoneList = zoneSet.toList()..sort();

    return {
      'total'     : docs.length,
      'totalMEs'  : meSet.length,
      'totalZones': zoneSet.length,
      'meCounts'  : meCounts,
      'zoneCounts': zoneCounts,
      'meList'    : meList,
      'zoneList'  : zoneList,
    };
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // ─── STAT CARD ──────────────────────────────────────────────────────────────
  Widget _buildStatCard(String label, String value, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
        decoration: BoxDecoration(
          color: _cardWhite,
          borderRadius: BorderRadius.circular(16),
          boxShadow: const [
            BoxShadow(color: Color(0x12000000), blurRadius: 10, offset: Offset(0, 4)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: color.withOpacity(0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 16, color: color),
            ),
            const SizedBox(height: 10),
            Text(
              value,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(fontSize: 10, color: _textMid),
            ),
          ],
        ),
      ),
    );
  }

  // ─── SEARCH BAR ─────────────────────────────────────────────────────────────
  Widget _buildSearchBar() {
    return Container(
      decoration: BoxDecoration(
        color: _cardWhite,
        borderRadius: BorderRadius.circular(14),
        boxShadow: const [
          BoxShadow(color: Color(0x10000000), blurRadius: 8, offset: Offset(0, 3)),
        ],
      ),
      child: TextField(
        controller: _searchController,
        onChanged: (v) => setState(() => searchQuery = v.toLowerCase()),
        decoration: InputDecoration(
          hintText: 'Search station name…',
          hintStyle: const TextStyle(color: Color(0xFFBDBDBD), fontSize: 13),
          prefixIcon: const Icon(Icons.search_rounded, color: Color(0xFFBDBDBD), size: 20),
          suffixIcon: searchQuery.isNotEmpty
              ? GestureDetector(
            onTap: () {
              _searchController.clear();
              setState(() => searchQuery = '');
            },
            child: const Icon(Icons.close_rounded, size: 18, color: Color(0xFFBDBDBD)),
          )
              : null,
          filled: true,
          fillColor: _cardWhite,
          contentPadding: const EdgeInsets.symmetric(vertical: 14),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }

  // ─── FILTER ROW (ME + Zone dropdowns) ──────────────────────────────────────
  Widget _buildFilters(Map<String, dynamic> meta) {
    final meCounts   = meta['meCounts']  as Map<String, int>;
    final zoneCounts = meta['zoneCounts'] as Map<String, int>;
    final meList     = meta['meList']    as List<String>;
    final zoneList   = meta['zoneList']  as List<String>;

    return Row(
      children: [
        // ME filter
        Expanded(
          child: _buildDropdown<String>(
            value: selectedME,
            label: 'Filter by ME',
            icon: Icons.person_outline_rounded,
            items: [
              const DropdownMenuItem(value: null, child: Text('All MEs')),
              ...meList.map((me) => DropdownMenuItem(
                value: me,
                child: Text(
                  '$me  (${meCounts[me] ?? 0})',
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13),
                ),
              )),
            ],
            onChanged: (v) => setState(() => selectedME = v),
          ),
        ),
        const SizedBox(width: 10),
        // Zone filter
        Expanded(
          child: _buildDropdown<String>(
            value: selectedZone,
            label: 'Filter by Zone',
            icon: Icons.location_on_outlined,
            items: [
              const DropdownMenuItem(value: null, child: Text('All Zones')),
              ...zoneList.map((z) => DropdownMenuItem(
                value: z,
                child: Text(
                  '$z  (${zoneCounts[z] ?? 0})',
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13),
                ),
              )),
            ],
            onChanged: (v) => setState(() => selectedZone = v),
          ),
        ),
      ],
    );
  }

  Widget _buildDropdown<T>({
    required T? value,
    required String label,
    required IconData icon,
    required List<DropdownMenuItem<T>> items,
    required ValueChanged<T?> onChanged,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: _cardWhite,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [
          BoxShadow(color: Color(0x0A000000), blurRadius: 6, offset: Offset(0, 2)),
        ],
      ),
      child: DropdownButtonFormField<T>(
        value: value,
        isExpanded: true,
        icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 18),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(fontSize: 11, color: _textMid),
          prefixIcon: Icon(icon, size: 16, color: _primary),
          filled: true,
          fillColor: _cardWhite,
          contentPadding: const EdgeInsets.symmetric(vertical: 10),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
        ),
        items: items,
        onChanged: onChanged,
      ),
    );
  }

  // ─── ACTIVE FILTER CHIPS ────────────────────────────────────────────────────
  Widget _buildActiveChips() {
    if (selectedME == null && selectedZone == null && searchQuery.isEmpty) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Wrap(
        spacing: 8,
        runSpacing: 6,
        children: [
          if (selectedME != null)
            _chip('ME: $selectedME', () => setState(() => selectedME = null)),
          if (selectedZone != null)
            _chip('Zone: $selectedZone', () => setState(() => selectedZone = null)),
          if (searchQuery.isNotEmpty)
            _chip('Search: "$searchQuery"', () {
              _searchController.clear();
              setState(() => searchQuery = '');
            }),
          GestureDetector(
            onTap: () {
              _searchController.clear();
              setState(() {
                selectedME = null;
                selectedZone = null;
                searchQuery = '';
              });
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: _primary.withOpacity(0.1),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: _primary.withOpacity(0.3)),
              ),
              child: const Text(
                'Clear All',
                style: TextStyle(fontSize: 11, color: _primary, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _chip(String label, VoidCallback onRemove) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: _accent.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _accent.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: const TextStyle(fontSize: 11, color: _primary, fontWeight: FontWeight.w600)),
          const SizedBox(width: 5),
          GestureDetector(
            onTap: onRemove,
            child: const Icon(Icons.close_rounded, size: 13, color: _primary),
          ),
        ],
      ),
    );
  }

  // ─── STATION CARD ───────────────────────────────────────────────────────────
  Widget _buildStationCard(
      DocumentSnapshot station,
      Map<String, dynamic> data,
      int index,
      Map<String, int> meCounts,
      ) {
    final meCount = meCounts[data['ME']] ?? 0;

    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => EditStationPage(docId: station.id, data: data),
        ),
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: _cardWhite,
          borderRadius: BorderRadius.circular(18),
          boxShadow: const [
            BoxShadow(color: Color(0x0E000000), blurRadius: 12, offset: Offset(0, 4)),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              // Index badge
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [_primary, _accent],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: Text(
                    '${index + 1}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),

              // Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      data['name'] ?? 'Unknown Station',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: _textDark,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        _infoPill(Icons.location_on_outlined, data['zone'] ?? 'N/A', _accent),
                        _infoPill(Icons.person_outline_rounded, data['ME'] ?? 'N/A', _primary),
                      ],
                    ),
                    const SizedBox(height: 8),
                    // ME station count
                    Row(
                      children: [
                        const Icon(Icons.bar_chart_rounded, size: 12, color: _textMid),
                        const SizedBox(width: 4),
                        Text(
                          'This ME manages $meCount station${meCount == 1 ? '' : 's'}',
                          style: const TextStyle(fontSize: 10.5, color: _textMid),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Edit icon
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: _primary.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.edit_rounded, size: 16, color: _primary),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _infoPill(IconData icon, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(fontSize: 11, color: color, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  // ─── BUILD ──────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgPage,
      body: FutureBuilder<Map<String, dynamic>>(
        future: _fetchMeta(),
        builder: (context, metaSnap) {
          final meta       = metaSnap.data ?? {};
          final meCounts   = (meta['meCounts']  as Map<String, int>?) ?? {};
          final total      = meta['total']      as int? ?? 0;
          final totalMEs   = meta['totalMEs']   as int? ?? 0;
          final totalZones = meta['totalZones'] as int? ?? 0;

          return Column(
            children: [
              // ── HEADER ─────────────────────────────────────────────────────
              Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [_primary, _accent],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.vertical(bottom: Radius.circular(30)),
                  boxShadow: [
                    BoxShadow(color: Color(0x33000000), blurRadius: 20, offset: Offset(0, 6)),
                  ],
                ),
                child: SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 26),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Title row
                        Row(
                          children: [
                            GestureDetector(
                              onTap: () => Navigator.pop(context),
                              child: Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.15),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(Icons.arrow_back_ios_new_rounded,
                                    size: 16, color: Colors.white),
                              ),
                            ),
                            const SizedBox(width: 14),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'All Stations',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 20,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  Text(
                                    'Manage and monitor all stations',
                                    style: TextStyle(color: Color(0xCCFFFFFF), fontSize: 11),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 20),

                        // Stat cards
                        Row(
                          children: [
                            _buildStatCard('Total Stations', '$total',
                                Icons.cell_tower_rounded, Colors.white),
                            const SizedBox(width: 10),
                            _buildStatCard('Total MEs', '$totalMEs',
                                Icons.people_alt_rounded, Colors.white),
                            const SizedBox(width: 10),
                            _buildStatCard('Zones', '$totalZones',
                                Icons.map_outlined, Colors.white),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // ── BODY ───────────────────────────────────────────────────────
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
                  child: Column(
                    children: [
                      // Search
                      _buildSearchBar(),
                      const SizedBox(height: 12),

                      // Filters (only when meta is loaded)
                      if (meta.isNotEmpty) ...[
                        _buildFilters(meta),
                        const SizedBox(height: 10),
                      ],

                      // Active chips
                      _buildActiveChips(),

                      // List
                      Expanded(
                        child: StreamBuilder<QuerySnapshot>(
                          stream: FirebaseFirestore.instance
                              .collection('All Stations')
                              .snapshots(),
                          builder: (context, snapshot) {
                            if (snapshot.connectionState == ConnectionState.waiting) {
                              return const Center(
                                child: CircularProgressIndicator(color: _primary),
                              );
                            }

                            if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                              return _buildEmpty('No stations found');
                            }

                            // Apply filters + search
                            final stations = snapshot.data!.docs.where((doc) {
                              final data = doc.data() as Map<String, dynamic>;
                              final matchesME   = selectedME   == null || data['ME']   == selectedME;
                              final matchesZone = selectedZone == null || data['zone'] == selectedZone;
                              final matchesSearch = searchQuery.isEmpty ||
                                  (data['name']?.toString().toLowerCase() ?? '')
                                      .contains(searchQuery);
                              return matchesME && matchesZone && matchesSearch;
                            }).toList();

                            if (stations.isEmpty) {
                              return _buildEmpty('No stations match your filters');
                            }

                            return Column(
                              children: [
                                // Result count
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: _success.withOpacity(0.12),
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          '${stations.length} result${stations.length == 1 ? '' : 's'}',
                                          style: const TextStyle(
                                            fontSize: 11,
                                            color: _success,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),

                                Expanded(
                                  child: ListView.builder(
                                    itemCount: stations.length,
                                    itemBuilder: (ctx, i) {
                                      final doc  = stations[i];
                                      final data = doc.data() as Map<String, dynamic>;
                                      return _buildStationCard(doc, data, i, meCounts);
                                    },
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildEmpty(String message) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.search_off_rounded, size: 52, color: Colors.grey[300]),
          const SizedBox(height: 12),
          Text(message,
              style: TextStyle(fontSize: 15, color: Colors.grey[500], fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
//  EDIT STATION PAGE  (original logic fully preserved)
// ══════════════════════════════════════════════════════════════════════════════

class EditStationPage extends StatefulWidget {
  final String docId;
  final Map<String, dynamic> data;

  const EditStationPage({
    super.key,
    required this.docId,
    required this.data,
  });

  @override
  State<EditStationPage> createState() => _EditStationPageState();
}

class _EditStationPageState extends State<EditStationPage> {
  // ─── THEME ──────────────────────────────────────────────────────────────────
  static const Color _primary   = Color(0xFFE65100);
  static const Color _accent    = Color(0xFFFF9800);
  static const Color _bgPage    = Color(0xFFF5F5F5);
  static const Color _cardWhite = Color(0xFFFFFFFF);
  static const Color _textMid   = Color(0xFF5A6070);

  late TextEditingController nameController;
  late TextEditingController createdAtController;

  String? selectedZone;
  String? selectedME;

  final List<String> zones = [
    "UpperMiddleBelt",
    "Middle Belt",
    "South",
    "South east",
    "Takoradi",
    "North North west",
    "Tema",
  ];

  final List<String> mes = [
    "Unknown ME",
    "SENA BANSAH",
    "ABU SISU/EUGENE DOMFEH",
    "ABU SISU",
    "AFISATA AMADU",
    "ANDY ADU-TAWIAH",
    "BERLINDA AMPONSAH LARBI",
    "DANIEL K. AZULIRAH",
    "DANIELLA ADJEI",
    "DAVID K. ASIEDU",
    "DELA BONAH MENSAH",
    "DIANA ABUNYEWAH",
    "DOREEN SARKODIE/LYDIA DANQUAH",
    "EBENEZER ADJEI",
    "EMMANUEL QUAYE",
    "ERIC KOJO ADJEI",
    "ESINAM",
    "EVANS DELA NANOR"
        "FAMOUS",
    "FOBI GYEKYE",
    "FRANKLIN OSEI-ASARE",
    "GOODNESS ELIKPLIM AKADI",
    "HARRIET OFFEI NEWMAN",
    "ISAAC AGYEI",
    "KAFUI A. KWAME",
    "KOFI ANOKYE AMANKWAH",
    "MANDY",
    "MANUELLA",
    "MIRIAM ADJEI",
    "MOHAMMED SHERIF MUFTAHU",
    "NANA AKOSUA AFRAM",
    "NOAH PARTEY",
    "NURUDEEN ARIMIYAW",
    "RACHAEL OSEI AMOH",
    "RUTH COBBINAH",
    "SELINA BOAKYE",
    "SYLVIA KYEREMEH",
    "THEOPHILUS ADDO",
    "UMAR IDDRISSU",
    "YAA AKOMA OTUO-BOATENG",
    "YAA POKUAA",
  ];

  @override
  void initState() {
    super.initState();
    nameController      = TextEditingController(text: widget.data['name']);
    createdAtController = TextEditingController(
        text: widget.data['createdAt']?.toString() ?? '');
    selectedZone = widget.data['zone'];
    selectedME   = widget.data['ME'];
  }

  // ─── ORIGINAL UPDATE LOGIC ──────────────────────────────────────────────────
  Future<void> updateStation() async {
    try {
      await FirebaseFirestore.instance
          .collection('All Stations')
          .doc(widget.docId)
          .update({
        'name': nameController.text,
        'zone': selectedZone,
        'ME'  : selectedME,
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("✅ Station updated successfully")),
      );
      Navigator.pop(context);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("❌ Error updating station: $e")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgPage,
      body: Column(
        children: [
          // ── HEADER ───────────────────────────────────────────────────────────
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [_primary, _accent],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
              boxShadow: [
                BoxShadow(color: Color(0x30000000), blurRadius: 16, offset: Offset(0, 6)),
              ],
            ),
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.arrow_back_ios_new_rounded,
                            size: 16, color: Colors.white),
                      ),
                    ),
                    const SizedBox(width: 14),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Edit Station',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            'Update station details below',
                            style: TextStyle(color: Color(0xCCFFFFFF), fontSize: 11),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // ── FORM ─────────────────────────────────────────────────────────────
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [

                  // Station name
                  _sectionLabel('Station Name', Icons.cell_tower_rounded),
                  const SizedBox(height: 8),
                  _buildTextField(controller: nameController, label: 'Station Name'),
                  const SizedBox(height: 20),

                  // Zone
                  _sectionLabel('Zone', Icons.location_on_outlined),
                  const SizedBox(height: 8),
                  _styledDropdown<String>(
                    value: selectedZone,
                    label: 'Select Zone',
                    items: zones
                        .map((z) => DropdownMenuItem(value: z, child: Text(z)))
                        .toList(),
                    onChanged: (v) => setState(() => selectedZone = v),
                  ),
                  const SizedBox(height: 20),

                  // ME
                  _sectionLabel('Market Executive (ME)', Icons.person_outline_rounded),
                  const SizedBox(height: 8),
                  _styledDropdown<String>(
                    value: selectedME,
                    label: 'Select ME',
                    isExpanded: true,
                    items: mes
                        .map((m) => DropdownMenuItem(
                      value: m,
                      child: Text(m, overflow: TextOverflow.ellipsis),
                    ))
                        .toList(),
                    onChanged: (v) => setState(() => selectedME = v),
                  ),
                  const SizedBox(height: 36),

                  // Update button
                  GestureDetector(
                    onTap: updateStation,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [_primary, _accent],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: _primary.withOpacity(0.35),
                            blurRadius: 14,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.save_rounded, color: Colors.white, size: 18),
                          SizedBox(width: 8),
                          Text(
                            'Update Station',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionLabel(String label, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 15, color: _primary),
        const SizedBox(width: 7),
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: Color(0xFF1A1A2E),
          ),
        ),
      ],
    );
  }

  Widget _styledDropdown<T>({
    required T? value,
    required String label,
    required List<DropdownMenuItem<T>> items,
    required ValueChanged<T?> onChanged,
    bool isExpanded = false,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: _cardWhite,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [
          BoxShadow(color: Color(0x0A000000), blurRadius: 6, offset: Offset(0, 2)),
        ],
      ),
      child: DropdownButtonFormField<T>(
        value: value,
        isExpanded: isExpanded,
        icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: _primary),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(fontSize: 12, color: _textMid),
          filled: true,
          fillColor: _cardWhite,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
        ),
        items: items,
        onChanged: onChanged,
      ),
    );
  }

  InputDecoration _decoration(String label) {
    return InputDecoration(
      labelText: label,
      filled: true,
      fillColor: _cardWhite,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: _cardWhite,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [
          BoxShadow(color: Color(0x0A000000), blurRadius: 6, offset: Offset(0, 2)),
        ],
      ),
      child: TextField(
        controller: controller,
        decoration: _decoration(label),
      ),
    );
  }
}