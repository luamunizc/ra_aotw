import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const RaTrackerApp());
}

class RaTrackerApp extends StatelessWidget {
  const RaTrackerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'RA Tracker',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        primaryColor: const Color(0xFF4FC3F7), // Azul RA
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF4FC3F7),
          secondary: Color(0xFFFFD700), // Dourado
          surface: Color(0xFF1E1E1E),
          background: Color(0xFF121212),
        ),
        scaffoldBackgroundColor: const Color(0xFF121212),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF121212),
          elevation: 0,
        ),
        tabBarTheme: const TabBarThemeData(
          indicatorColor: Color(0xFF4FC3F7),
          labelColor: Color(0xFF4FC3F7),
          unselectedLabelColor: Colors.grey,
        ),
      ),
      home: const HomeScreen(),
    );
  }
}

// ==========================================
// TELA PRINCIPAL (Stateful para gerenciar Rank)
// ==========================================
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int totalCompleted = 0;

  @override
  void initState() {
    super.initState();
    _calculateGlobalTotal();
  }

  // Lê as duas listas (semanal e mensal) e soma os concluídos
  Future<void> _calculateGlobalTotal() async {
    final prefs = await SharedPreferences.getInstance();
    int total = 0;

    // Função auxiliar para contar true em uma lista salva
    int countFromKey(String key) {
      final String? dataString = prefs.getString(key);
      if (dataString == null) return 0;
      final List<dynamic> decoded = jsonDecode(dataString);
      // Conta quantos têm isDone == true
      return decoded.where((item) => item['isDone'] == true).length;
    }

    total += countFromKey('ra_weekly_2026');
    total += countFromKey('ra_monthly_2026');

    setState(() {
      totalCompleted = total;
    });
  }

  // Lógica das faixas de pontos (Rank)
  Map<String, dynamic> get currentRank {
    if (totalCompleted >= 64) {
      return {
        'title': 'CHAMPION',
        'color': const Color(0xFF00E5FF),
        'icon': Icons.emoji_events,
      }; // Cyan
    } else if (totalCompleted >= 48) {
      return {
        'title': 'GOLD',
        'color': const Color(0xFFFFD700),
        'icon': Icons.workspace_premium,
      }; // Gold
    } else if (totalCompleted >= 30) {
      return {
        'title': 'SILVER',
        'color': const Color(0xFFC0C0C0),
        'icon': Icons.verified,
      }; // Silver
    } else if (totalCompleted >= 12) {
      return {
        'title': 'BRONZE',
        'color': const Color(0xFFCD7F32),
        'icon': Icons.shield,
      }; // Bronze
    } else {
      return {
        'title': 'NO TROPHY',
        'color': Colors.grey,
        'icon': Icons.lock_outline,
      };
    }
  }

  @override
  Widget build(BuildContext context) {
    final rank = currentRank;
    final Color rankColor = rank['color'];

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "RA Events Tracker",
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              Text(
                "RetroAchievements 2026",
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ],
          ),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(100),
            child: Column(
              children: [
                // === ÁREA DO RANK E SOMA ===
                Container(
                  margin: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  padding: const EdgeInsets.symmetric(
                    vertical: 10,
                    horizontal: 20,
                  ),
                  decoration: BoxDecoration(
                    color: rankColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: rankColor.withOpacity(0.5)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(rank['icon'], color: rankColor, size: 28),
                      const SizedBox(width: 12),
                      // Exibe: NOME DO RANK (TOTAL)
                      Text(
                        "${rank['title']} ($totalCompleted)",
                        style: TextStyle(
                          color: rankColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 20,
                          letterSpacing: 1.2,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Icon(rank['icon'], color: rankColor, size: 28),
                    ],
                  ),
                ),

                // === TABS ===
                const TabBar(
                  tabs: [
                    Tab(text: "WEEKLY"),
                    Tab(text: "MONTHLY"),
                  ],
                ),
              ],
            ),
          ),
        ),
        body: TabBarView(
          children: [
            // Aba Semanal
            GenericTaskList(
              storageKey: 'ra_weekly_2026',
              periodLabel: 'Week',
              colorTheme: const Color(0xFF4FC3F7),
              onDataChanged: _calculateGlobalTotal, // Passamos o callback
            ),
            // Aba Mensal
            GenericTaskList(
              storageKey: 'ra_monthly_2026',
              periodLabel: 'Month',
              colorTheme: const Color(0xFFFFD700),
              onDataChanged: _calculateGlobalTotal, // Passamos o callback
            ),
          ],
        ),
      ),
    );
  }
}

// ==========================================
// MODELO DE DADOS
// ==========================================
class Task {
  String game;
  String achievement;
  String points;
  bool isDone;

  Task({
    required this.game,
    required this.achievement,
    required this.points,
    this.isDone = false,
  });

  Map<String, dynamic> toJson() => {
    'game': game,
    'achievement': achievement,
    'points': points,
    'isDone': isDone,
  };

  factory Task.fromJson(Map<String, dynamic> json) {
    return Task(
      game: json['game'],
      achievement: json['achievement'],
      points: json['points'],
      isDone: json['isDone'],
    );
  }
}

// ==========================================
// LISTA GENÉRICA
// ==========================================
class GenericTaskList extends StatefulWidget {
  final String storageKey;
  final String periodLabel;
  final Color colorTheme;
  final VoidCallback onDataChanged;

  const GenericTaskList({
    super.key,
    required this.storageKey,
    required this.periodLabel,
    required this.colorTheme,
    required this.onDataChanged,
  });

  @override
  State<GenericTaskList> createState() => _GenericTaskListState();
}

class _GenericTaskListState extends State<GenericTaskList>
    with AutomaticKeepAliveClientMixin {
  List<Task> tasks = [];
  bool isLoading = true;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final prefs = await SharedPreferences.getInstance();
    final String? dataString = prefs.getString(widget.storageKey);

    if (dataString != null) {
      final List<dynamic> decoded = jsonDecode(dataString);
      setState(() {
        tasks = decoded.map((e) => Task.fromJson(e)).toList();
      });
    }
    setState(() => isLoading = false);
    // Atualiza o pai ao carregar
    widget.onDataChanged();
  }

  Future<void> _saveData() async {
    final prefs = await SharedPreferences.getInstance();
    final String encoded = jsonEncode(tasks.map((e) => e.toJson()).toList());
    await prefs.setString(widget.storageKey, encoded);

    // AVISA O PAI QUE MUDOU OS DADOS
    widget.onDataChanged();
  }

  void _addTask(String game, String ach, String pts) {
    setState(() {
      tasks.add(Task(game: game, achievement: ach, points: pts));
    });
    _saveData();
  }

  void _removeTask(int index) {
    final removed = tasks[index];
    setState(() {
      tasks.removeAt(index);
    });
    _saveData();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text("Item removido"),
        action: SnackBarAction(
          label: 'Desfazer',
          onPressed: () {
            setState(() {
              tasks.insert(index, removed);
            });
            _saveData();
          },
        ),
      ),
    );
  }

  void _toggleTask(int index) {
    setState(() {
      tasks[index].isDone = !tasks[index].isDone;
    });
    _saveData();
  }

  int get completedCount => tasks.where((t) => t.isDone).length;

  @override
  Widget build(BuildContext context) {
    super.build(context);

    return Scaffold(
      body: Column(
        children: [
          Container(
            width: double.infinity,
            color: const Color(0xFF1E1E1E),
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Colors.black26,
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(color: widget.colorTheme.withOpacity(0.5)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.emoji_events,
                      color: widget.colorTheme,
                      size: 20,
                    ),
                    const SizedBox(width: 12),
                    Text(
                      "$completedCount / ${tasks.length} Completas",
                      style: TextStyle(
                        color: widget.colorTheme,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: isLoading
                ? const Center(child: CircularProgressIndicator())
                : tasks.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.add_circle_outline,
                          size: 60,
                          color: Colors.grey[800],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          "Lista vazia",
                          style: TextStyle(color: Colors.grey[600]),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.only(bottom: 80, top: 5),
                    itemCount: tasks.length,
                    itemBuilder: (context, index) {
                      final task = tasks[index];
                      final labelNum = index + 1;

                      return Dismissible(
                        key: UniqueKey(),
                        direction: DismissDirection.endToStart,
                        background: Container(
                          color: Colors.red[900],
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 20),
                          child: const Icon(Icons.delete, color: Colors.white),
                        ),
                        onDismissed: (_) => _removeTask(index),
                        child: Card(
                          margin: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          color: task.isDone
                              ? const Color(0xFF1B2E1C)
                              : const Color(0xFF252525),
                          child: CheckboxListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              vertical: 8,
                              horizontal: 16,
                            ),
                            activeColor: widget.colorTheme,
                            checkColor: Colors.black,
                            value: task.isDone,
                            onChanged: (_) => _toggleTask(index),
                            title: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: task.isDone
                                        ? Colors.green[900]
                                        : Colors.grey[800],
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    "${widget.periodLabel} $labelNum",
                                    style: const TextStyle(
                                      fontSize: 10,
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    task.game,
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: task.isDone
                                          ? Colors.grey
                                          : Colors.white,
                                      decoration: task.isDone
                                          ? TextDecoration.lineThrough
                                          : null,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                            subtitle: Padding(
                              padding: const EdgeInsets.only(top: 6.0),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      task.achievement,
                                      style: TextStyle(color: Colors.grey[400]),
                                    ),
                                  ),
                                  if (task.points.isNotEmpty)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        border: Border.all(
                                          color: Colors.white10,
                                        ),
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(
                                        "${task.points} pts",
                                        style: TextStyle(
                                          color: Colors.grey[600],
                                          fontSize: 10,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddDialog,
        backgroundColor: widget.colorTheme,
        child: const Icon(Icons.add, color: Colors.black),
      ),
    );
  }

  void _showAddDialog() {
    final gameCtrl = TextEditingController();
    final achCtrl = TextEditingController();
    final ptsCtrl = TextEditingController(text: '5');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF303030),
        title: Text("Novo ${widget.periodLabel}"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: gameCtrl,
              autofocus: true,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                labelText: "Nome do Jogo",
                hintText: "Ex: Metroid",
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: achCtrl,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(labelText: "Nome da Conquista"),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: ptsCtrl,
              style: const TextStyle(color: Colors.white),
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: "Valor (Info apenas)",
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("Cancelar", style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: widget.colorTheme),
            onPressed: () {
              if (gameCtrl.text.isNotEmpty && achCtrl.text.isNotEmpty) {
                _addTask(gameCtrl.text, achCtrl.text, ptsCtrl.text);
                Navigator.pop(ctx);
              }
            },
            child: const Text(
              "Adicionar",
              style: TextStyle(
                color: Colors.black,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
