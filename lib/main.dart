import 'package:flutter/material.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Todo List',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
      ),
      home: const TodoPage(title: 'Todo List'),
    );
  }
}

enum TaskFilter { all, completed, incomplete }

enum TaskSort { newest, oldest, az, za }

class Task {
  Task(this.title, {this.isDone = false}) : createdAt = DateTime.now();

  String title;
  bool isDone;
  final DateTime createdAt;
}

class TodoPage extends StatefulWidget {
  const TodoPage({super.key, required this.title});

  final String title;

  @override
  State<TodoPage> createState() => _TodoPageState();
}

class _TodoPageState extends State<TodoPage> {
  final List<Task> _tasks = <Task>[];
  final TextEditingController _controller = TextEditingController();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  TaskFilter _filter = TaskFilter.all;
  TaskSort _sort = TaskSort.newest;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _addTask() {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    setState(() {
      _tasks.add(Task(_controller.text.trim()));
    });
    _controller.clear();
  }

  // Accept the Task object directly — safe even when a filter is active,
  // because the filtered list holds references to the same objects in _tasks.
  void _toggleTask(Task task) {
    setState(() {
      task.isDone = !task.isDone;
    });
  }

  void _deleteTask(Task task) {
    setState(() {
      _tasks.remove(task);
    });
  }

  int get _completedCount => _tasks.where((Task t) => t.isDone).length;

  List<Task> get _filteredTasks {
    final List<Task> result = switch (_filter) {
      TaskFilter.all => List<Task>.of(_tasks),
      TaskFilter.completed => _tasks.where((Task t) => t.isDone).toList(),
      TaskFilter.incomplete => _tasks.where((Task t) => !t.isDone).toList(),
    };
    switch (_sort) {
      case TaskSort.newest:
        result.sort((Task a, Task b) => b.createdAt.compareTo(a.createdAt));
      case TaskSort.oldest:
        result.sort((Task a, Task b) => a.createdAt.compareTo(b.createdAt));
      case TaskSort.az:
        result.sort((Task a, Task b) => a.title.compareTo(b.title));
      case TaskSort.za:
        result.sort((Task a, Task b) => b.title.compareTo(a.title));
    }
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final List<Task> displayed = _filteredTasks;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: Text(widget.title),
      ),
      body: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.all(16),
            child: Form(
              key: _formKey,
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: TextFormField(
                      controller: _controller,
                      decoration: const InputDecoration(
                        labelText: 'New task',
                        border: OutlineInputBorder(),
                      ),
                      validator: (String? value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Please enter a task';
                        }
                        return null;
                      },
                      onFieldSubmitted: (_) => _addTask(),
                    ),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton(
                    onPressed: _addTask,
                    child: const Text('Add Task'),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: SegmentedButton<TaskFilter>(
                    segments: const <ButtonSegment<TaskFilter>>[
                      ButtonSegment<TaskFilter>(
                        value: TaskFilter.all,
                        label: Text('All'),
                      ),
                      ButtonSegment<TaskFilter>(
                        value: TaskFilter.completed,
                        label: Text('Done'),
                      ),
                      ButtonSegment<TaskFilter>(
                        value: TaskFilter.incomplete,
                        label: Text('Pending'),
                      ),
                    ],
                    selected: <TaskFilter>{_filter},
                    onSelectionChanged: (Set<TaskFilter> s) {
                      setState(() => _filter = s.first);
                    },
                  ),
                ),
                const SizedBox(width: 8),
                DropdownButton<TaskSort>(
                  value: _sort,
                  items: const <DropdownMenuItem<TaskSort>>[
                    DropdownMenuItem<TaskSort>(
                      value: TaskSort.newest,
                      child: Text('Newest'),
                    ),
                    DropdownMenuItem<TaskSort>(
                      value: TaskSort.oldest,
                      child: Text('Oldest'),
                    ),
                    DropdownMenuItem<TaskSort>(
                      value: TaskSort.az,
                      child: Text('A → Z'),
                    ),
                    DropdownMenuItem<TaskSort>(
                      value: TaskSort.za,
                      child: Text('Z → A'),
                    ),
                  ],
                  onChanged: (TaskSort? v) {
                    if (v != null) setState(() => _sort = v);
                  },
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              children: <Widget>[
                Text('Total: ${_tasks.length}'),
                const SizedBox(width: 16),
                Text('Completed: $_completedCount'),
              ],
            ),
          ),
          Expanded(
            child: _tasks.isEmpty
                ? const Center(child: Text('No tasks yet. Add one above.'))
                : displayed.isEmpty
                    ? const Center(
                        child: Text('No tasks match this filter.'),
                      )
                    : ListView.builder(
                        itemCount: displayed.length,
                        itemBuilder: (BuildContext context, int index) {
                          final Task task = displayed[index];
                          return ListTile(
                            title: Text(
                              task.title,
                              style: TextStyle(
                                decoration: task.isDone
                                    ? TextDecoration.lineThrough
                                    : TextDecoration.none,
                                color: task.isDone ? Colors.grey : null,
                              ),
                            ),
                            leading: const Icon(Icons.note),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                IconButton(
                                  icon: Icon(
                                    task.isDone
                                        ? Icons.check_circle
                                        : Icons.check_circle_outline,
                                    color: Colors.green,
                                  ),
                                  tooltip: 'Complete',
                                  onPressed: () => _toggleTask(task),
                                ),
                                IconButton(
                                  icon: const Icon(
                                    Icons.delete,
                                    color: Colors.red,
                                  ),
                                  tooltip: 'Delete',
                                  onPressed: () => _deleteTask(task),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
