import 'dart:ui';
import 'package:flutter/material.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen>
    with SingleTickerProviderStateMixin {
  static const Color _bgColor = Color(0xFF0A0E21);
  static const Color _cyan = Color(0xFF00F5FF);
  static const Color _purple = Color(0xFFB429F9);
  static const Color _magenta = Color(0xFFFF2E63);
  static const Color _green = Color(0xFF00FF88);

  final TextEditingController _searchController = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  String _query = '';
  String _selectedFilter = 'All';
  bool _showSuggestions = false;

  final List<String> _recentSearches = [
    'Binary Search',
    'Dynamic Programming',
    'CodeNinja',
    'Flutter animations',
    'Graph traversal',
  ];

  final List<String> _suggestions = [
    'Binary Search Tree',
    'Binary Sort',
    'Breadth First Search',
    'Bubble Sort Algorithm',
    'Backtracking',
  ];

  final List<_SearchResult> _allResults = [
    // Challenges
    _SearchResult('Binary Search Implementation', 'Challenge', 'Medium', Icons.code,
        'Implement binary search from scratch', _cyan),
    _SearchResult('Merge Sort Challenge', 'Challenge', 'Hard', Icons.code,
        'Sort an array using merge sort', _cyan),
    _SearchResult('Binary Tree Traversal', 'Challenge', 'Medium', Icons.code,
        'Implement inorder, preorder, postorder', _cyan),
    _SearchResult('Two Sum Problem', 'Challenge', 'Easy', Icons.code,
        'Find two numbers that add up to target', _cyan),
    // Users
    _SearchResult('BinaryBoss', 'User', 'Diamond League', Icons.person,
        '45.2K XP - 230 Battles Won', _purple),
    _SearchResult('BinaryWitch', 'User', 'Gold League', Icons.person,
        '32.1K XP - 180 Battles Won', _purple),
    _SearchResult('BinaCode', 'User', 'Silver League', Icons.person,
        '18.5K XP - 95 Battles Won', _purple),
    // Forum Posts
    _SearchResult('How to optimize binary search?', 'Forum', '42 replies', Icons.forum,
        'Posted by AlgoKing - 2 days ago', _green),
    _SearchResult('Binary vs Linear Search comparison', 'Forum', '28 replies', Icons.forum,
        'Posted by CodeNinja - 1 week ago', _green),
    _SearchResult('Best resources for binary trees', 'Forum', '35 replies', Icons.forum,
        'Posted by ByteQueen - 3 days ago', _green),
  ];

  List<_SearchResult> get _filteredResults {
    if (_query.isEmpty) return [];
    var results = _allResults.where((r) =>
        r.title.toLowerCase().contains(_query.toLowerCase()) ||
        r.type.toLowerCase().contains(_query.toLowerCase())).toList();
    if (_selectedFilter != 'All') {
      results = results.where((r) => r.type == _selectedFilter).toList();
    }
    return results;
  }

  List<String> get _activeSuggestions {
    if (_query.isEmpty) return [];
    return _suggestions
        .where((s) => s.toLowerCase().contains(_query.toLowerCase()))
        .take(5)
        .toList();
  }

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      setState(() {
        _query = _searchController.text;
        _showSuggestions = _query.isNotEmpty && _focusNode.hasFocus;
      });
    });
    _focusNode.addListener(() {
      setState(() {
        _showSuggestions = _query.isNotEmpty && _focusNode.hasFocus;
      });
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hasResults = _query.isNotEmpty;
    final results = _filteredResults;

    return Scaffold(
      backgroundColor: _bgColor,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            const SizedBox(height: 12),
            _buildSearchBar(),
            if (_showSuggestions && _activeSuggestions.isNotEmpty)
              _buildSuggestions(),
            if (hasResults) ...[
              const SizedBox(height: 12),
              _buildFilterTabs(),
            ],
            const SizedBox(height: 8),
            Expanded(
              child: hasResults
                  ? results.isEmpty
                      ? _buildNoResults()
                      : _buildResults(results)
                  : _buildEmptyState(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.of(context).maybePop(),
            child: const Icon(Icons.arrow_back_ios, color: Colors.white, size: 20),
          ),
          const SizedBox(width: 12),
          ShaderMask(
            shaderCallback: (bounds) => const LinearGradient(
              colors: [_cyan, _purple],
            ).createShader(bounds),
            child: const Text(
              'Search',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w900,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              color: Colors.white.withOpacity(0.08),
              border: Border.all(
                color: _focusNode.hasFocus
                    ? _cyan.withOpacity(0.4)
                    : Colors.white.withOpacity(0.1),
              ),
              boxShadow: _focusNode.hasFocus
                  ? [BoxShadow(color: _cyan.withOpacity(0.1), blurRadius: 12)]
                  : null,
            ),
            child: TextField(
              controller: _searchController,
              focusNode: _focusNode,
              style: const TextStyle(color: Colors.white, fontSize: 15),
              decoration: InputDecoration(
                hintText: 'Search challenges, users, posts...',
                hintStyle: TextStyle(color: Colors.white.withOpacity(0.3)),
                prefixIcon: ShaderMask(
                  shaderCallback: (bounds) => const LinearGradient(
                    colors: [_cyan, _purple],
                  ).createShader(bounds),
                  child: const Icon(Icons.search, color: Colors.white),
                ),
                suffixIcon: _query.isNotEmpty
                    ? GestureDetector(
                        onTap: () {
                          _searchController.clear();
                          setState(() => _selectedFilter = 'All');
                        },
                        child: Icon(
                          Icons.close,
                          color: Colors.white.withOpacity(0.4),
                          size: 20,
                        ),
                      )
                    : null,
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSuggestions() {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 4, 20, 0),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              color: const Color(0xFF0A0E21).withOpacity(0.95),
              border: Border.all(color: Colors.white.withOpacity(0.08)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: _activeSuggestions.map((s) {
                return ListTile(
                  dense: true,
                  leading: Icon(Icons.search, color: _cyan.withOpacity(0.5), size: 18),
                  title: Text(
                    s,
                    style: const TextStyle(color: Colors.white70, fontSize: 14),
                  ),
                  onTap: () {
                    _searchController.text = s;
                    _focusNode.unfocus();
                    setState(() => _showSuggestions = false);
                  },
                );
              }).toList(),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFilterTabs() {
    final filters = ['All', 'Challenge', 'User', 'Forum'];
    return SizedBox(
      height: 36,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: filters.length,
        itemBuilder: (context, i) {
          final f = filters[i];
          final selected = _selectedFilter == f;
          final count = f == 'All'
              ? _filteredResults.length
              : _allResults
                  .where((r) =>
                      r.type == f &&
                      (r.title.toLowerCase().contains(_query.toLowerCase()) ||
                          r.type.toLowerCase().contains(_query.toLowerCase())))
                  .length;

          return GestureDetector(
            onTap: () => setState(() => _selectedFilter = f),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                gradient: selected
                    ? const LinearGradient(colors: [_cyan, _purple])
                    : null,
                color: selected ? null : Colors.white.withOpacity(0.06),
                border: Border.all(
                  color: selected ? Colors.transparent : Colors.white.withOpacity(0.08),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    f == 'All' ? 'All' : '${f}s',
                    style: TextStyle(
                      color: selected ? Colors.white : Colors.white54,
                      fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                      fontSize: 12,
                    ),
                  ),
                  if (count > 0) ...[
                    const SizedBox(width: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        color: selected
                            ? Colors.white.withOpacity(0.2)
                            : Colors.white.withOpacity(0.06),
                      ),
                      child: Text(
                        '$count',
                        style: TextStyle(
                          color: selected ? Colors.white : Colors.white38,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildResults(List<_SearchResult> results) {
    // Group results by type
    final grouped = <String, List<_SearchResult>>{};
    for (final r in results) {
      grouped.putIfAbsent(r.type, () => []).add(r);
    }

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      children: [
        for (final type in grouped.keys) ...[
          Padding(
            padding: const EdgeInsets.only(top: 12, bottom: 8),
            child: Text(
              '${type}s',
              style: TextStyle(
                color: grouped[type]!.first.accentColor,
                fontWeight: FontWeight.bold,
                fontSize: 14,
                letterSpacing: 0.5,
              ),
            ),
          ),
          ...grouped[type]!.map((r) => _buildResultCard(r)),
        ],
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _buildResultCard(_SearchResult result) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return Transform.translate(
          offset: Offset(0, 20 * (1 - value)),
          child: Opacity(opacity: value, child: child),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                color: Colors.white.withOpacity(0.05),
                border: Border.all(color: Colors.white.withOpacity(0.08)),
              ),
              child: Row(
                children: [
                  // Icon
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          result.accentColor.withOpacity(0.2),
                          Colors.transparent,
                        ],
                      ),
                    ),
                    child: Icon(
                      result.icon,
                      color: result.accentColor,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          result.title,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          result.subtitle,
                          style: const TextStyle(
                            color: Colors.white38,
                            fontSize: 12,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Badge
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      color: result.accentColor.withOpacity(0.1),
                      border: Border.all(color: result.accentColor.withOpacity(0.3)),
                    ),
                    child: Text(
                      result.badge,
                      style: TextStyle(
                        color: result.accentColor,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNoResults() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          ShaderMask(
            shaderCallback: (bounds) => LinearGradient(
              colors: [_cyan.withOpacity(0.3), _purple.withOpacity(0.3)],
            ).createShader(bounds),
            child: const Icon(Icons.search_off, size: 80, color: Colors.white),
          ),
          const SizedBox(height: 16),
          const Text(
            'No results found',
            style: TextStyle(
              color: Colors.white60,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Try a different search term',
            style: TextStyle(
              color: Colors.white.withOpacity(0.3),
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      children: [
        const SizedBox(height: 20),
        // Recent searches
        if (_recentSearches.isNotEmpty) ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Recent Searches',
                style: TextStyle(
                  color: Colors.white60,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
              GestureDetector(
                onTap: () => setState(() => _recentSearches.clear()),
                child: const Text(
                  'Clear All',
                  style: TextStyle(color: _magenta, fontSize: 12),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _recentSearches.map((s) {
              return GestureDetector(
                onTap: () {
                  _searchController.text = s;
                  _focusNode.unfocus();
                },
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        color: Colors.white.withOpacity(0.06),
                        border: Border.all(
                          color: Colors.white.withOpacity(0.08),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.history,
                            color: Colors.white.withOpacity(0.3),
                            size: 14,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            s,
                            style: const TextStyle(
                              color: Colors.white54,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
        const SizedBox(height: 40),
        // Illustration feel
        Center(
          child: Column(
            children: [
              ShaderMask(
                shaderCallback: (bounds) => const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [_cyan, _purple, _magenta],
                ).createShader(bounds),
                child: const Icon(
                  Icons.explore,
                  size: 100,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Explore VidyaSetu',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Search for challenges, users, or forum posts\nto discover new content',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white.withOpacity(0.3),
                  fontSize: 14,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 28),
              // Quick links
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _quickLink(Icons.code, 'Challenges', _cyan),
                  const SizedBox(width: 16),
                  _quickLink(Icons.people, 'Users', _purple),
                  const SizedBox(width: 16),
                  _quickLink(Icons.forum, 'Forum', _green),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _quickLink(IconData icon, String label, Color color) {
    return GestureDetector(
      onTap: () {
        _searchController.text = label;
        _focusNode.unfocus();
      },
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              color: color.withOpacity(0.08),
              border: Border.all(color: color.withOpacity(0.2)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, color: color, size: 24),
                const SizedBox(height: 4),
                Text(
                  label,
                  style: TextStyle(
                    color: color,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SearchResult {
  final String title;
  final String type;
  final String badge;
  final IconData icon;
  final String subtitle;
  final Color accentColor;

  const _SearchResult(
    this.title,
    this.type,
    this.badge,
    this.icon,
    this.subtitle,
    this.accentColor,
  );
}
