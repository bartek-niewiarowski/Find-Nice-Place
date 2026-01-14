class McpRecommendation {
  final String placeId;
  final String reason;

  const McpRecommendation({required this.placeId, required this.reason});

  factory McpRecommendation.fromJson(Map<String, dynamic> json) {
    return McpRecommendation(
      placeId: (json['place_id'] ?? '').toString(),
      reason: (json['reason'] ?? '').toString(),
    );
  }
}
