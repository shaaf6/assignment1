//group 5


import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFFF4FA2),
          brightness: Brightness.light,
        ),
      ),
      home: const TodoHomePage(),
    );
  }
}

class TodoItem {
  final int id;
  final String title;
  final String description;
  final bool completed;
  final String? createdAt;

  const TodoItem({
    required this.id,
    required this.title,
    required this.description,
    required this.completed,
    this.createdAt,
  });

  factory TodoItem.fromJson(Map<String, dynamic> json) {
    final dynamic rawId = json['id'];
    int parsedId = 0;
    if (rawId is int) {
      parsedId = rawId;
    } else if (rawId is double) {
      parsedId = rawId.toInt();
    } else if (rawId is String) {
      parsedId = int.tryParse(rawId) ?? 0;
    }

    final dynamic rawCompleted = json['completed'];
    bool parsedCompleted = false;
    if (rawCompleted is bool) {
      parsedCompleted = rawCompleted;
    } else if (rawCompleted is String) {
      parsedCompleted = rawCompleted.toLowerCase() == 'true';
    }

    return TodoItem(
      id: parsedId,
      title: (json['title'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      completed: parsedCompleted,
      createdAt: json['createdAt']?.toString(),
    );
  }

  Map<String, dynamic> toCreateJson() {
    return {
      'title': title,
      'description': description,
      'completed': completed,
    };
  }

  TodoItem copyWith({
    int? id,
    String? title,
    String? description,
    bool? completed,
    String? createdAt,
  }) {
    return TodoItem(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      completed: completed ?? this.completed,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

class TodoPageResponse {
  final List<TodoItem> items;
  final bool hasNext;
  final int totalPages;

  const TodoPageResponse({
    required this.items,
    required this.hasNext,
    this.totalPages = 0,
  });

  factory TodoPageResponse.fromJson(Map<String, dynamic> json) {
    final dynamic rawData = json['data'];
    final List<TodoItem> parsed = [];

    if (rawData is List) {
      for (final dynamic entry in rawData) {
        if (entry is Map) {
          final Map<String, dynamic> safe = {};
          entry.forEach((dynamic k, dynamic v) {
            safe[k.toString()] = v;
          });
          parsed.add(TodoItem.fromJson(safe));
        }
      }
    }

    bool hasNext = false;
    int totalPages = 0;
    final dynamic rawPagination = json['pagination'];
    if (rawPagination is Map) {
      hasNext = rawPagination['hasNext'] == true;
      final dynamic tp = rawPagination['totalPages'];
      if (tp is int) {
        totalPages = tp;
      } else if (tp is double) {
        totalPages = tp.toInt();
      }
    }

    return TodoPageResponse(
      items: parsed,
      hasNext: hasNext,
      totalPages: totalPages,
    );
  }
}

class TodoApi {
  static const String _base = 'https://apimocker.com';

  Future<TodoPageResponse> fetchTodos({
    required int page,
    required int limit,
  }) async {
    final Uri uri = Uri.parse('$_base/todos').replace(
      queryParameters: {
        '_page': '$page',
        '_limit': '$limit',
        '_sort': 'createdAt',
        '_order': 'desc',
      },
    );
    final http.Response response = await http.get(uri);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Failed to load todos (${response.statusCode})');
    }
    final dynamic decoded = jsonDecode(response.body);
    if (decoded is Map<String, dynamic>) {
      return TodoPageResponse.fromJson(decoded);
    }
    if (decoded is List) {
      return TodoPageResponse.fromJson({
        'data': decoded,
        'pagination': {'hasNext': decoded.length >= limit},
      });
    }
    throw Exception('Unexpected response format');
  }
}

class TodoHomePage extends StatefulWidget {
  const TodoHomePage({super.key});

  @override
  State<TodoHomePage> createState() => _TodoHomePageState();
}

class _TodoHomePageState extends State<TodoHomePage> {
  final TodoApi _api = TodoApi();
  final TextEditingController _searchController = TextEditingController();

  static const int _pageSize = 10;

  List<TodoItem> _items = [];
  bool _isInitialLoading = true;
  bool _isPageLoading = false;
  bool _hasNextPage = true;
  int _currentPage = 1;
  String _searchText = '';
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);
    _loadInitial();
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    setState(() {
      _searchText = _searchController.text.trim().toLowerCase();
    });
  }

  bool _handleScrollNotification(ScrollNotification notification) {
    if (notification is ScrollUpdateNotification) {
      final double maxScroll = notification.metrics.maxScrollExtent;
      final double currentScroll = notification.metrics.pixels;
      if (maxScroll - currentScroll < 300) {
        _loadNextPage();
      }
    }
    return false;
  }

  Future<void> _loadInitial() async {
    setState(() {
      _isInitialLoading = true;
      _errorMessage = null;
    });

    try {
      final TodoPageResponse result =
          await _api.fetchTodos(page: 1, limit: _pageSize);
      if (!mounted) return;
      setState(() {
        _items = result.items;
        _hasNextPage = result.hasNext;
        _currentPage = 1;
        _isInitialLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isInitialLoading = false;
        _errorMessage = e.toString();
      });
    }
  }

  Future<void> _loadNextPage() async {
    if (_isPageLoading || !_hasNextPage || _isInitialLoading) return;

    setState(() {
      _isPageLoading = true;
    });

    try {
      final int nextPage = _currentPage + 1;
      final TodoPageResponse result =
          await _api.fetchTodos(page: nextPage, limit: _pageSize);
      if (!mounted) return;
      setState(() {
        _items = [..._items, ...result.items];
        _hasNextPage = result.hasNext;
        _currentPage = nextPage;
        _isPageLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isPageLoading = false;
      });
      _showError(e.toString());
    }
  }

  Future<void> _onPullToRefresh() async {
    try {
      final TodoPageResponse result =
          await _api.fetchTodos(page: 1, limit: _pageSize);
      if (!mounted) return;
      setState(() {
        _items = result.items;
        _hasNextPage = result.hasNext;
        _currentPage = 1;
        _errorMessage = null;
      });
    } catch (e) {
      if (!mounted) return;
      _showError(e.toString());
    }
  }

  Future<void> _openAddDialog() async {
    final formKey = GlobalKey<FormState>();
    final titleCtrl = TextEditingController();
    final descCtrl = TextEditingController();

    String? savedTitle;
    String? savedDesc;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogCtx) {
        return AlertDialog(
          backgroundColor: const Color(0xFFFFE4F2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Row(
            children: [
              Icon(Icons.roller_skating, color: Color(0xFFD81B60)),
              SizedBox(width: 8),
              Text('Create Wild Todo'),
            ],
          ),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: titleCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Title',
                      filled: true,
                      fillColor: Colors.white,
                    ),
                    validator: (String? v) {
                      if (v == null || v.trim().isEmpty) return 'Title is required';
                      if (v.trim().length < 3) return 'Title must be at least 3 chars';
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: descCtrl,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Description',
                      filled: true,
                      fillColor: Colors.white,
                    ),
                    validator: (String? v) {
                      if (v == null || v.trim().isEmpty) return 'Description is required';
                      if (v.trim().length < 6) return 'Description must be at least 6 chars';
                      return null;
                    },
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogCtx).pop(),
              child: const Text('Nope'),
            ),
            FilledButton(
              onPressed: () {
                if (formKey.currentState?.validate() ?? false) {
                  savedTitle = titleCtrl.text.trim();
                  savedDesc = descCtrl.text.trim();
                  Navigator.of(dialogCtx).pop();
                }
              },
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFFF2F92),
              ),
              child: const Text('Drop It'),
            ),
          ],
        );
      },
    );

    if (savedTitle == null || savedDesc == null) return;
    _addTodoLocally(savedTitle!, savedDesc!);
  }

  void _addTodoLocally(String title, String description) {
    final int localId = -(DateTime.now().millisecondsSinceEpoch);
    final TodoItem newItem = TodoItem(
      id: localId,
      title: title,
      description: description,
      completed: false,
      createdAt: DateTime.now().toIso8601String(),
    );
    setState(() {
      _items = [newItem, ..._items];
    });
  }

  void _toggleTodo(TodoItem item) {
    final int idx = _items.indexWhere((TodoItem t) => t.id == item.id);
    if (idx == -1) return;
    setState(() {
      _items[idx] = item.copyWith(completed: !item.completed);
    });
  }

  void _showError(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(msg),
          backgroundColor: const Color(0xFFD81B60),
        ),
      );
  }

  List<TodoItem> get _visibleItems {
    if (_searchText.isEmpty) return _items;
    return _items.where((TodoItem t) {
      return t.title.toLowerCase().contains(_searchText) ||
          t.description.toLowerCase().contains(_searchText);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final List<TodoItem> visible = _visibleItems;

    return Scaffold(
      backgroundColor: const Color(0xFFFFC1E3),
      appBar: AppBar(
        title: const Text('Todo'),
        backgroundColor: const Color(0xFFFF69B4),
        foregroundColor: Colors.white,
        actions: const [],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: const Color(0xFFFF2F92),
        foregroundColor: Colors.white,
        onPressed: _openAddDialog,
        icon: const Icon(Icons.auto_awesome_motion),
        label: const Text('Add Odd Task'),
      ),
      body: Stack(
        children: [
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFFF8BC0), Color(0xFFFF2F92)],
                      ),
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x55D81B60),
                          blurRadius: 16,
                          offset: Offset(0, 8),
                        ),
                      ],
                    ),
                    padding: const EdgeInsets.all(2),
                    child: TextField(
                      controller: _searchController,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.psychology_alt_rounded),
                        suffixIcon: IconButton(
                          onPressed: _searchController.clear,
                          icon: const Icon(Icons.blur_on),
                        ),
                        hintText: 'Search in the pink static...',
                        filled: true,
                        fillColor: const Color(0xFFFFF0F8),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(22),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(child: _buildBody(visible)),
              ],
            ),
          ),

        ],
      ),
    );
  }

  Widget _buildBody(List<TodoItem> visible) {
    if (_isInitialLoading) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFFD81B60)),
      );
    }

    if (_errorMessage != null && _items.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off, size: 48, color: Color(0xFFD81B60)),
            const SizedBox(height: 12),
            Text(_errorMessage!, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _loadInitial,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFFF2F92),
              ),
            ),
          ],
        ),
      );
    }

    final int extra = _hasNextPage || _isPageLoading ? 1 : 0;
    final int totalCount = visible.isEmpty ? 1 : visible.length + extra;

    return NotificationListener<ScrollNotification>(
      onNotification: _handleScrollNotification,
      child: RefreshIndicator(
        color: const Color(0xFFD81B60),
        onRefresh: _onPullToRefresh,
        child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 80),
        itemCount: totalCount,
        itemBuilder: (BuildContext context, int index) {
          if (visible.isEmpty) {
            return const Padding(
              padding: EdgeInsets.only(top: 160),
              child: Center(
                child: Text(
                  'No tasks in this pink dimension',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            );
          }

          if (index >= visible.length) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: CircularProgressIndicator(color: Color(0xFFD81B60)),
              ),
            );
          }

          final TodoItem item = visible[index];
          final IconData leadingIcon = const [
            Icons.kayaking,
            Icons.ramen_dining,
            Icons.rocket_launch,
            Icons.music_note,
            Icons.catching_pokemon,
            Icons.celebration,
            Icons.paragliding,
            Icons.skateboarding,
          ][index % 8];

          return Card(
            color: item.completed
                ? const Color(0xFFFFEAF4)
                : const Color(0xFFFFF7FB),
            margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: const BorderSide(color: Color(0xFFFF8BC0), width: 1),
            ),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: const Color(0xFFFF7AB8),
                child: Icon(leadingIcon, color: Colors.white),
              ),
              title: Text(
                item.title,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  decoration: item.completed
                      ? TextDecoration.lineThrough
                      : TextDecoration.none,
                ),
              ),
              subtitle: Text(item.description),
              trailing: IconButton(
                onPressed: () => _toggleTodo(item),
                icon: Icon(
                  item.completed ? Icons.undo : Icons.check_circle,
                  color: item.completed
                      ? const Color(0xFF5E35B1)
                      : const Color(0xFFD81B60),
                  size: 28,
                ),
              ),
            ),
          );
        },
      ),
      ),
    );
  }
}
