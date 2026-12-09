class QrPassToken {
  final String payload;
  final String holderName;
  final String holderStatus;
  final DateTime issuedAt;
  final Duration ttl;

  const QrPassToken({
    required this.payload,
    required this.holderName,
    required this.holderStatus,
    required this.issuedAt,
    this.ttl = const Duration(seconds: 60),
  });

  DateTime get expiresAt => issuedAt.add(ttl);

  Duration remainingTime(DateTime now) {
    final diff = expiresAt.difference(now);
    return diff.isNegative ? Duration.zero : diff;
  }
}