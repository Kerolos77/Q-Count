import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:window_manager/window_manager.dart';
import 'package:shared_preferences/shared_preferences.dart';

ValueNotifier<bool> themeNotifier = ValueNotifier(true);

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await windowManager.ensureInitialized();
  
  final prefs = await SharedPreferences.getInstance();
  final double width = prefs.getDouble('window_width') ?? 311.0;
  final double height = prefs.getDouble('window_height') ?? 306.0;
  final bool isDark = prefs.getBool('is_dark') ?? true;
  themeNotifier.value = isDark;

  WindowOptions windowOptions = WindowOptions(
    size: Size(width, height),
    minimumSize: const Size(200, 200),
    title: 'Q-Count',
    backgroundColor: Colors.transparent,
    skipTaskbar: false,
    titleBarStyle: TitleBarStyle.normal,
    alwaysOnTop: true,
  );

  windowManager.waitUntilReadyToShow(windowOptions, () async {
    await windowManager.show();
    await windowManager.focus();
    await windowManager.setAlwaysOnTop(true);
    await windowManager.setAlignment(Alignment.topRight);
  });

  runApp(const CounterApp());
}

class CounterApp extends StatelessWidget {
  const CounterApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: themeNotifier,
      builder: (context, isDark, child) {
        return MaterialApp(
          title: 'Q-Count',
          debugShowCheckedModeBanner: false,
          themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
          theme: ThemeData.light().copyWith(
            scaffoldBackgroundColor: const Color(0xFFF0F2F5),
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF00B0FF),
              secondary: Color(0xFFFF4081),
              surface: Colors.white,
              onSurface: Colors.black87,
            ),
            appBarTheme: const AppBarTheme(
              backgroundColor: Colors.white,
              foregroundColor: Colors.black87,
              elevation: 2,
              shadowColor: Colors.black38,
            ),
          ),
          darkTheme: ThemeData.dark().copyWith(
            scaffoldBackgroundColor: const Color(0xFF1E1E2C),
            colorScheme: const ColorScheme.dark(
              primary: Color(0xFF00E5FF),
              secondary: Color(0xFFFF4081),
              surface: Color(0xFF29293F),
              onSurface: Colors.white,
            ),
            appBarTheme: const AppBarTheme(
              backgroundColor: Color(0xFF29293F),
              elevation: 2,
            ),
          ),
          home: const DashboardScreen(),
        );
      },
    );
  }
}

class CounterModel {
  final String id;
  final String name;
  int value;
  bool hasText;
  String textContent;

  CounterModel({
    required this.id, 
    required this.name, 
    this.value = 0,
    this.hasText = false,
    this.textContent = "",
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'value': value,
        'hasText': hasText,
        'textContent': textContent,
      };

  factory CounterModel.fromJson(Map<String, dynamic> json) {
    return CounterModel(
      id: json['id'],
      name: json['name'],
      value: json['value'] ?? 0,
      hasText: json['hasText'] ?? false,
      textContent: json['textContent'] ?? "",
    );
  }
}

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> with WindowListener {
  Timer? _timer;
  String _currentTime = "";
  List<CounterModel> _counters = [];
  SharedPreferences? _prefs;
  String _lastActiveDate = "";
  final TextEditingController _nameController = TextEditingController();
  bool _withText = false;

  int get totalCount => _counters.fold(0, (sum, item) => sum + item.value);

  @override
  void initState() {
    super.initState();
    windowManager.addListener(this);
    _loadData();
    _updateTime();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      _updateTime();
    });
  }

  @override
  Future<void> onWindowResized() async {
    if (_prefs != null) {
      final size = await windowManager.getSize();
      await _prefs!.setDouble('window_width', size.width);
      await _prefs!.setDouble('window_height', size.height);
    }
  }

  Future<void> _loadData() async {
    _prefs = await SharedPreferences.getInstance();
    
    _lastActiveDate = _prefs?.getString('last_active_date') ?? _getCurrentDateString();

    final String? countersJson = _prefs?.getString('counters_data');
    if (countersJson != null) {
      try {
        final List<dynamic> decoded = jsonDecode(countersJson);
        setState(() {
          _counters = decoded.map((item) => CounterModel.fromJson(item)).toList();
        });
      } catch (e) {
        // format error
      }
    } else {
      // Defaults baked into the app
      setState(() {
        _counters = [
          CounterModel(id: 'default_1', name: 'SR', hasText: false),
          CounterModel(id: 'default_2', name: 'CPE Inventory', hasText: false),
          CounterModel(id: 'default_3', name: 'Mobile', hasText: false),
          CounterModel(id: 'default_4', name: 'TTS', hasText: true),
        ];
      });
      _saveData();
    }

    _checkMidnightReset();
  }

  Future<void> _saveData() async {
    if (_prefs == null) return;
    
    final String encoded = jsonEncode(_counters.map((c) => c.toJson()).toList());
    await _prefs?.setString('counters_data', encoded);
    
    _lastActiveDate = _getCurrentDateString();
    await _prefs?.setString('last_active_date', _lastActiveDate);
  }

  String _getCurrentDateString() {
    final now = DateTime.now();
    return "${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}";
  }

  void _checkMidnightReset() {
    final currentDate = _getCurrentDateString();
    if (_lastActiveDate.isNotEmpty && currentDate != _lastActiveDate) {
      setState(() {
        for (var counter in _counters) {
          counter.value = 0;
          if (counter.hasText) counter.textContent = "";
        }
      });
      _saveData();
      _lastActiveDate = currentDate;
    }
  }

  @override
  void dispose() {
    windowManager.removeListener(this);
    _timer?.cancel();
    _nameController.dispose();
    super.dispose();
  }

  void _updateTime() {
    final now = DateTime.now();
    setState(() {
      _currentTime =
          "${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}:${now.second.toString().padLeft(2, '0')}";
    });
    if (_prefs != null) {
      _checkMidnightReset();
    }
  }

  void _addCounter(String name, bool hasText) {
    if (name.isNotEmpty) {
      setState(() {
        _counters.add(CounterModel(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          name: name,
          hasText: hasText,
        ));
      });
      _saveData();
      _nameController.clear();
      Navigator.of(context).pop(); // close drawer
    }
  }

  void _resetAllCounters() {
    setState(() {
      for (var counter in _counters) {
        counter.value = 0;
        if (counter.hasText) counter.textContent = "";
      }
    });
    _saveData();
  }

  void _increment(String id) {
    setState(() {
      final counter = _counters.firstWhere((c) => c.id == id);
      counter.value++;
    });
    _saveData();
  }

  void _decrement(String id) {
    setState(() {
      final counter = _counters.firstWhere((c) => c.id == id);
      if (counter.value > 0) {
        counter.value--;
      }
    });
    _saveData();
  }

  void _deleteCounter(String id) {
    setState(() {
      _counters.removeWhere((c) => c.id == id);
    });
    _saveData();
  }

  void _updateCounterText(String id, String text) {
    final counter = _counters.firstWhere((c) => c.id == id);
    counter.textContent = text;
    _saveData();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = themeNotifier.value;
    return Scaffold(
      drawer: Drawer(
        width: 200, // very tight compact drawer
        child: StatefulBuilder(
          builder: (BuildContext context, StateSetter setDrawerState) {
            return Container(
              color: Theme.of(context).colorScheme.surface,
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Add Counter',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _nameController,
                    decoration: InputDecoration(
                      labelText: 'Name',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(6),
                      ),
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                    ),
                    onSubmitted: (_) {
                      _addCounter(_nameController.text.trim(), _withText);
                    },
                  ),
                  const SizedBox(height: 8),
                  CheckboxListTile(
                    title: const Text("Include Note Area", style: TextStyle(fontSize: 12)),
                    value: _withText,
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    onChanged: (val) {
                      setDrawerState(() {
                        _withText = val ?? false;
                      });
                    },
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(6),
                      ),
                      backgroundColor: Theme.of(context).colorScheme.primary,
                      foregroundColor: isDark ? Colors.black : Colors.white,
                    ),
                    onPressed: () {
                      _addCounter(_nameController.text.trim(), _withText);
                    },
                    child: const Text('Add', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                  ),
                ],
              ),
             ),
            );
          }
        ),
      ),
      appBar: AppBar(
        toolbarHeight: 40,
        titleSpacing: 0,
        leadingWidth: 40,
        leading: Builder(
          builder: (context) {
            return IconButton(
              icon: const Icon(Icons.menu, size: 18),
              padding: const EdgeInsets.symmetric(horizontal: 8),
              constraints: const BoxConstraints(),
              onPressed: () => Scaffold.of(context).openDrawer(),
              tooltip: 'Menu',
            );
          }
        ),
        title: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              _currentTime,
              style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13, letterSpacing: 0.5),
            ),
            Text(
              "$totalCount",
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 15,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: Icon(isDark ? Icons.light_mode : Icons.dark_mode, size: 16),
            padding: const EdgeInsets.symmetric(horizontal: 4),
            constraints: const BoxConstraints(),
            tooltip: 'Toggle Theme',
            onPressed: () async {
              themeNotifier.value = !isDark;
              if (_prefs != null) {
                await _prefs!.setBool('is_dark', themeNotifier.value);
              }
            },
          ),
          IconButton(
            icon: const Icon(Icons.restart_alt, size: 18),
            padding: const EdgeInsets.symmetric(horizontal: 4),
            constraints: const BoxConstraints(),
            tooltip: 'Reset All',
            onPressed: _resetAllCounters,
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: _counters.isEmpty
          ? Center(
              child: Text(
                "No counters.\nOpen menu to add.",
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5), 
                  fontSize: 13
                ),
              ),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(6),
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                children: _counters.map((counter) {
                  return CounterCard(
                    key: ValueKey(counter.id),
                    counter: counter,
                    onIncrement: () => _increment(counter.id),
                    onDecrement: () => _decrement(counter.id),
                    onDelete: () => _deleteCounter(counter.id),
                    onTextChanged: (val) => _updateCounterText(counter.id, val),
                  );
                }).toList(),
              ),
            ),
    );
  }
}

class CounterCard extends StatefulWidget {
  final CounterModel counter;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;
  final VoidCallback onDelete;
  final ValueChanged<String> onTextChanged;

  const CounterCard({
    Key? key,
    required this.counter,
    required this.onIncrement,
    required this.onDecrement,
    required this.onDelete,
    required this.onTextChanged,
  }) : super(key: key);

  @override
  State<CounterCard> createState() => _CounterCardState();
}

class _CounterCardState extends State<CounterCard> {
  late TextEditingController _textController;

  @override
  void initState() {
    super.initState();
    _textController = TextEditingController(text: widget.counter.textContent);
  }
  
  @override
  void didUpdateWidget(CounterCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_textController.text != widget.counter.textContent) {
      _textController.text = widget.counter.textContent;
    }
  }

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 135, // Narrow width
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.15),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -4,
            top: -4,
            child: IconButton(
              icon: Icon(Icons.close, size: 12, color: Theme.of(context).colorScheme.onSurface.withOpacity(0.4)),
              onPressed: widget.onDelete,
              padding: const EdgeInsets.all(4),
              constraints: const BoxConstraints(),
              splashRadius: 12,
              tooltip: 'Delete',
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 12, 6, 6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  widget.counter.name,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.onSurface.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      InkWell(
                        onTap: widget.onDecrement,
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: const BoxDecoration(
                            color: Color(0xFFFF4081),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.remove, size: 12, color: Colors.white),
                        ),
                      ),
                      Text(
                        '${widget.counter.value}',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                      InkWell(
                        onTap: widget.onIncrement,
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: const BoxDecoration(
                            color: Color(0xFF00E5FF),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.add, size: 12, color: Colors.black),
                        ),
                      ),
                    ],
                  ),
                ),
                if (widget.counter.hasText) ...[
                  const SizedBox(height: 8),
                  Divider(height: 1, color: Theme.of(context).colorScheme.onSurface.withOpacity(0.1)),
                  const SizedBox(height: 4),
                  Stack(
                    alignment: Alignment.centerRight,
                    children: [
                      TextField(
                        controller: _textController,
                        maxLines: 3,
                        minLines: 1,
                        style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurface),
                        decoration: InputDecoration(
                          hintText: "Notes/ID...",
                          hintStyle: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.onSurface.withOpacity(0.4)),
                          isDense: true,
                          contentPadding: const EdgeInsets.only(right: 28, left: 6, top: 6, bottom: 6),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(4), 
                            borderSide: BorderSide.none
                          ),
                          filled: true,
                          fillColor: Colors.black12,
                        ),
                        onChanged: widget.onTextChanged,
                      ),
                      Positioned(
                        right: 2,
                        child: InkWell(
                          onTap: () {
                            if (_textController.text.isNotEmpty) {
                              Clipboard.setData(ClipboardData(text: _textController.text));
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('ID Copied!', style: TextStyle(fontSize: 12)), 
                                  duration: Duration(seconds: 1)
                                ),
                              );
                            }
                          },
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: Theme.of(context).colorScheme.primary.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Icon(Icons.copy, size: 12, color: Theme.of(context).colorScheme.primary),
                          ),
                        ),
                      ),
                    ],
                  )
                ]
              ],
            ),
          ),
        ],
      ),
    );
  }
}
