import 'package:flutter/material.dart';
import 'database_helper.dart' as dbHelper;

// STATIC
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dbHelper.initDatabase();
  runApp(const MyApp());
}

// STATIC
class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: const HomeScreen(),
    );
  }
}

// STATIC
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // LOGIC
  // CONNECTION 1: goals are loaded from the database in loadGoals()
  List<Map<String, dynamic>> goals = [];

  @override
  void initState() {
    super.initState();
    loadGoals();
  }

  // LOGIC
  Future<void> loadGoals() async {
    List<Map<String, dynamic>> saved = await dbHelper.getGoals();
    setState(() {
      goals = saved;
    });
  }

  // LOGIC
  int get totalHours {
    return goals.fold(0, (sum, goal) => sum + (goal['hours'] as int));
  }

  // LOGIC
  int get completedCount {
    return goals.where((goal) => goal['done'] == true).length;
  }

  // LOGIC
  int get remainingCount {
    return goals.where((goal) => goal['done'] == false).length;
  }

  // LOGIC
  // CONNECTION 2: the new done value is saved to the database first
  Future<void> toggleDone(int index) async {
    bool newValue = !goals[index]['done'];
    await dbHelper.updateGoal(goals[index]['id'], newValue);
    setState(() {
      goals[index]['done'] = newValue;
    });
  }

  // LOGIC
  Future<void> deleteGoal(int index) async {
    await dbHelper.deleteGoal(goals[index]['id']);
    setState(() {
      goals.removeAt(index);
    });
  }

  // LOGIC
  Future<void> openAddGoal() async {
    Map<String, dynamic>? newGoal = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(builder: (context) => const AddGoalScreen()),
    );

    if (newGoal == null) {
      return;
    }

    newGoal['id'] = await dbHelper.insertGoal(newGoal);

    setState(() {
      goals.add(newGoal);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // STATIC
      appBar: AppBar(title: const Text('My Study Planner')),

      // STATIC
      body: Column(
        children: [
          // STATIC: summary row
          Row(
            children: [
              Expanded(child: StatCard(title: 'Total hours', value: '$totalHours')),
              Expanded(child: StatCard(title: 'Completed', value: '$completedCount')),
              Expanded(child: StatCard(title: 'Remaining', value: '$remainingCount')),
            ],
          ),

          // STATIC
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'My Goals',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
          ),

          // LOGIC: empty message or the list
          Expanded(
            child: goals.isEmpty
                ? const Center(child: Text('No goals yet. Tap + to add one.'))
                : ListView.builder(
                    itemCount: goals.length,
                    itemBuilder: (context, index) {
                      // LOGIC
                      Map<String, dynamic> goal = goals[index];
                      bool isDone = goal['done'];

                      return Card(
                        child: ListTile(
                          onTap: () => toggleDone(index),
                          leading: Checkbox(
                            value: isDone,
                            onChanged: (value) => toggleDone(index),
                          ),
                          title: Text(
                            goal['subject'],
                            style: TextStyle(
                              decoration: isDone
                                  ? TextDecoration.lineThrough
                                  : TextDecoration.none,
                            ),
                          ),
                          subtitle: Text('${goal['hours']} hours'),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete),
                            onPressed: () => deleteGoal(index),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),

      // STATIC
      floatingActionButton: FloatingActionButton(
        onPressed: openAddGoal,
        child: const Icon(Icons.add),
      ),
    );
  }
}

// STATIC: one card, used three times
class StatCard extends StatelessWidget {
  const StatCard({super.key, required this.title, required this.value});

  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Text(title),
            Text(
              value,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }
}

// STATIC: the second screen, where the user types a new goal
class AddGoalScreen extends StatefulWidget {
  const AddGoalScreen({super.key});

  @override
  State<AddGoalScreen> createState() => _AddGoalScreenState();
}

class _AddGoalScreenState extends State<AddGoalScreen> {
  final TextEditingController subjectController = TextEditingController();
  final TextEditingController hoursController = TextEditingController();

  String? subjectError;
  String? hoursError;

  @override
  void dispose() {
    subjectController.dispose();
    hoursController.dispose();
    super.dispose();
  }

  // LOGIC
  void saveGoal() {
    String subject = subjectController.text.trim();
    int? hours = int.tryParse(hoursController.text.trim());

    setState(() {
      subjectError = subject.isEmpty ? 'Please enter a subject' : null;
      hoursError = (hours == null || hours <= 0)
          ? 'Please enter a number greater than 0'
          : null;
    });

    if (subjectError != null || hoursError != null) {
      return;
    }

    Navigator.pop(context, {'subject': subject, 'hours': hours, 'done': false});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // STATIC
      appBar: AppBar(title: const Text('Add Goal')),

      // STATIC
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: subjectController,
              decoration: InputDecoration(
                labelText: 'Subject',
                errorText: subjectError,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: hoursController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'Hours',
                errorText: hoursError,
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: saveGoal,
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }
}