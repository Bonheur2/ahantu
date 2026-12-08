import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../local_db.dart';
import '../theme.dart';

const _noteColors = [Colors.white, Color(0xFFFFF3C4), Color(0xFFDDEBFF), Color(0xFFDDF5E4), Color(0xFFFFE0E6), Color(0xFFEBE0FF)];

class _Item {
  _Item(this.done, String text) : c = TextEditingController(text: text);
  bool done;
  final TextEditingController c;
}

List<_Item> _parseList(String body) => [
      for (final l in body.split('\n').where((l) => l.trim().isNotEmpty))
        l.startsWith('[x] ') ? _Item(true, l.substring(4)) : _Item(false, l.startsWith('[ ] ') ? l.substring(4) : l),
    ];

String _joinList(List<_Item> items) =>
    items.where((i) => i.c.text.trim().isNotEmpty).map((i) => '${i.done ? '[x]' : '[ ]'} ${i.c.text.trim()}').join('\n');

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

  Future<void> _open([Map<String, Object?>? note, String kind = 'text']) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => NoteEditor(note: note, newKind: kind)));
    _load();
  }

  Future<void> _newNote() async {
    final kind = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(leading: const Icon(LucideIcons.fileText), title: const Text('Text note'), onTap: () => Navigator.pop(ctx, 'text')),
          ListTile(leading: const Icon(LucideIcons.listChecks), title: const Text('Checklist'), onTap: () => Navigator.pop(ctx, 'list')),
        ]),
      ),
    );
    if (kind != null) _open(null, kind);
  }

  Widget _card(Map<String, Object?> n) {
    final title = (n['title'] as String).trim();
    final body = (n['body'] as String).trim();
    final isList = n['kind'] == 'list';
    final items = isList ? _parseList(body) : <_Item>[];
    final doneCount = items.where((i) => i.done).length;
    final pinned = n['pinned'] == 1;
    return Material(
      color: _noteColors[(n['color'] as int).clamp(0, _noteColors.length - 1)],
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => _open(n),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(14), border: Border.all(color: C.line)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              if (isList) const Padding(padding: EdgeInsets.only(right: 6), child: Icon(LucideIcons.listChecks, size: 15, color: C.body)),
              Expanded(child: Text(title.isEmpty ? 'Untitled' : title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600))),
              if (pinned) const Icon(LucideIcons.pin, size: 14, color: C.amber),
            ]),
            if (body.isNotEmpty) ...[
              const SizedBox(height: 4),
              if (isList)
                Text('$doneCount of ${items.length} done  -  ${items.take(2).map((i) => i.c.text).join(', ')}', maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, color: C.body, height: 1.35))
              else
                Text(body, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14, color: C.body, height: 1.35)),
            ],
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final q = _q.toLowerCase();
    final shown = _notes.where((n) => '${n['title']} ${n['body']}'.toLowerCase().contains(q)).toList();
    return Scaffold(
      backgroundColor: C.bg,
      floatingActionButton: FloatingActionButton(onPressed: _newNote, backgroundColor: C.yellow, foregroundColor: C.ink, child: const Icon(LucideIcons.plus)),
      body: SafeArea(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Padding(padding: EdgeInsets.fromLTRB(20, 16, 20, 8), child: Text('Notes', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600))),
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
                    itemBuilder: (_, i) => _card(shown[i]),
                  ),
          ),
        ]),
      ),
    );
  }
}

class NoteEditor extends StatefulWidget {
  const NoteEditor({super.key, this.note, this.newKind = 'text'});
  final Map<String, Object?>? note;
  final String newKind;

  @override
  State<NoteEditor> createState() => _NoteEditorState();
}

class _NoteEditorState extends State<NoteEditor> {
  final _db = LocalDb.instance;
  late final _title = TextEditingController(text: widget.note?['title'] as String? ?? '');
  late final _body = TextEditingController(text: widget.note?['kind'] == 'list' ? '' : widget.note?['body'] as String? ?? '');
  late int? _id = widget.note?['id'] as int?;
  late String _kind = widget.note?['kind'] as String? ?? widget.newKind;
  late int _color = widget.note?['color'] as int? ?? 0;
  late bool _pinned = widget.note?['pinned'] == 1;
  late List<_Item> _items = _kind == 'list' ? _parseList(widget.note?['body'] as String? ?? '') : [];
  bool _deleted = false;

  @override
  void initState() {
    super.initState();
    if (_kind == 'list' && _items.isEmpty) _items.add(_Item(false, ''));
  }

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    for (final i in _items) {
      i.c.dispose();
    }
    super.dispose();
  }

  String get _bodyText => _kind == 'list' ? _joinList(_items) : _body.text;

  Future<void> _save() async {
    if (_deleted) return;
    final t = _title.text.trim();
    final b = _bodyText.trim();
    if (t.isEmpty && b.isEmpty) {
      if (_id != null) await _db.deleteNote(_id!);
      return;
    }
    _id = await _db.saveNote(_id, t, _bodyText, color: _color, pinned: _pinned, kind: _kind);
  }

  void _toggleKind() {
    setState(() {
      if (_kind == 'text') {
        _items = _parseList(_body.text);
        if (_items.isEmpty) _items.add(_Item(false, ''));
        _kind = 'list';
      } else {
        _body.text = _items.map((i) => i.c.text).where((t) => t.trim().isNotEmpty).join('\n');
        _kind = 'text';
      }
    });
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

  static const _plain = InputDecoration(border: InputBorder.none, enabledBorder: InputBorder.none, focusedBorder: InputBorder.none, filled: false, contentPadding: EdgeInsets.zero);

  Widget _listEditor() => ListView(
        children: [
          for (var i = 0; i < _items.length; i++)
            Row(children: [
              Checkbox(
                value: _items[i].done,
                activeColor: C.green,
                shape: const CircleBorder(),
                onChanged: (v) => setState(() => _items[i].done = v ?? false),
              ),
              Expanded(
                child: TextField(
                  controller: _items[i].c,
                  textCapitalization: TextCapitalization.sentences,
                  style: TextStyle(fontSize: 16, decoration: _items[i].done ? TextDecoration.lineThrough : null, color: _items[i].done ? C.muted : C.ink),
                  decoration: _plain.copyWith(hintText: 'Item'),
                  onSubmitted: (_) => setState(() => _items.insert(i + 1, _Item(false, ''))),
                ),
              ),
              IconButton(
                onPressed: () => setState(() {
                  _items.removeAt(i).c.dispose();
                  if (_items.isEmpty) _items.add(_Item(false, ''));
                }),
                icon: const Icon(LucideIcons.x, size: 16, color: C.muted),
              ),
            ]),
          TextButton.icon(onPressed: () => setState(() => _items.add(_Item(false, ''))), icon: const Icon(LucideIcons.plus, size: 16), label: const Text('Add item')),
        ],
      );

  @override
  Widget build(BuildContext context) {
    final bg = _noteColors[_color];
    return PopScope(
      onPopInvokedWithResult: (_, _) => _save(),
      child: Scaffold(
        backgroundColor: bg,
        appBar: AppBar(
          backgroundColor: bg,
          surfaceTintColor: Colors.transparent,
          actions: [
            IconButton(onPressed: () => setState(() => _pinned = !_pinned), icon: Icon(LucideIcons.pin, size: 20, color: _pinned ? C.amber : C.muted)),
            IconButton(onPressed: _toggleKind, tooltip: 'Switch text / checklist', icon: Icon(_kind == 'list' ? LucideIcons.fileText : LucideIcons.listChecks, size: 20)),
            if (_id != null) IconButton(onPressed: _delete, icon: const Icon(LucideIcons.trash2, size: 20, color: C.redDark)),
          ],
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Column(children: [
              TextField(
                controller: _title,
                textCapitalization: TextCapitalization.sentences,
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w600),
                decoration: _plain.copyWith(hintText: 'Title'),
              ),
              const SizedBox(height: 6),
              Expanded(
                child: _kind == 'list'
                    ? _listEditor()
                    : TextField(
                        controller: _body,
                        expands: true,
                        maxLines: null,
                        minLines: null,
                        textAlignVertical: TextAlignVertical.top,
                        textCapitalization: TextCapitalization.sentences,
                        style: const TextStyle(fontSize: 16, height: 1.5),
                        decoration: _plain.copyWith(hintText: 'Write something...'),
                      ),
              ),
              SizedBox(
                height: 44,
                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  for (var i = 0; i < _noteColors.length; i++)
                    GestureDetector(
                      onTap: () => setState(() => _color = i),
                      child: Container(
                        width: 30,
                        height: 30,
                        margin: const EdgeInsets.symmetric(horizontal: 6),
                        decoration: BoxDecoration(
                          color: _noteColors[i],
                          shape: BoxShape.circle,
                          border: Border.all(color: _color == i ? C.ink : const Color(0xFFCCD3DF), width: _color == i ? 2 : 1),
                        ),
                      ),
                    ),
                ]),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
