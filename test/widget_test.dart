import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_guide_app/services/ai_planner_service.dart';

void main() {
  test('getPlaceImage returns empty string for unknown places (no generic city photos)', () {
    expect(AIPlannerService.getPlaceImage('Unknown Random Place XYZ', 'Nowhere', 'Attraction'), '');
  });

  test('getPlaceImage returns sanitized wsrv URL for known landmarks', () {
    final url = AIPlannerService.getPlaceImage('Chitradurga Fort', 'Chitradurga', 'Attraction');
    expect(url.startsWith('https://wsrv.nl/?url='), true);
  });

  test('sanitizeImageUrl wraps wikimedia URLs through wsrv.nl', () {
    final out = AIPlannerService.sanitizeImageUrl(
        'https://upload.wikimedia.org/wikipedia/commons/a/ab/Test.jpg');
    expect(out.startsWith('https://wsrv.nl/?url='), true);
  });
}
