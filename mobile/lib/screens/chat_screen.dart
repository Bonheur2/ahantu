import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:image_picker/image_picker.dart';

import '../api.dart';
import '../chat.dart';
import '../session.dart';
import '../theme.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _text = TextEditingController();
  final _scroll = ScrollController();
  int _shown = 0;
  bool _uploading = false;

  @override
  void dispose() {
    _text.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _toBottom() => WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scroll.hasClients) _scroll.animateTo(_scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 200), curve: Curves.easeOut);
      });

  Future<void> _photo(ChatController chat) async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(leading: const Icon(LucideIcons.camera), title: const Text('Take a photo'), onTap: () => Navigator.pop(ctx, ImageSource.camera)),
          ListTile(leading: const Icon(LucideIcons.image), title: const Text('Choose from gallery'), onTap: () => Navigator.pop(ctx, ImageSource.gallery)),
        ]),
      ),
    );
    if (source == null) return;
    final file = await ImagePicker().pickImage(source: source, maxWidth: 1600, imageQuality: 80);
    if (file == null) return;
    setState(() => _uploading = true);
    try {
      await chat.sendImage(file.path);
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  void _viewImage(String url) => Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(backgroundColor: Colors.black, foregroundColor: Colors.white),
          body: Center(child: InteractiveViewer(child: Image.network(url))),
        ),
      ));

  void _send(ChatController chat) {
    final t = _text.text;
    if (t.trim().isEmpty) return;
    _text.clear();
    chat.send(t);
  }

  bool _sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

  String _dayLabel(DateTime d) {
    final now = DateTime.now();
    if (_sameDay(d, now)) return 'Today';
    if (_sameDay(d, now.subtract(const Duration(days: 1)))) return 'Yesterday';
    return '${d.day}/${d.month}/${d.year}';
  }

  String _hm(DateTime d) => '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final chat = SessionScope.of(context).chat;
    return SafeArea(
      child: Column(children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
          decoration: const BoxDecoration(color: Colors.white, border: Border(bottom: BorderSide(color: C.line))),
          child: Row(children: [
            const CircleAvatar(radius: 18, backgroundColor: C.dark, child: Icon(LucideIcons.shieldCheck, size: 18, color: C.yellow)),
            const SizedBox(width: 12),
            const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Admin', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
              Text('Messages are saved on this phone', style: TextStyle(fontSize: 11, color: C.muted)),
            ]),
          ]),
        ),
        Expanded(
          child: ListenableBuilder(
            listenable: chat,
            builder: (context, _) {
              if (chat.messages.length != _shown) {
                _shown = chat.messages.length;
                _toBottom();
              }
              if (chat.messages.isEmpty) {
                return const Center(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Icon(LucideIcons.messagesSquare, size: 40, color: C.muted),
                    SizedBox(height: 12),
                    Text('No messages yet.\nSay hello to the admin.', textAlign: TextAlign.center, style: TextStyle(color: C.muted, height: 1.4)),
                  ]),
                );
              }
              return ListView.builder(
                controller: _scroll,
                padding: const EdgeInsets.all(16),
                itemCount: chat.messages.length,
                itemBuilder: (_, i) {
                  final m = chat.messages[i];
                  final prev = i > 0 ? chat.messages[i - 1] : null;
                  final newDay = prev == null || !_sameDay(prev.at, m.at);
                  final grouped = !newDay && prev.fromMe == m.fromMe;
                  final bubble = Align(
                    alignment: m.fromMe ? Alignment.centerRight : Alignment.centerLeft,
                    child: Container(
                      constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.78),
                      margin: EdgeInsets.only(top: grouped ? 3 : 10),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: m.fromMe ? C.yellow : Colors.white,
                        border: m.fromMe ? null : Border.all(color: C.line),
                        borderRadius: BorderRadius.only(
                          topLeft: const Radius.circular(16),
                          topRight: const Radius.circular(16),
                          bottomLeft: Radius.circular(m.fromMe ? 16 : 4),
                          bottomRight: Radius.circular(m.fromMe ? 4 : 16),
                        ),
                      ),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.end, mainAxisSize: MainAxisSize.min, children: [
                        if (m.imageUrl != null)
                          Padding(
                            padding: EdgeInsets.only(bottom: m.body.isEmpty ? 0 : 6),
                            child: GestureDetector(
                              onTap: () => _viewImage(m.imageUrl!),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: Image.network(
                                  m.imageUrl!,
                                  width: 220,
                                  fit: BoxFit.cover,
                                  loadingBuilder: (_, child, p) => p == null ? child : const SizedBox(width: 220, height: 140, child: Center(child: CircularProgressIndicator(strokeWidth: 2))),
                                  errorBuilder: (_, _, _) => const SizedBox(width: 220, height: 80, child: Center(child: Icon(LucideIcons.imageOff, color: C.muted))),
                                ),
                              ),
                            ),
                          ),
                        if (m.body.isNotEmpty) Align(alignment: Alignment.centerLeft, child: Text(m.body, style: const TextStyle(fontSize: 15, height: 1.35))),
                        const SizedBox(height: 3),
                        Row(mainAxisSize: MainAxisSize.min, children: [
                          Text(_hm(m.at), style: const TextStyle(fontSize: 10, color: C.body)),
                          if (m.fromMe) ...[
                            const SizedBox(width: 4),
                            Icon(m.serverId == null ? LucideIcons.clock : LucideIcons.check, size: 11, color: C.body),
                          ],
                        ]),
                      ]),
                    ),
                  );
                  if (!newDay) return bubble;
                  return Column(children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 6, bottom: 4),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(color: C.line, borderRadius: BorderRadius.circular(10)),
                        child: Text(_dayLabel(m.at), style: const TextStyle(fontSize: 11, color: C.body, fontWeight: FontWeight.w500)),
                      ),
                    ),
                    bubble,
                  ]);
                },
              );
            },
          ),
        ),
        Container(
          color: Colors.white,
          height: 44,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            children: [
              for (final q in const ['On my way', 'OK', 'Running late', 'Need help', 'Thank you', 'I am safe'])
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ActionChip(
                    label: Text(q, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
                    backgroundColor: C.amberBg,
                    side: BorderSide.none,
                    onPressed: () => chat.send(q),
                  ),
                ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
          color: Colors.white,
          child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            SizedBox(
              width: 44,
              height: 48,
              child: _uploading
                  ? const Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: C.amber)))
                  : IconButton(onPressed: () => _photo(chat), icon: const Icon(LucideIcons.imagePlus, color: C.body)),
            ),
            Expanded(
              child: TextField(
                controller: _text,
                minLines: 1,
                maxLines: 4,
                maxLength: 2000,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  hintText: 'Message',
                  counterText: '',
                  isDense: true,
                  fillColor: C.bg,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
                  focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: const BorderSide(color: C.orange)),
                ),
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: 48,
              height: 48,
              child: FilledButton(
                style: FilledButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(48, 48), shape: const CircleBorder()),
                onPressed: () => _send(chat),
                child: const Icon(LucideIcons.send, size: 20),
              ),
            ),
          ]),
        ),
      ]),
    );
  }
}
