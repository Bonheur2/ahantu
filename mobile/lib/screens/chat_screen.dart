import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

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

  @override
  void dispose() {
    _text.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _toBottom() => WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scroll.hasClients) _scroll.animateTo(_scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 200), curve: Curves.easeOut);
      });

  void _send(ChatController chat) {
    final t = _text.text;
    if (t.trim().isEmpty) return;
    _text.clear();
    chat.send(t);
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
          child: const Text('Chat with admin', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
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
                return const Center(child: Text('No messages yet.\nSay hello to the admin.', textAlign: TextAlign.center, style: TextStyle(color: C.muted)));
              }
              return ListView.builder(
                controller: _scroll,
                padding: const EdgeInsets.all(16),
                itemCount: chat.messages.length,
                itemBuilder: (_, i) {
                  final m = chat.messages[i];
                  return Align(
                    alignment: m.fromMe ? Alignment.centerRight : Alignment.centerLeft,
                    child: Container(
                      constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.78),
                      margin: const EdgeInsets.only(bottom: 8),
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
                        Align(alignment: Alignment.centerLeft, child: Text(m.body, style: const TextStyle(fontSize: 15, height: 1.35))),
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
                },
              );
            },
          ),
        ),
        Container(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
          color: Colors.white,
          child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Expanded(
              child: TextField(
                controller: _text,
                minLines: 1,
                maxLines: 4,
                maxLength: 2000,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(hintText: 'Message', counterText: '', isDense: true),
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: 48,
              height: 48,
              child: FilledButton(
                style: FilledButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(48, 48)),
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
