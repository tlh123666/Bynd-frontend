/// 同一会话时长在实时页和底部入口共用；紧凑样式仅省略分钟的前导零。
String formatActivityTime(Duration value, {bool compactMinutes = false}) {
  final total = value.inSeconds;
  final hours = total ~/ 3600;
  final minutes = (total ~/ 60 % 60).toString().padLeft(2, '0');
  final seconds = (total % 60).toString().padLeft(2, '0');
  if (hours > 0) return '$hours:$minutes:$seconds';
  return compactMinutes ? '${total ~/ 60}:$seconds' : '$minutes:$seconds';
}
