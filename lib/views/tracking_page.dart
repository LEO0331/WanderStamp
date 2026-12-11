import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import '../services/public_firebase_service.dart';
import '../models/postcard.dart';
import '../widgets/postcard_card.dart';
import '../widgets/topic_insights_card.dart';
import '../widgets/wall_of_warmth.dart';
import 'tracking_map_view.dart';

class TrackingPage extends StatefulWidget {
  final String initialSearchQuery;

  final TileProvider Function()? tileProviderFactory;

  const TrackingPage({
    super.key,
    this.initialSearchQuery = "",
    this.tileProviderFactory,
  });

  @override
  State<TrackingPage> createState() => _TrackingPageState();
}

class _TrackingPageState extends State<TrackingPage> {
  String _searchQuery = "";
  bool _showOnlySentOrReceived = false;
  bool _isMapView = false; // 新增：控制目前是地圖還是列表
  late final TextEditingController _searchController;
  late Stream<List<PublicPostcard>> _trackingStream;
  String _serverQuery = '';

  void _reload(String query) {
    _serverQuery = query.trim();
    final service = PublicFirebaseService();
    _trackingStream = _serverQuery.isEmpty
        ? service.getPublicPostcards()
        : service.lookupPublicPostcards(_serverQuery);
  }

  @override
  void initState() {
    super.initState();
    _searchQuery = widget.initialSearchQuery;
    _searchController = TextEditingController(text: _searchQuery);
    _reload(_searchQuery);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // 在頂部加入切換按鈕
      appBar: AppBar(
        actions: [
          IconButton(
            icon: Icon(
              _isMapView ? Icons.view_list_rounded : Icons.map_rounded,
            ),
            tooltip: _isMapView ? "Switch to List" : "Switch to Map",
            onPressed: () => setState(() => _isMapView = !_isMapView),
          ),
          const SizedBox(width: 10),
        ],
      ),
      body: StreamBuilder<List<PublicPostcard>>(
        stream: _trackingStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: TextButton(
                onPressed: () => setState(() => _reload(_serverQuery)),
                child: const Text('Could not load tracking. Retry'),
              ),
            );
          }
          if (!snapshot.hasData) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const CircularProgressIndicator(),
                  TextButton(
                    onPressed: () => setState(() => _reload(_serverQuery)),
                    child: const Text('Retry loading'),
                  ),
                ],
              ),
            );
          }

          final allData = snapshot.data!;

          // 如果切換到地圖模式
          if (_isMapView) {
            return WanderMap(
              postcards: allData,
              tileProvider: widget.tileProviderFactory?.call(),
            );
          }

          // 否則顯示列表模式（包含統計與搜尋）
          return _buildListView(allData);
        },
      ),
    );
  }

  // 封裝原本的列表邏輯
  Widget _buildListView(List<PublicPostcard> allData) {
    // 1. 計算統計數字
    final sentCount = allData.where((p) => p.status == 'sent').length;
    final receivedCount = allData.where((p) => p.status == 'received').length;
    final pendingCount = allData.where((p) => p.status == 'pending').length;

    // 2. 根據過濾器與搜尋過濾資料
    final query = _searchQuery.trim();
    final code = query.toUpperCase().replaceFirst(RegExp(r'^W-'), '');
    final hasExactId = allData.any((p) => p.id == query);
    final candidates = allData.where((p) {
      if (query.isEmpty) return true;
      if (hasExactId) return p.id == query;
      return p.shortId.endsWith(code);
    }).toList();
    final filteredData = candidates.where((p) {
      return !_showOnlySentOrReceived ||
          p.lifecycle.index >= JourneyStage.sent.index;
    }).toList();

    final topicStats = <String, int>{};
    for (final p in allData) {
      topicStats[p.topic] = (topicStats[p.topic] ?? 0) + 1;
    }
    final pendingSorted = allData.where((p) => p.status == 'pending').toList()
      ..sort((a, b) {
        final aDate = a.requestDate ?? DateTime.fromMillisecondsSinceEpoch(0);
        final bDate = b.requestDate ?? DateTime.fromMillisecondsSinceEpoch(0);
        return aDate.compareTo(bDate);
      });
    final queueLookup = <String, int>{
      for (int i = 0; i < pendingSorted.length; i++) pendingSorted[i].id: i + 1,
    };

    return Column(
      children: [
        // --- 統計數字區塊 ---
        if (_serverQuery.isEmpty) ...[
          const Text('Latest 100 records · recent counts and queue estimates'),
          _buildStatisticsHeader(sentCount, receivedCount, pendingCount),
          TopicInsightsCard(topicStats: topicStats),
          WallOfWarmth(postcards: allData),
        ] else
          const Text('Lookup results · up to 20 matching codes'),

        // --- 搜尋與過濾控制列 ---
        _buildFilterBar(),

        // --- 列表內容 ---
        if (query.isNotEmpty && !hasExactId && candidates.length > 1)
          const Text('Multiple matching codes. Use the full tracking ID.'),
        Expanded(
          child: filteredData.isEmpty
              ? const Center(child: Text("No matching records found."))
              : ListView.builder(
                  itemCount: filteredData.length,
                  itemBuilder: (context, i) => PostcardCard(
                    postcard: filteredData[i],
                    queuePosition: _serverQuery.isEmpty
                        ? queueLookup[filteredData[i].id]
                        : null,
                  ),
                ),
        ),
      ],
    );
  }

  Widget _buildStatisticsHeader(int sent, int received, int pending) {
    return Container(
      padding: const EdgeInsets.all(16),
      color: Colors.amber.shade50,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _statItem("✈️ Sent", sent.toString(), Colors.green),
          _statItem("❤️ Received", received.toString(), Colors.pink),
          _statItem("⏳ Pending", pending.toString(), Colors.orange),
        ],
      ),
    );
  }

  Widget _statItem(String label, String value, Color color) {
    return Column(
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
        Text(
          value,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }

  Widget _buildFilterBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        children: [
          TextField(
            controller: _searchController,
            onChanged: (val) => setState(() {
              _searchQuery = val;
              if (val.isEmpty && _serverQuery.isNotEmpty) _reload('');
            }),
            onSubmitted: (val) => setState(() => _reload(val)),
            decoration: InputDecoration(
              hintText: "Search tracking code or full ID",
              prefixIcon: const Icon(Icons.search),
              suffixIcon: IconButton(
                tooltip: 'Search all tracking records',
                icon: const Icon(Icons.arrow_forward),
                onPressed: () => setState(() => _reload(_searchQuery)),
              ),
              filled: true,
              fillColor: Colors.grey.shade50,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(30),
                borderSide: BorderSide(color: Colors.grey.shade200),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(30),
                borderSide: BorderSide(color: Colors.grey.shade200),
              ),
              contentPadding: const EdgeInsets.symmetric(vertical: 0),
            ),
          ),
          Row(
            children: [
              const Text(
                "View Sent/Received Only",
                style: TextStyle(fontSize: 13),
              ),
              Switch(
                value: _showOnlySentOrReceived,
                onChanged: (val) =>
                    setState(() => _showOnlySentOrReceived = val),
                activeThumbColor: Colors.amber,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
