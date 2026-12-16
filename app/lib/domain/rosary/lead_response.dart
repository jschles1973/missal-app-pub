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

/// A pack line: its own ℟ lines (Hail Mary, Glory Be) are responses; others split at [marks] (B01).
LeadResponse lineSplit(
  String who,
  String la,
  String en,
  Map<String, dynamic>? marks,
) => who == '℟' ? LeadResponse('', '', la, en) : leadResponse(la, en, marks);

/// What the voice says for these lines: everything, or only the leader's parts (the response is yours, B01).
String spokenText(List<LeadResponse> lines, {required bool leadOnly}) => [
  for (final l in lines) ...[l.leadEn, if (!leadOnly || !l.split) l.respEn],
].where((s) => s.isNotEmpty).join(' ');
