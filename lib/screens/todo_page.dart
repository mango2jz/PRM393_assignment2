import 'package:flutter/material.dart';
import '../models/task.dart';
import '../services/database_helper.dart';
import '../services/auth_service.dart';
import 'login_screen.dart';

enum TaskFilter { all, completed, incomplete }
enum TaskSort { newest, oldest, az, za }

class TodoPage extends StatefulWidget {
  const TodoPage({
    super.key,
    required this.title,
    required this.databaseHelper,
    required this.authService,
  });

  final String title;
  final DatabaseHelperBase databaseHelper;
  final AuthService authService;

  @override
  State<TodoPage> createState() => _TodoPageState();
}

class _TodoPageState extends State<TodoPage> {
  List<Task> _tasks = <Task>[];
  final TextEditingController _controller = TextEditingController();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  TaskFilter _filter = TaskFilter.all;
  TaskSort _sort = TaskSort.newest;
  bool _isLoading = true;
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    _loadTasks();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _loadTasks() async {
    try {
      final tasks = await widget.databaseHelper.getTasks();
      if (!mounted) return;
      setState(() {
        _tasks = tasks;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load tasks: $e')),
      );
    }
  }

  Future<void> _addTask() async {
    if (!_formKey.currentState!.validate()) return;
    if (_isProcessing) return;

    setState(() => _isProcessing = true);
    try {
      await widget.databaseHelper.insertTask(
        Task(title: _controller.text.trim()),
      );
      _controller.clear();
      await _loadTasks();
    } catch (e) {
      if (!mounted) return;
      setState(() => _isProcessing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to add task: $e')),
      );
      return;
    }
    if (!mounted) return;
    setState(() => _isProcessing = false);
  }

  Future<void> _toggleTask(Task task) async {
    if (_isProcessing) return;
    setState(() => _isProcessing = true);
    try {
      task.isDone = !task.isDone;
      await widget.databaseHelper.updateTask(task);
      await _loadTasks();
    } catch (e) {
      if (!mounted) return;
      setState(() => _isProcessing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to update task: $e')),
      );
      return;
    }
    if (!mounted) return;
    setState(() => _isProcessing = false);
  }

  Future<void> _deleteTask(Task task) async {
    if (_isProcessing) return;
    setState(() => _isProcessing = true);
    try {
      await widget.databaseHelper.deleteTask(task.id!);
      await _loadTasks();
    } catch (e) {
      if (!mounted) return;
      setState(() => _isProcessing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to delete task: $e')),
      );
      return;
    }
    if (!mounted) return;
    setState(() => _isProcessing = false);
  }

  Future<void> _showEditDialog(Task task) async {
    final editController = TextEditingController(text: task.title);
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit Task'),
        content: TextFormField(
          controller: editController,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Task title',
            border: OutlineInputBorder(),
          ),
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'Title cannot be empty';
            }
            return null;
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final newTitle = editController.text.trim();
              if (newTitle.isEmpty) return;
              Navigator.pop(ctx, newTitle);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );

    final doUpdate = result != null && result != task.title;
    // Defer dispose to avoid TextFormField accessing disposed controller during dismiss animation
    WidgetsBinding.instance.addPostFrameCallback((_) => editController.dispose());

    if (doUpdate) {
      if (_isProcessing) return;
      setState(() => _isProcessing = true);
      try {
        task.title = result;
        await widget.databaseHelper.updateTask(task);
        await _loadTasks();
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to update task: $e')),
        );
      }
      if (!mounted) return;
      setState(() => _isProcessing = false);
    }
  }

  Future<void> _handleLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Logout'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    await widget.authService.logout();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (_) => LoginScreen(
          authService: widget.authService,
          databaseHelper: widget.databaseHelper,
        ),
      ),
      (_) => false,
    );
  }

  int get _completedCount => _tasks.where((t) => t.isDone).length;

  List<Task> get _filteredTasks {
    final List<Task> result = switch (_filter) {
      TaskFilter.all => List<Task>.of(_tasks),
      TaskFilter.completed => _tasks.where((t) => t.isDone).toList(),
      TaskFilter.incomplete => _tasks.where((t) => !t.isDone).toList(),
    };
    switch (_sort) {
      case TaskSort.newest:
        result.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      case TaskSort.oldest:
        result.sort((a, b) => a.createdAt.compareTo(b.createdAt));
      case TaskSort.az:
        result.sort((a, b) => a.title.compareTo(b.title));
      case TaskSort.za:
        result.sort((a, b) => b.title.compareTo(a.title));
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
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
            onPressed: _handleLogout,
          ),
        ],
      ),
      body: Column(
              children: [
                if (_isLoading)
                  const LinearProgressIndicator(),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Form(
                    key: _formKey,
                    child: Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _controller,
                            enabled: !_isProcessing,
                            decoration: const InputDecoration(
                              labelText: 'New task',
                              border: OutlineInputBorder(),
                            ),
                            validator: (value) {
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
                          onPressed: _isProcessing ? null : _addTask,
                          child: const Text('Add Task'),
                        ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      Expanded(
                        child: SegmentedButton<TaskFilter>(
                          segments: const [
                            ButtonSegment(value: TaskFilter.all, label: Text('All')),
                            ButtonSegment(value: TaskFilter.completed, label: Text('Done')),
                            ButtonSegment(value: TaskFilter.incomplete, label: Text('Pending')),
                          ],
                          selected: {_filter},
                          onSelectionChanged: (s) => setState(() => _filter = s.first),
                        ),
                      ),
                      const SizedBox(width: 8),
                      DropdownButton<TaskSort>(
                        value: _sort,
                        items: const [
                          DropdownMenuItem(value: TaskSort.newest, child: Text('Newest')),
                          DropdownMenuItem(value: TaskSort.oldest, child: Text('Oldest')),
                          DropdownMenuItem(value: TaskSort.az, child: Text('A → Z')),
                          DropdownMenuItem(value: TaskSort.za, child: Text('Z → A')),
                        ],
                        onChanged: (v) {
                          if (v != null) setState(() => _sort = v);
                        },
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  child: Row(
                    children: [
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
                          ? const Center(child: Text('No tasks match this filter.'))
                          : ListView.builder(
                              itemCount: displayed.length,
                              itemBuilder: (context, index) {
                                final Task task = displayed[index];
                                return ListTile(
                                  key: Key('task_${task.id}'),
                                  onTap: () => _showEditDialog(task),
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
                                    children: [
                                      IconButton(
                                        icon: Icon(
                                          task.isDone
                                              ? Icons.check_circle
                                              : Icons.check_circle_outline,
                                          color: Colors.green,
                                        ),
                                        tooltip: 'Complete',
                                        onPressed: _isProcessing
                                            ? null
                                            : () => _toggleTask(task),
                                      ),
                                      IconButton(
                                        icon: const Icon(Icons.delete, color: Colors.red),
                                        tooltip: 'Delete',
                                        onPressed: _isProcessing
                                            ? null
                                            : () => _deleteTask(task),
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
