import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/task.dart';
import '../services/api.dart';
import '../services/auth_service.dart';
import 'login.dart';

class TasksScreen extends StatefulWidget {
  static const routeName = '/tasks';
  const TasksScreen({super.key});

  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
  List<TaskModel> _tasks = [];
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _refresh());
  }

  Future<void> _refresh() async {
    final auth = Provider.of<AuthService>(context, listen: false);
    setState(() {
      _loading = true;
      _error = null;
    });
    final token = auth.token;
    if (token == null) {
      _handleUnauthorized();
      return;
    }
    try {
      final res = await Api.get('/api/tasks', token: token);
      if (res.statusCode >= 200 && res.statusCode < 300) {
        final body = jsonDecode(res.body);
        final list = body is List ? body : (body['data'] ?? body);
        setState(() {
          _tasks = (list as List).map((e) => TaskModel.fromJson(Map<String, dynamic>.from(e))).toList();
        });
      } else if (res.statusCode == 401 || res.statusCode == 403) {
        _handleUnauthorized();
      } else {
        setState(() {
          _error = 'Unable to load tasks (server returned ${res.statusCode}).';
        });
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_error!)));
      }
    } on ApiException catch (e) {
      setState(() {
        _error = 'Network error — ${e.message}';
        _loading = false;
      });
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_error!), backgroundColor: Colors.redAccent));
      return;
    } catch (e) {
      setState(() {
        _error = 'Unexpected error — $e';
        _loading = false;
      });
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_error!), backgroundColor: Colors.redAccent));
      return;
    }
    setState(() {
      _loading = false;
    });
  }

  void _handleUnauthorized() {
    final auth = Provider.of<AuthService>(context, listen: false);
    auth.logout();
    if (mounted) Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const LoginScreen()));
  }

  Future<void> _createOrEdit({TaskModel? existing}) async {
    final titleCtl = TextEditingController(text: existing?.title ?? '');
    final descCtl = TextEditingController(text: existing?.description ?? '');
    bool completed = existing?.completed ?? false;
    final auth = Provider.of<AuthService>(context, listen: false);
    final token = auth.token;
    if (token == null) {
      _handleUnauthorized();
      return;
    }

    final result = await showDialog<bool?>(
      context: context,
      builder: (_) => StatefulBuilder(builder: (ctx, setSt) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          title: Text(existing == null ? 'Create Task' : 'Edit Task'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: titleCtl, decoration: const InputDecoration(labelText: 'Title')),
            const SizedBox(height: 8),
            TextField(controller: descCtl, decoration: const InputDecoration(labelText: 'Description')),
            const SizedBox(height: 8),
            Row(children: [
              const Text('Completed'),
              const SizedBox(width: 8),
              Checkbox(value: completed, onChanged: (v) => setSt(() => completed = v ?? false)),
            ]),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            ElevatedButton(onPressed: () async {
              final title = titleCtl.text.trim();
              if (title.isEmpty) {
                if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please provide a title for the task'), backgroundColor: Colors.orange));
                return;
              }
              final body = {'title': title, 'description': descCtl.text.trim(), 'completed': completed};
              try {
                if (existing == null) {
                  final r = await Api.post('/api/tasks', body, token: token);
                  if (r.statusCode >= 200 && r.statusCode < 300) {
                    Navigator.pop(ctx, true);
                    return;
                  }
                } else {
                  final r = await Api.put('/api/tasks/${existing.id}', body, token: token);
                  if (r.statusCode >= 200 && r.statusCode < 300) {
                    Navigator.pop(ctx, true);
                    return;
                  }
                }
                if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Failed to save task'), backgroundColor: Colors.redAccent));
                Navigator.pop(ctx, false);
              } on ApiException catch (e) {
                if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message), backgroundColor: Colors.redAccent));
                Navigator.pop(ctx, false);
              } catch (e) {
                if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Unexpected error: $e'), backgroundColor: Colors.redAccent));
                Navigator.pop(ctx, false);
              }
            }, child: const Text('Save')),
          ],
        );
      }),
    );

    if (result == true) await _refresh();
  }

  Future<void> _deleteTask(TaskModel t) async {
    final auth = Provider.of<AuthService>(context, listen: false);
    final token = auth.token;
    if (token == null) {
      _handleUnauthorized();
      return;
    }

    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete Task'),
        content: Text.rich(
          TextSpan(
            children: [
              const TextSpan(text: 'Are you sure you want to delete '),
              TextSpan(text: '"', style: const TextStyle(color: Colors.black54)),
              TextSpan(text: t.title, style: const TextStyle(fontWeight: FontWeight.w600)),
              TextSpan(text: '"? This action cannot be undone.'),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent), onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
        ],
      ),
    );

    if (ok == true) {
      try {
        final res = await Api.delete('/api/tasks/${t.id}', token: token);
        if (res.statusCode == 204 || (res.statusCode >= 200 && res.statusCode < 300)) {
          if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Task deleted'), behavior: SnackBarBehavior.floating));
          await _refresh();
        } else {
          if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Delete failed (${res.statusCode})'), backgroundColor: Colors.redAccent));
        }
      } on ApiException catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message), backgroundColor: Colors.redAccent));
      } catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Unexpected error: $e'), backgroundColor: Colors.redAccent));
      }
    }
  }

  Widget _taskCard(TaskModel t) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 2,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        title: Text(t.title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
        subtitle: t.description != null && t.description!.isNotEmpty
            ? Padding(
                padding: const EdgeInsets.only(top: 8.0),
                child: Text(t.description!, maxLines: 2, overflow: TextOverflow.ellipsis),
              )
            : null,
        leading: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Checkbox(
            value: t.completed,
            onChanged: (v) async {
              final auth = Provider.of<AuthService>(context, listen: false);
              final token = auth.token;
              if (token == null) { _handleUnauthorized(); return; }
              final body = {'title': t.title, 'description': t.description ?? '', 'completed': v ?? false};
              try {
                final r = await Api.put('/api/tasks/${t.id}', body, token: token);
                if (r.statusCode >= 200 && r.statusCode < 300) await _refresh();
              } on ApiException catch (e) {
                if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message), backgroundColor: Colors.redAccent));
              } catch (e) {
                if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Unexpected error: $e'), backgroundColor: Colors.redAccent));
              }
            },
          )
        ]),
        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
          IconButton(icon: const Icon(Icons.edit_outlined), tooltip: 'Edit', onPressed: () => _createOrEdit(existing: t)),
          IconButton(icon: const Icon(Icons.delete_outline, color: Colors.redAccent), tooltip: 'Delete', onPressed: () => _deleteTask(t)),
        ]),
        onTap: () => _createOrEdit(existing: t),
      ),
    );
  }

  Widget _body() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(children: [
              const Icon(Icons.error_outline, size: 48, color: Colors.redAccent),
              const SizedBox(height: 12),
              Text(_error!, style: const TextStyle(color: Colors.redAccent, fontSize: 16), textAlign: TextAlign.center),
              const SizedBox(height: 12),
              ElevatedButton(onPressed: _refresh, child: const Text('Retry')),
            ]),
          )
        ],
      );
    }
    if (_tasks.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          Padding(
            padding: const EdgeInsets.all(28),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              const Icon(Icons.inbox, size: 72, color: Colors.black38),
              const SizedBox(height: 12),
              const Text('No tasks yet', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              const Text('Tap the button below to create your first task', textAlign: TextAlign.center, style: TextStyle(color: Colors.black54)),
              const SizedBox(height: 16),
              ElevatedButton(onPressed: () => _createOrEdit(), child: const Text('Create a task')),
            ]),
          )
        ],
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(12),
      itemCount: _tasks.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (_, i) => _taskCard(_tasks[i]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthService>(context);

    // FAB should be visible only when there are existing tasks and not loading and no error.
    final showFab = !_loading && _error == null && _tasks.isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Tasks'),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8.0),
            child: Center(child: Text(auth.username ?? '', style: const TextStyle(fontSize: 14, color: Colors.black54))),
          ),
          IconButton(
            onPressed: () async {
              await auth.logout();
              if (!mounted) return;
              Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const LoginScreen()));
            },
            icon: const Icon(Icons.logout),
            tooltip: 'Sign out',
          ),
        ],
      ),
      floatingActionButton: showFab
          ? FloatingActionButton(
              onPressed: () => _createOrEdit(),
              child: const Icon(Icons.add),
            )
          : null,
      body: RefreshIndicator(onRefresh: _refresh, child: _body()),
    );
  }
}
