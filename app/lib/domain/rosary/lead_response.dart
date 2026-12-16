// Group-rosary form of a prayer (Jason 2026-12-16): the leader's part (℣) and the response (℟), split where
// assets/rosary/responses.json says the response begins; prayers not listed stay whole. R23.

/// One prayer line in both languages, split into lead and response (response empty when not split).
class LeadResponse {
  const LeadResponse(this.leadLa, this.leadEn, this.respLa, this.respEn);
  final String leadLa, leadEn, respLa, respEn;
  bool get split => respEn.isNotEmpty;
}

/// Splits [la]/[en] at the response's first words from [marks] ({'la': ..., 'en': ...}); whole when not found.
LeadResponse leadResponse(String la, String en, Map<String, dynamic>? marks) {
  if (marks == null) return LeadResponse(la, en, '', '');
  final i = la.indexOf(marks['la'] as String),
      j = en.indexOf(marks['en'] as String);
  if (j <= 0) return LeadResponse(la, en, '', '');
  return LeadResponse(
    i > 0 ? la.substring(0, i).trim() : la,
    en.substring(0, j).trim(),
    i > 0 ? la.substring(i).trim() : '',
    en.substring(j).trim(),
  );
}

/// Phrases to speak one by one, each with the rest after it (ms): short at a comma, longer at a full stop.
List<(String, int)> phrases(String text, {double slow = 1}) {
  final out = <(String, int)>[];
  for (final m in RegExp(r'[^,;:.!?]+[,;:.!?]*').allMatches(text)) {
    final p = m.group(0)!.trim();
    if (p.isEmpty) continue;
    final end = p[p.length - 1];
    final rest = '.!?'.contains(end) ? 650 : (',;:'.contains(end) ? 300 : 150);
    out.add((p, (rest * slow).round()));
  }
  return out;
}
