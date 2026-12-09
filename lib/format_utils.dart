String formatDuration(String isoDuration) {
  // Parses ISO 8601 duration like "PT15M33S" into "15:33"
  final regExp = RegExp(r'PT(?:(\d+)H)?(?:(\d+)M)?(?:(\d+)S)?');
  final match = regExp.firstMatch(isoDuration);

  final hours = int.tryParse(match?.group(1) ?? '') ?? 0;
  final minutes = int.tryParse(match?.group(2) ?? '') ?? 0;
  final seconds = int.tryParse(match?.group(3) ?? '') ?? 0;

  if (hours > 0) {
    return '$hours:${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }
  return '$minutes:${seconds.toString().padLeft(2, '0')}';
}

String formatCount(String countStr) {
  final count = int.tryParse(countStr) ?? 0;
  if (count >= 1000000) {
    return '${(count / 1000000).toStringAsFixed(1)}M';
  } else if (count >= 1000) {
    return '${(count / 1000).toStringAsFixed(1)}K';
  }
  return count.toString();
}

String formatDate(String isoDate) {
  final date = DateTime.parse(isoDate);
  final now = DateTime.now();
  final diff = now.difference(date);

  if (diff.inDays >= 365) {
    final years = (diff.inDays / 365).floor();
    return '$years ${years == 1 ? "year" : "years"} ago';
  } else if (diff.inDays >= 30) {
    final months = (diff.inDays / 30).floor();
    return '$months ${months == 1 ? "month" : "months"} ago';
  } else if (diff.inDays >= 1) {
    return '${diff.inDays} ${diff.inDays == 1 ? "day" : "days"} ago';
  } else {
    return 'Today';
  }
}