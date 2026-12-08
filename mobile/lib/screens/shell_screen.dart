import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../session.dart';
import '../theme.dart';
import 'calendar_screen.dart';
import 'chat_screen.dart';
import 'home_screen.dart';
import 'notes_screen.dart';
import 'profile_screen.dart';

/// Bottom tab bar: Home (tracking), Chat with the admin, Notes.
class ShellScreen extends StatefulWidget {
  const ShellScreen({super.key});

  @override
  State<ShellScreen> createState() => _ShellScreenState();
}

class _ShellScreenState extends State<ShellScreen> {
  int _tab = 0;

  void _select(int i) {
    setState(() => _tab = i);
    SessionScope.of(context).chat.setOpen(i == 2);
  }

  @override
  Widget build(BuildContext context) {
    final chat = SessionScope.of(context).chat;
    return Scaffold(
      body: IndexedStack(index: _tab, children: const [HomeScreen(), CalendarScreen(), ChatScreen(), NotesScreen(), ProfileScreen()]),
      bottomNavigationBar: ListenableBuilder(
        listenable: chat,
        builder: (context, _) => NavigationBar(
          selectedIndex: _tab,
          onDestinationSelected: _select,
          height: 66,
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          indicatorColor: C.amberBg,
          labelTextStyle: WidgetStateProperty.all(const TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
          destinations: [
            const NavigationDestination(icon: Icon(LucideIcons.house), selectedIcon: Icon(LucideIcons.house, color: C.amber), label: 'Today'),
            const NavigationDestination(icon: Icon(LucideIcons.calendarDays), selectedIcon: Icon(LucideIcons.calendarDays, color: C.amber), label: 'Calendar'),
            NavigationDestination(
              icon: Badge(isLabelVisible: chat.unread > 0, label: Text('${chat.unread}'), child: const Icon(LucideIcons.messageCircle)),
              selectedIcon: const Icon(LucideIcons.messageCircle, color: C.amber),
              label: 'Chat',
            ),
            const NavigationDestination(icon: Icon(LucideIcons.notebookPen), selectedIcon: Icon(LucideIcons.notebookPen, color: C.amber), label: 'Notes'),
            const NavigationDestination(icon: Icon(LucideIcons.user), selectedIcon: Icon(LucideIcons.user, color: C.amber), label: 'Profile'),
          ],
        ),
      ),
    );
  }
}
