import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../local_db.dart';
import '../theme.dart';

class NotesScreen extends StatefulWidget {
  const NotesScreen({super.key});

  @override
  State<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends State<NotesScreen> {
  final _db = LocalDb.instance;
  List<Map<String, Object?>> _notes = [];
  String _q = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final n = await _db.notes();
    if (mounted) setState(() => _notes = n);
  }

  Future<void> _open([Map<String, Object?>? note]) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => NoteEditor(note: note)));
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final q = _q.toLowerCase();
    final shown = _notes.where((n) => '${n['title']} ${n['body']}'.toLowerCase().contains(q)).toList();
    return Scaffold(
      backgroundColor: C.bg,
      floatingActionButton: FloatingActionButton(
        onPressed: () => _open(),
        backgroundColor: C.yellow,
        foregroundColor: C.ink,
        child: const Icon(LucideIcons.plus),
      ),
      body: SafeArea(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: Text('Notes', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600)),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: TextField(
              onChanged: (v) => setState(() => _q = v),
              decoration: const InputDecoration(hintText: 'Search notes', prefixIcon: Icon(LucideIcons.search, size: 18), isDense: true),
            ),
          ),
          Expanded(
            child: shown.isEmpty
                ? Center(child: Text(_notes.isEmpty ? 'No notes yet.\nTap + to write one.' : 'No notes match.', textAlign: TextAlign.center, style: const TextStyle(color: C.muted)))
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 90),
                    itemCount: shown.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (_, i) {
                      final n = shown[i];
                      final title = (n['title'] as String).trim();
                      final body = (n['body'] as String).trim();
                      return Material(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () => _open(n),
                          child: Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(borderRadius: BorderRadius.circular(14), border: Border.all(color: C.line)),
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(title.isEmpty ? 'Untitled' : title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                              if (body.isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text(body, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14, color: C.body, height: 1.35)),
                              ],
                            ]),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ]),
      ),
    );
  }
}

class NoteEditor extends StatefulWidget {
  const NoteEditor({super.key, this.note});
  final Map<String, Object?>? note;

  @override
  State<NoteEditor> createState() => _NoteEditorState();
}

class _NoteEditorState extends State<NoteEditor> {
  final _db = LocalDb.instance;
  late final _title = TextEditingController(text: widget.note?['title'] as String? ?? '');
  late final _body = TextEditingController(text: widget.note?['body'] as String? ?? '');
  late int? _id = widget.note?['id'] as int?;
  bool _deleted = false;

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  // Saves on the way out (back button or swipe); empty new notes are dropped.
  Future<void> _save() async {
    if (_deleted) return;
    final t = _title.text.trim(), b = _body.text.trim();
    if (t.isEmpty && b.isEmpty) {
      if (_id != null) await _db.deleteNote(_id!);
      return;
    }
    _id = await _db.saveNote(_id, t, _body.text);
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete this note?', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: C.redDark, foregroundColor: Colors.white, shape: const RoundedRectangleBorder()),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    if (_id != null) await _db.deleteNote(_id!);
    _deleted = true;
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      onPopInvokedWithResult: (_, _) => _save(),
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: C.bg,
          surfaceTintColor: Colors.transparent,
          actions: [
            if (_id != null) IconButton(onPressed: _delete, icon: const Icon(LucideIcons.trash2, size: 20, color: C.redDark)),
          ],
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
            child: Column(children: [
              TextField(
                controller: _title,
                textCapitalization: TextCapitalization.sentences,
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w600),
                decoration: const InputDecoration(hintText: 'Title', border: InputBorder.none, enabledBorder: InputBorder.none, focusedBorder: InputBorder.none, filled: false, contentPadding: EdgeInsets.zero),
              ),
              Expanded(
                child: TextField(
                  controller: _body,
                  expands: true,
                  maxLines: null,
                  minLines: null,
                  textAlignVertical: TextAlignVertical.top,
                  textCapitalization: TextCapitalization.sentences,
                  style: const TextStyle(fontSize: 16, height: 1.5),
                  decoration: const InputDecoration(hintText: 'Write something...', border: InputBorder.none, enabledBorder: InputBorder.none, focusedBorder: InputBorder.none, filled: false, contentPadding: EdgeInsets.zero),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
