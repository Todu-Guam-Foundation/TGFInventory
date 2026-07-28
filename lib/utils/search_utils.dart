final RegExp whitespaceRegex = RegExp(r'\s+');

int calculateRelevanceScore(String item, List<String> queryTokens, String rawQuery) {
  if (rawQuery.isEmpty) return 0;

  final lowerItem = item.toLowerCase();
  int score = 0;

  if (lowerItem == rawQuery) {
    score += 1500;
  } else if (lowerItem.startsWith(rawQuery)) {
    score += 500;
  }

  final itemWords = lowerItem.split(whitespaceRegex);

  for (final token in queryTokens) {
    if (!lowerItem.contains(token)) continue;

    int bestTokenScore = 0;
    for (final word in itemWords) {
      if (word == token) {
        bestTokenScore = 100;
        break;
      } else if (word.startsWith(token)) {
        if (bestTokenScore < 50) bestTokenScore = 50;
      } else if (word.contains(token)) {
        if (bestTokenScore < 10) bestTokenScore = 10;
      }
    }
    score += bestTokenScore;
  }
  return score;
}