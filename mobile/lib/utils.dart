String timeAgo(DateTime? t) {
  if (t == null) return '-';
  final s = DateTime.now().difference(t).inSeconds;
  if (s < 10) return 'just now';
  if (s < 60) return '${s}s ago';
  final m = (s / 60).round();
  if (m < 60) return '$m min ago';
  final h = (m / 60).round();
  if (h < 24) return '$h hr ago';
  return '${(h / 24).round()} d ago';
}

String platformLabel(String platform) => switch (platform) {
      'android' => 'Android',
      'ios' => 'iOS',
      _ => 'Device',
    };
