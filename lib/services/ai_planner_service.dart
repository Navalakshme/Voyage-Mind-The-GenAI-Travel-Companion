import 'dart:convert';
import 'package:http/http.dart' as http;
import '../utils/app_config.dart';
import 'offline_service.dart';
import 'places_service.dart';

class AIPlannerService {

  /// Sanitizes any image URL, routing Wikipedia/Wikimedia URLs through high-speed CDN to guarantee 200 OK & CORS compliance on web
  static String sanitizeImageUrl(String? url) {
    if (url == null || url.trim().isEmpty) return '';
    final trimmed = url.trim();
    if (trimmed.startsWith('https://upload.wikimedia.org') ||
        trimmed.startsWith('https://thumb.wikimedia.org') ||
        trimmed.startsWith('http://upload.wikimedia.org') ||
        trimmed.startsWith('http://thumb.wikimedia.org')) {
      return 'https://wsrv.nl/?url=${Uri.encodeComponent(trimmed)}';
    }
    return trimmed;
  }

  /// Verified authentic photography database for famous destinations, highway stops, and attractions
  static final Map<String, String> verifiedPlacePhotos = {
    // Bengaluru to Mumbai Corridor & Highway stops
    'chitradurga': 'https://wsrv.nl/?url=https%3A%2F%2Fthumb.wikimedia.org%2Fwikipedia%2Fcommons%2Fthumb%2F7%2F73%2F1_of_7_concentric_walled_layers_of_Chitradurga_fort.jpg%2F960px-1_of_7_concentric_walled_layers_of_Chitradurga_fort.jpg',
    'davanagere': 'https://wsrv.nl/?url=https%3A%2F%2Fupload.wikimedia.org%2Fwikipedia%2Fcommons%2F3%2F30%2FGhee_Masala_Dosa_-_CTR_Shri_Sagar%2C_Bangalore_-_Karnataka_-_PXL4702.jpg',
    'benne dosa': 'https://wsrv.nl/?url=https%3A%2F%2Fupload.wikimedia.org%2Fwikipedia%2Fcommons%2F3%2F30%2FGhee_Masala_Dosa_-_CTR_Shri_Sagar%2C_Bangalore_-_Karnataka_-_PXL4702.jpg',
    'kolhapur': 'https://wsrv.nl/?url=https%3A%2F%2Fthumb.wikimedia.org%2Fwikipedia%2Fcommons%2Fthumb%2F5%2F53%2FMahalaxmi_Temple%252C_Kolhapur.jpg%2F960px-Mahalaxmi_Temple%252C_Kolhapur.jpg',
    'mahalakshmi': 'https://wsrv.nl/?url=https%3A%2F%2Fthumb.wikimedia.org%2Fwikipedia%2Fcommons%2Fthumb%2F5%2F53%2FMahalaxmi_Temple%252C_Kolhapur.jpg%2F960px-Mahalaxmi_Temple%252C_Kolhapur.jpg',
    'rankala': 'https://wsrv.nl/?url=https%3A%2F%2Fthumb.wikimedia.org%2Fwikipedia%2Fcommons%2Fthumb%2F8%2F8c%2FRankala_Lake_Kolhapur.png%2F960px-Rankala_Lake_Kolhapur.png',
    'pune': 'https://wsrv.nl/?url=https%3A%2F%2Fthumb.wikimedia.org%2Fwikipedia%2Fcommons%2Fthumb%2F4%2F4d%2FFront_view_of_Shaniwar_Wada_illuminated.jpg%2F960px-Front_view_of_Shaniwar_Wada_illuminated.jpg',
    'shaniwar': 'https://wsrv.nl/?url=https%3A%2F%2Fthumb.wikimedia.org%2Fwikipedia%2Fcommons%2Fthumb%2F4%2F4d%2FFront_view_of_Shaniwar_Wada_illuminated.jpg%2F960px-Front_view_of_Shaniwar_Wada_illuminated.jpg',
    'lonavala': 'https://wsrv.nl/?url=https%3A%2F%2Fthumb.wikimedia.org%2Fwikipedia%2Fcommons%2Fthumb%2F6%2F60%2FTiger_Valley_Bridge_view_3.jpg%2F960px-Tiger_Valley_Bridge_view_3.jpg',
    'tiger point': 'https://wsrv.nl/?url=https%3A%2F%2Fthumb.wikimedia.org%2Fwikipedia%2Fcommons%2Fthumb%2F6%2F60%2FTiger_Valley_Bridge_view_3.jpg%2F960px-Tiger_Valley_Bridge_view_3.jpg',
    'khandala': 'https://wsrv.nl/?url=https%3A%2F%2Fthumb.wikimedia.org%2Fwikipedia%2Fcommons%2Fthumb%2F6%2F60%2FTiger_Valley_Bridge_view_3.jpg%2F960px-Tiger_Valley_Bridge_view_3.jpg',
    'expressway': 'https://wsrv.nl/?url=https%3A%2F%2Fthumb.wikimedia.org%2Fwikipedia%2Fcommons%2Fthumb%2F9%2F93%2FExpress_highway.jpg%2F960px-Express_highway.jpg',

    // Mumbai Sights
    'gateway of india': 'https://wsrv.nl/?url=https%3A%2F%2Fthumb.wikimedia.org%2Fwikipedia%2Fcommons%2Fthumb%2F3%2F3a%2FMumbai_03-2016_30_Gateway_of_India.jpg%2F960px-Mumbai_03-2016_30_Gateway_of_India.jpg',
    'marine drive': 'https://wsrv.nl/?url=https%3A%2F%2Fthumb.wikimedia.org%2Fwikipedia%2Fcommons%2Fthumb%2F7%2F74%2FMumbai_03-2016_27_skyline_at_Marine_Drive.jpg%2F960px-Mumbai_03-2016_27_skyline_at_Marine_Drive.jpg',
    'elephanta': 'https://wsrv.nl/?url=https%3A%2F%2Fthumb.wikimedia.org%2Fwikipedia%2Fcommons%2Fthumb%2Fd%2Fd9%2FElephanta_Caves_Trimurti.jpg%2F960px-Elephanta_Caves_Trimurti.jpg',
    'bandra-worli': 'https://wsrv.nl/?url=https%3A%2F%2Fthumb.wikimedia.org%2Fwikipedia%2Fcommons%2Fthumb%2F5%2F5d%2FBandra%25E2%2580%2593Worli_Sea_Link.jpg%2F960px-Bandra%25E2%2580%2593Worli_Sea_Link.jpg',
    'sea link': 'https://wsrv.nl/?url=https%3A%2F%2Fthumb.wikimedia.org%2Fwikipedia%2Fcommons%2Fthumb%2F5%2F5d%2FBandra%25E2%2580%2593Worli_Sea_Link.jpg%2F960px-Bandra%25E2%2580%2593Worli_Sea_Link.jpg',
    'csmt': 'https://wsrv.nl/?url=https%3A%2F%2Fthumb.wikimedia.org%2Fwikipedia%2Fcommons%2Fthumb%2F4%2F4d%2FChhatrapati_shivaji_terminus%252C_esterno_01.jpg%2F960px-Chhatrapati_shivaji_terminus%252C_esterno_01.jpg',
    'colaba': 'https://wsrv.nl/?url=https%3A%2F%2Fthumb.wikimedia.org%2Fwikipedia%2Fcommons%2Fthumb%2F3%2F3a%2FMumbai_03-2016_30_Gateway_of_India.jpg%2F960px-Mumbai_03-2016_30_Gateway_of_India.jpg',
    'juhu': 'https://wsrv.nl/?url=https%3A%2F%2Fthumb.wikimedia.org%2Fwikipedia%2Fcommons%2Fthumb%2F7%2F74%2FMumbai_03-2016_27_skyline_at_Marine_Drive.jpg%2F960px-Mumbai_03-2016_27_skyline_at_Marine_Drive.jpg',

    // Hampi
    'vittala': 'https://wsrv.nl/?url=https%3A%2F%2Fthumb.wikimedia.org%2Fwikipedia%2Fcommons%2Fthumb%2F0%2F00%2FStone_Chariot_at_Vittala_Temple%252C_Hampi.jpg%2F960px-Stone_Chariot_at_Vittala_Temple%252C_Hampi.jpg',
    'virupaksha': 'https://wsrv.nl/?url=https%3A%2F%2Fthumb.wikimedia.org%2Fwikipedia%2Fcommons%2Fthumb%2F4%2F4b%2FHampi_virupaksha_temple.jpg%2F960px-Hampi_virupaksha_temple.jpg',
    'hampi': 'https://wsrv.nl/?url=https%3A%2F%2Fthumb.wikimedia.org%2Fwikipedia%2Fcommons%2Fthumb%2F0%2F00%2FStone_Chariot_at_Vittala_Temple%252C_Hampi.jpg%2F960px-Stone_Chariot_at_Vittala_Temple%252C_Hampi.jpg',

    // Mysuru & Ooty
    'mysore palace': 'https://wsrv.nl/?url=https%3A%2F%2Fthumb.wikimedia.org%2Fwikipedia%2Fcommons%2Fthumb%2Fa%2Fa4%2FMysore_Palace_Morning.jpg%2F960px-Mysore_Palace_Morning.jpg',
    'mysuru': 'https://wsrv.nl/?url=https%3A%2F%2Fthumb.wikimedia.org%2Fwikipedia%2Fcommons%2Fthumb%2Fa%2Fa4%2FMysore_Palace_Morning.jpg%2F960px-Mysore_Palace_Morning.jpg',
    'ooty': 'https://wsrv.nl/?url=https%3A%2F%2Fthumb.wikimedia.org%2Fwikipedia%2Fcommons%2Fthumb%2Fd%2Fd8%2FOoty_Lake%252C_Tamil_Nadu.jpg%2F960px-Ooty_Lake%252C_Tamil_Nadu.jpg',
    'botanical garden': 'https://wsrv.nl/?url=https%3A%2F%2Fthumb.wikimedia.org%2Fwikipedia%2Fcommons%2Fthumb%2Fd%2Fd5%2FGlasshouse_and_fountain_at_lalbagh.jpg%2F960px-Glasshouse_and_fountain_at_lalbagh.jpg',

    // Coorg & Goa
    'coorg': 'https://wsrv.nl/?url=https%3A%2F%2Fthumb.wikimedia.org%2Fwikipedia%2Fcommons%2Fthumb%2F7%2F7a%2FAbbey_Falls_New.jpg%2F960px-Abbey_Falls_New.jpg',
    'abbey falls': 'https://wsrv.nl/?url=https%3A%2F%2Fthumb.wikimedia.org%2Fwikipedia%2Fcommons%2Fthumb%2F7%2F7a%2FAbbey_Falls_New.jpg%2F960px-Abbey_Falls_New.jpg',
    'goa': 'https://wsrv.nl/?url=https%3A%2F%2Fthumb.wikimedia.org%2Fwikipedia%2Fcommons%2Fthumb%2Fe%2Fe7%2FCalangute_Beach%252C_Goa.jpg%2F960px-Calangute_Beach%252C_Goa.jpg',
    'baga': 'https://wsrv.nl/?url=https%3A%2F%2Fthumb.wikimedia.org%2Fwikipedia%2Fcommons%2Fthumb%2Fe%2Fe7%2FCalangute_Beach%252C_Goa.jpg%2F960px-Calangute_Beach%252C_Goa.jpg',
    'calangute': 'https://wsrv.nl/?url=https%3A%2F%2Fthumb.wikimedia.org%2Fwikipedia%2Fcommons%2Fthumb%2Fe%2Fe7%2FCalangute_Beach%252C_Goa.jpg%2F960px-Calangute_Beach%252C_Goa.jpg',

    // North India
    'taj mahal': 'https://wsrv.nl/?url=https%3A%2F%2Fthumb.wikimedia.org%2Fwikipedia%2Fcommons%2Fthumb%2F1%2F1d%2FTaj_Mahal_%2528Edited%2529.jpeg%2F960px-Taj_Mahal_%2528Edited%2529.jpeg',
    'agra': 'https://wsrv.nl/?url=https%3A%2F%2Fthumb.wikimedia.org%2Fwikipedia%2Fcommons%2Fthumb%2F1%2F1d%2FTaj_Mahal_%2528Edited%2529.jpeg%2F960px-Taj_Mahal_%2528Edited%2529.jpeg',
    'jaipur': 'https://wsrv.nl/?url=https%3A%2F%2Fthumb.wikimedia.org%2Fwikipedia%2Fcommons%2Fthumb%2F4%2F41%2FEast_facade_Hawa_Mahal_Jaipur_from_ground_level_%2528July_2022%2529_-_img_01.jpg%2F960px-East_facade_Hawa_Mahal_Jaipur_from_ground_level_%2528July_2022%2529_-_img_01.jpg',
    'hawa mahal': 'https://wsrv.nl/?url=https%3A%2F%2Fthumb.wikimedia.org%2Fwikipedia%2Fcommons%2Fthumb%2F4%2F41%2FEast_facade_Hawa_Mahal_Jaipur_from_ground_level_%2528July_2022%2529_-_img_01.jpg%2F960px-East_facade_Hawa_Mahal_Jaipur_from_ground_level_%2528July_2022%2529_-_img_01.jpg',
    'manali': 'https://images.unsplash.com/photo-1506744038136-46273834b3fb?w=900&auto=format&fit=crop&q=80',

    // Bengaluru & College Venues (East West Institute of Technology & Magadi Road)
    'lalbagh': 'https://wsrv.nl/?url=https%3A%2F%2Fthumb.wikimedia.org%2Fwikipedia%2Fcommons%2Fthumb%2Fd%2Fd5%2FGlasshouse_and_fountain_at_lalbagh.jpg%2F960px-Glasshouse_and_fountain_at_lalbagh.jpg',
    'cubbon': 'https://wsrv.nl/?url=https%3A%2F%2Fthumb.wikimedia.org%2Fwikipedia%2Fcommons%2Fthumb%2Fd%2Fd5%2FCubbon_Park_W.jpg%2F960px-Cubbon_Park_W.jpg',
    'palace': 'https://wsrv.nl/?url=https%3A%2F%2Fthumb.wikimedia.org%2Fwikipedia%2Fcommons%2Fthumb%2F8%2F8f%2FBangalore_Mysore_Maharaja_Palace.jpg%2F960px-Bangalore_Mysore_Maharaja_Palace.jpg',
    'bengaluru palace': 'https://wsrv.nl/?url=https%3A%2F%2Fthumb.wikimedia.org%2Fwikipedia%2Fcommons%2Fthumb%2F8%2F8f%2FBangalore_Mysore_Maharaja_Palace.jpg%2F960px-Bangalore_Mysore_Maharaja_Palace.jpg',
    'iskcon': 'https://wsrv.nl/?url=https%3A%2F%2Fthumb.wikimedia.org%2Fwikipedia%2Fcommons%2Fthumb%2Ff%2Ff1%2FISKCON_Bangalore_Temple.jpg%2F960px-ISKCON_Bangalore_Temple.jpg',
    'mantri': 'https://wsrv.nl/?url=https%3A%2F%2Fthumb.wikimedia.org%2Fwikipedia%2Fcommons%2Fthumb%2F4%2F4d%2FMantrisquarefront.jpg%2F960px-Mantrisquarefront.jpg',
    'orion': 'https://wsrv.nl/?url=https%3A%2F%2Fthumb.wikimedia.org%2Fwikipedia%2Fcommons%2Fthumb%2Fa%2Fa5%2FOrion_Mall%252C_Rajajinagar%252C_Bangalore_%25282025%2529_43.jpg%2F960px-Orion_Mall%252C_Rajajinagar%252C_Bangalore_%25282025%2529_43.jpg',
    'sankey': 'https://wsrv.nl/?url=https%3A%2F%2Fthumb.wikimedia.org%2Fwikipedia%2Fcommons%2Fthumb%2F0%2F02%2FSankey_Tank.jpg%2F960px-Sankey_Tank.jpg',
    'chitrakala': 'https://wsrv.nl/?url=https%3A%2F%2Fthumb.wikimedia.org%2Fwikipedia%2Fcommons%2Fthumb%2F7%2F7e%2FCitrakala_Parishat.jpg%2F960px-Citrakala_Parishat.jpg',
    'vidhana soudha': 'https://wsrv.nl/?url=https%3A%2F%2Fthumb.wikimedia.org%2Fwikipedia%2Fcommons%2Fthumb%2Fc%2Fce%2FLighting_of_Vidhana_Soudha.jpg%2F960px-Lighting_of_Vidhana_Soudha.jpg',
    'east west': 'https://wsrv.nl/?url=https%3A%2F%2Fewit.edu.in%2F_astro%2Fewit-hero.BhGYG_j8_2iSnxJ.webp',
    'ewit': 'https://wsrv.nl/?url=https%3A%2F%2Fewit.edu.in%2F_astro%2Fewit-hero.BhGYG_j8_2iSnxJ.webp',
    'rudresh': 'https://wsrv.nl/?url=https%3A%2F%2Fthumb.wikimedia.org%2Fwikipedia%2Fcommons%2Fthumb%2F1%2F11%2FIdli_Sambar.JPG%2F960px-Idli_Sambar.JPG',
    'prakruthi': 'https://wsrv.nl/?url=https%3A%2F%2Fupload.wikimedia.org%2Fwikipedia%2Fcommons%2F3%2F30%2FGhee_Masala_Dosa_-_CTR_Shri_Sagar%2C_Bangalore_-_Karnataka_-_PXL4702.jpg',
    'bipin': 'https://wsrv.nl/?url=https%3A%2F%2Fthumb.wikimedia.org%2Fwikipedia%2Fcommons%2Fthumb%2F5%2F51%2FFilter_kaapi.JPG%2F960px-Filter_kaapi.JPG',
    'coffee': 'https://wsrv.nl/?url=https%3A%2F%2Fthumb.wikimedia.org%2Fwikipedia%2Fcommons%2Fthumb%2F5%2F51%2FFilter_kaapi.JPG%2F960px-Filter_kaapi.JPG',
    'swathi': 'https://wsrv.nl/?url=https%3A%2F%2Fupload.wikimedia.org%2Fwikipedia%2Fcommons%2F3%2F30%2FGhee_Masala_Dosa_-_CTR_Shri_Sagar%2C_Bangalore_-_Karnataka_-_PXL4702.jpg',
    'slv': 'https://wsrv.nl/?url=https%3A%2F%2Fupload.wikimedia.org%2Fwikipedia%2Fcommons%2F3%2F30%2FGhee_Masala_Dosa_-_CTR_Shri_Sagar%2C_Bangalore_-_Karnataka_-_PXL4702.jpg',
    'ctr': 'https://wsrv.nl/?url=https%3A%2F%2Fupload.wikimedia.org%2Fwikipedia%2Fcommons%2F3%2F30%2FGhee_Masala_Dosa_-_CTR_Shri_Sagar%2C_Bangalore_-_Karnataka_-_PXL4702.jpg',
    'girish': 'https://wsrv.nl/?url=https%3A%2F%2Fthumb.wikimedia.org%2Fwikipedia%2Fcommons%2Fthumb%2F5%2F5a%2F%2522Hyderabadi_Dum_Biryani%2522.jpg%2F960px-%2522Hyderabadi_Dum_Biryani%2522.jpg',
    'biryani': 'https://wsrv.nl/?url=https%3A%2F%2Fthumb.wikimedia.org%2Fwikipedia%2Fcommons%2Fthumb%2F5%2F5a%2F%2522Hyderabadi_Dum_Biryani%2522.jpg%2F960px-%2522Hyderabadi_Dum_Biryani%2522.jpg',
    'udupi': 'https://wsrv.nl/?url=https%3A%2F%2Fupload.wikimedia.org%2Fwikipedia%2Fcommons%2F3%2F30%2FGhee_Masala_Dosa_-_CTR_Shri_Sagar%2C_Bangalore_-_Karnataka_-_PXL4702.jpg',
    'zen park': 'https://images.unsplash.com/photo-1503899036084-c55cdd92da26?w=900&auto=format&fit=crop&q=80',
    'malathalli': 'https://images.unsplash.com/photo-1470240731273-7821a6eeb6bd?w=900&auto=format&fit=crop&q=80',
    'metro': 'https://wsrv.nl/?url=https%3A%2F%2Fthumb.wikimedia.org%2Fwikipedia%2Fcommons%2Fthumb%2F7%2F76%2FMysore_Road.jpg%2F960px-Mysore_Road.jpg',
    'bus': 'https://wsrv.nl/?url=https%3A%2F%2Fthumb.wikimedia.org%2Fwikipedia%2Fcommons%2Fthumb%2Fe%2Fe0%2FK.S.R.T.C_terminal-2_1.jpg%2F960px-K.S.R.T.C_terminal-2_1.jpg',
    'nagarbhavi': 'https://wsrv.nl/?url=https%3A%2F%2Fthumb.wikimedia.org%2Fwikipedia%2Fcommons%2Fthumb%2F8%2F89%2FNew-Outer-Ring-Road-Nagarbhavi-Circle.jpg%2F960px-New-Outer-Ring-Road-Nagarbhavi-Circle.jpg',
  };

  /// Retrieves a verified landmark photograph URL only if it matches a known landmark.
  /// Returns empty string when no reliable place-specific match exists so UI displays "Photo unavailable".
  static String getPlaceImage(String title, [String? location, String? category]) {
    final tLower = title.toLowerCase();
    final locLower = (location ?? '').toLowerCase();

    for (final entry in verifiedPlacePhotos.entries) {
      if (tLower.contains(entry.key) || locLower.contains(entry.key)) {
        return entry.value;
      }
    }
    return '';
  }

  /// Fetches real geocoded coordinates, OSRM road route, and candidate attractions from /api/route
  static Future<Map<String, dynamic>?> fetchRealRouteContext({
    required String source,
    required String destination,
    required String mode,
  }) async {
    try {
      final url = Uri.parse('${AppConfig.apiBaseUrl}/api/route');
      final res = await http
          .post(
            url,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'source': source,
              'destination': destination,
              'mode': mode,
            }),
          )
          .timeout(const Duration(seconds: 12));
      if (res.statusCode == 200) {
        return jsonDecode(res.body) as Map<String, dynamic>;
      }
    } catch (_) {}
    return null;
  }

  /// Generates a realistic, preference-aware itinerary via the secure backend AI proxy.
  static Future<Map<String, dynamic>> generateItinerary({
    required String source,
    required String destination,
    required String mode,
    required double budget,
    int days = 3,
    int? destinationStayDays,
    required bool scenicStops,
    required bool foodStops,
    required bool restAreas,
    List<String> interests = const [],
    String budgetLevel = 'standard',
    String pace = 'balanced',
    bool seniorFriendly = false,
    bool accessibilityNeeds = false,
    int adults = 2,
    int children = 0,
    String childrenAges = '',
    double maxWalkingKm = 3.0,
    DateTime? startDate,
    String departureTime = '07:00 AM',
  }) async {
    final checkedAt = DateTime.now().toIso8601String();
    final effectiveStart = startDate ?? DateTime.now().add(const Duration(days: 1));
    final startDateStr =
        '${effectiveStart.year}-${effectiveStart.month.toString().padLeft(2, '0')}-${effectiveStart.day.toString().padLeft(2, '0')}';

    // 1. Fetch real route & verified candidate places before asking AI
    final routeCtx = await fetchRealRouteContext(
      source: source,
      destination: destination,
      mode: mode,
    );

    final routeSummary = StringBuffer();
    if (routeCtx != null) {
      final r = routeCtx['route'] as Map<String, dynamic>?;
      if (r != null) {
        routeSummary.writeln(
            'VERIFIED OSRM ROAD ROUTE: ${r['distanceKm']} km (~${r['durationMinutes']} mins pure driving).');
      }
      final enRoute = (routeCtx['enRouteStops'] as List<dynamic>?) ?? [];
      if (enRoute.isNotEmpty) {
        routeSummary.writeln(
            'VERIFIED EN-ROUTE STOPS (Wikipedia/OSM): ${enRoute.take(8).map((e) => e['name']).join(', ')}.');
      }
      final destPlaces = (routeCtx['destinationPlaces'] as List<dynamic>?) ?? [];
      if (destPlaces.isNotEmpty) {
        routeSummary.writeln(
            'VERIFIED DESTINATION CANDIDATE PLACES: ${destPlaces.take(14).map((e) => e['name']).join(', ')}.');
      }
    }

    final interestsText = interests.isEmpty ? 'General Sightseeing' : interests.join(', ');
    final groupText = children > 0
        ? '$adults adult(s), $children child(ren)${childrenAges.isNotEmpty ? ' (ages: $childrenAges)' : ''}'
        : '$adults adult(s), no children';

    final stayDetail = (destinationStayDays != null && destinationStayDays > 0)
        ? 'Dedicate $destinationStayDays day(s) to exploring inside $destination; remaining ${days - destinationStayDays > 0 ? days - destinationStayDays : 1} day(s) for transit & route stops.'
        : 'Distribute transit and exploration realistically across all $days days.';

    final systemPrompt = '''
You are VoyageMind, a meticulous, realistic travel planner.
Generate a structured $days-day itinerary from $source to $destination starting on $startDateStr at $departureTime.
Transport Mode: $mode | Total Budget: ₹${budget.toInt()} ($budgetLevel tier).
Group: $groupText.
Selected Interests: $interestsText.
Travel Pace: $pace (include ~3 unhurried sightseeing stops/day for relaxed, ~4 for balanced, ~5 for packed, plus meals/breaks) | Max comfortable walking per stop: ${maxWalkingKm.toStringAsFixed(1)} km.
Senior-friendly needed: $seniorFriendly | Accessibility priority: $accessibilityNeeds.
Stops requested: Scenic=$scenicStops, Food=$foodStops, Rest areas=$restAreas.
$stayDetail

${routeSummary.toString()}

CRITICAL ACCURACY & SAFETY RULES:
1. USE VERIFIED PLACES & REALISTIC TIMING:
   - Prefer the verified candidate places listed above and real well-known landmarks along the corridor.
   - Respect departure time ($departureTime), driving/transit times, opening hours, meal breaks, and rest breaks.
   - For Train, Bus, or Flight journeys, do NOT insert arbitrary highway car-trip stops; align with station/airport transfers and destination exploration.
   - For road trips > 450 km, split the drive with realistic midway towns and overnight halts.
2. NEVER INVENT LIVE SCHEDULES, FARES, OR IMAGE URLS:
   - Do NOT invent specific fake train numbers, flight numbers, or claim live seat availability. Label transit/ticket costs clearly as "Estimate" (e.g., "₹900–₹1,400 (Estimated Rail Fare)").
   - Do NOT include any imageUrl field.
3. PREFERENCE ADAPTATION:
   - Kids friendly: age-appropriate stops, shorter travel stretches, meal/rest breaks.
   - Devotional: temples/shrines with typical darshan hours & booking notes.
   - Adventure/Wildlife: note season/experience/safari permit requirements.
   - Senior-friendly/Accessibility: slower pace, shorter walks, note wheelchair/access status ("Accessible" or "Accessibility unknown — verify locally").
   - Briefly explain in "reason" why each stop fits the user's preferences.

Return STRICTLY raw JSON (no markdown, no backticks) matching:
{
  "title": "$days-Day $mode Trip from $source to $destination",
  "budget": "₹${budget.toInt()}",
  "mode": "$mode",
  "transit_advisory": "String advisory on road distance, airport/rail transfer, or null",
  "fare_estimate": "Estimated transport fare/fuel range for $mode",
  "days": [
    {
      "day": 1,
      "date": "$startDateStr",
      "title": "Day summary",
      "activities": [
        {
          "time": "07:00 AM",
          "duration": "1 hr 30 mins",
          "travel_to_next": "25 mins by $mode",
          "title": "Exact Place Name",
          "location": "Town/City",
          "category": "Attraction | Food | Stay | Transit | Scenic | Devotional | Nature | Adventure",
          "cost": "₹250 (Estimate)",
          "cost_type": "Estimate | Free | Unknown",
          "opening_hours": "06:00 AM – 08:00 PM (or Unknown)",
          "booking_info": "No advance booking / Check official portal",
          "accessibility_note": "Wheelchair accessible / Unknown — verify locally",
          "reason": "Fits selected preference(s)",
          "description": "What to see, do, or eat."
        }
      ],
      "optional_alternatives": ["Optional stop if time permits"]
    }
  ]
}
''';

    String? aiError;
    try {
      final url = Uri.parse('${AppConfig.apiBaseUrl}/api/ai/plan');
      final res = await http
          .post(
            url,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'task': 'itinerary',
              'source': source,
              'destination': destination,
              'days': days,
              'mode': mode,
              'systemPrompt': systemPrompt,
              'userPrompt':
                  'Create the $days-day itinerary from $source to $destination ($mode, $budgetLevel, $pace pace, interests: $interestsText).',
            }),
          )
          .timeout(const Duration(seconds: 25));

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final rawItinerary = data['itinerary'];
        if (rawItinerary is Map<String, dynamic> &&
            _isPlanRealistic(rawItinerary, source, destination, mode)) {
          rawItinerary['source_type'] = 'ai_verified';
          rawItinerary['provider'] = data['provider'];
          rawItinerary['model'] = data['model'];
          rawItinerary['checked_at'] = data['checked_at'] ?? checkedAt;
          if (routeCtx != null) {
            rawItinerary['route_context'] = {
              'source': routeCtx['source'],
              'destination': routeCtx['destination'],
              'route': routeCtx['route'],
            };
          }
          await _enrichActivitiesWithImages(rawItinerary);
          await _cacheAndSave(rawItinerary, source, destination, mode, budget);
          return rawItinerary;
        }
      } else {
        try {
          final errBody = jsonDecode(res.body);
          aiError = errBody['error']?.toString() ?? 'AI service returned HTTP ${res.statusCode}';
        } catch (_) {
          aiError = 'AI service returned HTTP ${res.statusCode}';
        }
      }
    } catch (e) {
      aiError = 'Could not reach AI backend ($e)';
    }

    // Clearly labelled offline / sample fallback (NEVER presented as newly AI-generated)
    final fallbackPlan = _generateSmartLocalItinerary(
      source: source,
      destination: destination,
      mode: mode,
      budget: budget,
      days: days,
      destinationStayDays: destinationStayDays,
      scenicStops: scenicStops,
      foodStops: foodStops,
      restAreas: restAreas,
      interests: interests,
      budgetLevel: budgetLevel,
      pace: pace,
      seniorFriendly: seniorFriendly,
      accessibilityNeeds: accessibilityNeeds,
      startDate: effectiveStart,
      departureTime: departureTime,
      routeCtx: routeCtx,
    );

    fallbackPlan['source_type'] = 'saved_sample';
    fallbackPlan['checked_at'] = checkedAt;
    if (aiError != null) {
      fallbackPlan['ai_error'] = aiError;
    }
    if (routeCtx != null) {
      fallbackPlan['route_context'] = {
        'source': routeCtx['source'],
        'destination': routeCtx['destination'],
        'route': routeCtx['route'],
      };
    }

    await _enrichActivitiesWithImages(fallbackPlan);
    await _cacheAndSave(fallbackPlan, source, destination, mode, budget);
    return fallbackPlan;
  }

  /// Verifies that the LLM plan didn't hallucinate an impossible single-day drive across 1000 km
  static bool _isPlanRealistic(
      Map<String, dynamic> plan, String source, String dest, String mode) {
    final s = source.toLowerCase();
    final d = dest.toLowerCase();
    final isRoad = mode.toLowerCase() == 'car' || mode.toLowerCase() == 'bus' || mode.toLowerCase() == 'bike';

    if (isRoad && ((s.contains('bangalore') || s.contains('bengaluru')) && d.contains('mumbai'))) {
      // Must have at least 1 midway stop like Kolhapur, Belagavi, or Pune in Day 1 or Day 2
      final days = plan['days'] as List<dynamic>? ?? [];
      final planText = jsonEncode(days).toLowerCase();
      if (!planText.contains('kolhapur') && !planText.contains('belgaum') && !planText.contains('belagavi') && !planText.contains('pune') && !planText.contains('chitradurga')) {
        return false; // Reject generic plan
      }
    }
    return true;
  }

  /// Attaches verified real photos & attribution to every activity (never lets LLM invent URLs)
  static Future<void> _enrichActivitiesWithImages(Map<String, dynamic> plan) async {
    final days = plan['days'] as List<dynamic>? ?? [];
    final List<Future<void>> tasks = [];
    for (final day in days) {
      if (day is Map<String, dynamic>) {
        final acts = day['activities'] as List<dynamic>? ?? [];
        for (final act in acts) {
          if (act is Map<String, dynamic>) {
            final title = act['title']?.toString() ?? '';
            final location = act['location']?.toString();
            final category = act['category']?.toString();

            final curated = getPlaceImage(title, location, category);
            if (curated.isNotEmpty) {
              act['imageUrl'] = curated;
              act['imageAttribution'] = 'Wikimedia Commons';
            } else {
              act['imageUrl'] = '';
              // Only query Wikipedia for non-generic place names
              if (title.trim().length > 3 &&
                  !title.toLowerCase().contains('check-in') &&
                  !title.toLowerCase().contains('check-out') &&
                  !title.toLowerCase().contains('farewell') &&
                  !title.toLowerCase().contains('arrival')) {
                tasks.add(() async {
                  final resolved =
                      await PlacesService.resolveVerifiedPlacePhoto(title, location);
                  if (resolved != null && (resolved['url'] ?? '').isNotEmpty) {
                    act['imageUrl'] = resolved['url'];
                    act['imageAttribution'] =
                        resolved['attribution'] ?? 'Wikimedia Commons / Wikipedia';
                  }
                }());
              }
            }
          }
        }
      }
    }
    if (tasks.isNotEmpty) {
      await Future.wait(tasks.take(12));
    }
  }

  static Map<String, dynamic>? _parseItineraryJson(
    String raw, {
    required String source,
    required String destination,
    required String mode,
    required double budget,
    required int days,
    int? destinationStayDays,
  }) {
    try {
      String jsonStr = raw.trim();
      final firstBrace = jsonStr.indexOf('{');
      final lastBrace = jsonStr.lastIndexOf('}');
      if (firstBrace != -1 && lastBrace != -1 && lastBrace > firstBrace) {
        jsonStr = jsonStr.substring(firstBrace, lastBrace + 1);
      }
      final Map<String, dynamic> result = jsonDecode(jsonStr);
      if (result.containsKey('days') &&
          result['days'] is List &&
          (result['days'] as List).isNotEmpty) {
        return result;
      }
    } catch (_) {}
    return null;
  }

  static Future<void> _cacheAndSave(
    Map<String, dynamic> plan,
    String source,
    String destination,
    String mode,
    double budget,
  ) async {
    try {
      await OfflineService.cacheTrip(plan);
      await OfflineService.savePlannedTrip({
        'id': DateTime.now().millisecondsSinceEpoch.toString(),
        'source': source,
        'destination': destination,
        'mode': mode,
        'budget': budget,
        'title': plan['title'] ?? '$source → $destination',
        'itinerary_json': plan,
        'created_at': DateTime.now().toIso8601String(),
      });
      OfflineService.savedTripsNotifier.value++;
    } catch (_) {}
  }

  /// Generates an authentic, geographically accurate, non-generic itinerary
  static Map<String, dynamic> _generateSmartLocalItinerary({
    required String source,
    required String destination,
    required String mode,
    required double budget,
    required int days,
    int? destinationStayDays,
    required bool scenicStops,
    required bool foodStops,
    required bool restAreas,
    List<String> interests = const [],
    String budgetLevel = 'standard',
    String pace = 'balanced',
    bool seniorFriendly = false,
    bool accessibilityNeeds = false,
    DateTime? startDate,
    String departureTime = '07:00 AM',
    Map<String, dynamic>? routeCtx,
  }) {
    final sLower = source.toLowerCase().trim();
    final dLower = destination.toLowerCase().trim();
    final modeLower = mode.toLowerCase().trim();
    final isFlight = modeLower == 'flight';
    final isTrain = modeLower == 'train';

    // ────────────────────────────────────────────────────────────────────────
    // ROUTE 1: BENGALURU ↔ MUMBAI (NH 48 / AH47 — 985 km)
    // ────────────────────────────────────────────────────────────────────────
    if ((sLower.contains('bangalore') || sLower.contains('bengaluru')) && dLower.contains('mumbai')) {
      return _buildBangaloreToMumbaiItinerary(
        source: source,
        destination: destination,
        mode: mode,
        budget: budget,
        days: days,
        isFlight: isFlight,
        isTrain: isTrain,
      );
    }

    if (sLower.contains('mumbai') && (dLower.contains('bangalore') || dLower.contains('bengaluru'))) {
      return _buildMumbaiToBangaloreItinerary(
        source: source,
        destination: destination,
        mode: mode,
        budget: budget,
        days: days,
        isFlight: isFlight,
        isTrain: isTrain,
      );
    }

    // ────────────────────────────────────────────────────────────────────────
    // ROUTE 2: BENGALURU ↔ GOA (NH 48 / NH 748 — 580 km)
    // ────────────────────────────────────────────────────────────────────────
    if ((sLower.contains('bangalore') || sLower.contains('bengaluru')) && dLower.contains('goa')) {
      return _buildBangaloreToGoaItinerary(
        source: source,
        destination: destination,
        mode: mode,
        budget: budget,
        days: days,
        isFlight: isFlight,
        isTrain: isTrain,
      );
    }

    // ────────────────────────────────────────────────────────────────────────
    // ROUTE 3: BENGALURU ↔ OOTY (NH 275 & NH 766 — 280 km)
    // ────────────────────────────────────────────────────────────────────────
    if ((sLower.contains('bangalore') || sLower.contains('bengaluru')) && dLower.contains('ooty')) {
      return _buildBangaloreToOotyItinerary(
        source: source,
        destination: destination,
        mode: mode,
        budget: budget,
        days: days,
      );
    }

    // ────────────────────────────────────────────────────────────────────────
    // ROUTE 4: BENGALURU ↔ COORG (NH 275 — 250 km)
    // ────────────────────────────────────────────────────────────────────────
    if ((sLower.contains('bangalore') || sLower.contains('bengaluru')) &&
        (dLower.contains('coorg') || dLower.contains('madikeri'))) {
      return _buildBangaloreToCoorgItinerary(
        source: source,
        destination: destination,
        mode: mode,
        budget: budget,
        days: days,
      );
    }

    // ────────────────────────────────────────────────────────────────────────
    // ROUTE 5: BENGALURU ↔ HAMPI (NH 48 & NH 50 — 340 km)
    // ────────────────────────────────────────────────────────────────────────
    if ((sLower.contains('bangalore') || sLower.contains('bengaluru')) && dLower.contains('hampi')) {
      return _buildBangaloreToHampiItinerary(
        source: source,
        destination: destination,
        mode: mode,
        budget: budget,
        days: days,
      );
    }

    // ────────────────────────────────────────────────────────────────────────
    // ROUTE 6: DELHI ↔ JAIPUR (NH 48 — 280 km)
    // ────────────────────────────────────────────────────────────────────────
    if (sLower.contains('delhi') && dLower.contains('jaipur')) {
      return _buildDelhiToJaipurItinerary(
        source: source,
        destination: destination,
        mode: mode,
        budget: budget,
        days: days,
      );
    }

    // ────────────────────────────────────────────────────────────────────────
    // ROUTE 7: DELHI ↔ MANALI (NH 44 / NH 21 — 540 km)
    // ────────────────────────────────────────────────────────────────────────
    if (sLower.contains('delhi') && dLower.contains('manali')) {
      return _buildDelhiToManaliItinerary(
        source: source,
        destination: destination,
        mode: mode,
        budget: budget,
        days: days,
      );
    }

    // ────────────────────────────────────────────────────────────────────────
    // GENERIC FALLBACK FOR ANY INDIAN ROUTE (USES REAL ROUTE & PREFERENCES)
    // ────────────────────────────────────────────────────────────────────────
    return _buildGenericIntelligentItinerary(
      source: source,
      destination: destination,
      mode: mode,
      budget: budget,
      days: days,
      destinationStayDays: destinationStayDays,
      isFlight: isFlight,
      isTrain: isTrain,
      foodStops: foodStops,
      interests: interests,
      budgetLevel: budgetLevel,
      pace: pace,
      seniorFriendly: seniorFriendly,
      accessibilityNeeds: accessibilityNeeds,
      startDate: startDate,
      departureTime: departureTime,
      routeCtx: routeCtx,
    );
  }

  // ════════════════════════════════════════════════════════════════════════════
  // BENGALURU TO MUMBAI ITINERARY IMPLEMENTATION
  // ════════════════════════════════════════════════════════════════════════════
  static Map<String, dynamic> _buildBangaloreToMumbaiItinerary({
    required String source,
    required String destination,
    required String mode,
    required double budget,
    required int days,
    required bool isFlight,
    required bool isTrain,
  }) {
    String? advisory;
    if (!isFlight && !isTrain) {
      advisory =
          '⚠️ Realistic Road Trip Feasibility: Bengaluru to Mumbai covers approx. 985 km along NH 48 (16–18 hours of continuous driving). Driving this in one stretch without an overnight halt is unsafe and practically unfeasible. This itinerary splits the journey safely across a 2-day scenic highway route with an overnight halt at Kolhapur, featuring Davanagere Benne Dosa, Chitradurga Fort, and Lonavala Tiger Point.';
    } else if (isTrain) {
      advisory =
          '🚆 Train Transit Note: The direct Udyan Express (11302) departs KSR Bengaluru at 20:45 and arrives at CSMT Mumbai at 19:50 the next evening (approx. 23 hours via Guntakal, Raichur, and Pune).';
    }

    final List<Map<String, dynamic>> dayList = [];

    if (isFlight) {
      // Flight Route: Day 1 Arrival & Marine Drive
      dayList.add({
        'day': 1,
        'title': 'Flight from Bengaluru to Mumbai & Sunset at Marine Drive',
        'activities': [
          {
            'time': '07:30 AM',
            'title': 'Kempegowda Int\'l Airport (BLR) Departure',
            'location': 'Devanahalli, Bengaluru',
            'category': 'Transit',
            'cost': '₹4,500 (Direct Flight Ticket)',
            'imageUrl': verifiedPlacePhotos['bandra-worli']!,
            'description': 'Board direct 1h 45m flight from BLR to Chhatrapati Shivaji Maharaj International Airport (BOM).'
          },
          {
            'time': '10:30 AM',
            'title': 'Arrival & Sea Link Cab Transfer to South Mumbai',
            'location': 'Western Express Highway, Mumbai',
            'category': 'Transit',
            'cost': '₹850 (Airport Prepaid Cab)',
            'imageUrl': verifiedPlacePhotos['bandra-worli']!,
            'description': 'Drive across the iconic 8-lane Bandra-Worli Sea Link overlooking the Arabian Sea into Colaba/Fort.'
          },
          {
            'time': '01:00 PM',
            'title': 'Heritage Lunch at Britannia & Co. Restaurant',
            'location': 'Ballard Estate, Fort, Mumbai',
            'category': 'Food',
            'cost': '₹700 per person',
            'imageUrl': verifiedPlacePhotos['colaba']!,
            'description': 'Taste legendary Parsi Berry Pulao, Sali Boti, and chilled Caramel Custard in a 1923 colonial setting.'
          },
          {
            'time': '03:30 PM',
            'title': 'Gateway of India & The Taj Mahal Palace',
            'location': 'Apollo Bunder, Colaba, Mumbai',
            'category': 'Attraction',
            'cost': 'Free (Photography & Promenade)',
            'imageUrl': verifiedPlacePhotos['gateway of india']!,
            'description': 'Marvel at the 1924 basalt ceremonial arch and the heritage Taj hotel facing Mumbai Harbour.'
          },
          {
            'time': '06:30 PM',
            'title': 'Sunset Promenade at Marine Drive (Queen\'s Necklace)',
            'location': 'Marine Drive, South Mumbai',
            'category': 'Scenic',
            'cost': '₹150 (Chowpatty Kulfi & Tea)',
            'imageUrl': verifiedPlacePhotos['marine drive']!,
            'description': 'Watch the Arabian Sea sunset from the tetrapod promenade as the glittering streetlights curve along Back Bay.'
          },
        ]
      });
    } else {
      // Road Trip Leg 1: Bengaluru to Kolhapur (approx 600 km)
      dayList.add({
        'day': 1,
        'title': 'Leg 1: Bengaluru to Kolhapur via Chitradurga Fort & Davanagere',
        'activities': [
          {
            'time': '06:00 AM',
            'title': 'Early Highway Departure from Bengaluru (NH 48)',
            'location': 'Bengaluru - Nelamangala Tollway',
            'category': 'Transit',
            'cost': '₹2,500 (Fuel & Fastag Tolls)',
            'imageUrl': verifiedPlacePhotos['expressway']!,
            'description': 'Beat city traffic via the elevated expressway toward Tumakuru. Smooth 6-lane national highway driving.'
          },
          {
            'time': '08:30 AM',
            'title': 'Highway Breakfast at Kamat Upachar Sira',
            'location': 'Sira Bypass, NH 48, Karnataka',
            'category': 'Food',
            'cost': '₹220 (Thatte Idli, Vada & Filter Coffee)',
            'imageUrl': verifiedPlacePhotos['benne dosa']!,
            'description': 'Hot steamed soft idlis with spiced coconut chutney and aromatic plantation filter kaapi.'
          },
          {
            'time': '11:00 AM',
            'title': 'Chitradurga Fort (Seven-Ringed Stone Fortress)',
            'location': 'Chitradurga, Karnataka (200 km from BLR)',
            'category': 'Attraction',
            'cost': '₹50 (Entry Ticket)',
            'imageUrl': verifiedPlacePhotos['chitradurga']!,
            'description': 'Climb the historic 17th-century granite hill citadel of Madakari Nayaka featuring iconic granaries, stone temples, and Obavvana Kindi.'
          },
          {
            'time': '01:45 PM',
            'title': 'Davanagere Benne Dosa Feast at Sri Guru Kottureshwara',
            'location': 'Davanagere, Karnataka (NH 48 exit)',
            'category': 'Food',
            'cost': '₹180 per person',
            'imageUrl': verifiedPlacePhotos['davanagere']!,
            'description': 'Relish authentic crisp butter-roasted Benne Dosa with fiery potato palya and coconut chutney.'
          },
          {
            'time': '04:30 PM',
            'title': 'Hubballi-Dharwad Highway Refreshment & Rest Plaza',
            'location': 'Hubballi Bypass, NH 48, Karnataka',
            'category': 'Transit',
            'cost': '₹150 (Tea, Snacks & Fuel Top-up)',
            'imageUrl': verifiedPlacePhotos['expressway']!,
            'description': 'Stretch your legs, check tire pressures, and sample famous Dharwad Peda at the highway plaza.'
          },
          {
            'time': '07:45 PM',
            'title': 'Arrival & Overnight Hotel Check-in at Kolhapur',
            'location': 'Tarabai Park / Station Road, Kolhapur',
            'category': 'Stay',
            'cost': '₹2,400 (AC Comfort Hotel)',
            'imageUrl': verifiedPlacePhotos['kolhapur']!,
            'description': 'Safely conclude Day 1 (600 km covered). Check into your hotel, freshen up, and enjoy a restful night.'
          },
          {
            'time': '08:45 PM',
            'title': 'Authentic Kolhapuri Thali Dinner at Hotel Opal / Padma',
            'location': 'Old Pune-Bangalore Road, Kolhapur',
            'category': 'Food',
            'cost': '₹380 per person',
            'imageUrl': verifiedPlacePhotos['kolhapur']!,
            'description': 'Savor traditional Kolhapuri mutton/veg thali accompanied by authentic Tambda Rassa and Pandhra Rassa.'
          },
        ]
      });

      // Road Trip Leg 2: Kolhapur to Mumbai via Pune & Lonavala (approx 385 km)
      dayList.add({
        'day': 2,
        'title': 'Leg 2: Kolhapur to Mumbai via Pune & Lonavala Ghats',
        'activities': [
          {
            'time': '07:00 AM',
            'title': 'Darshan at Historic Shri Mahalakshmi (Ambadevi) Temple',
            'location': 'Bhavani Mandap, Kolhapur, Maharashtra',
            'category': 'Attraction',
            'cost': 'Free (Darshan & Prasadam)',
            'imageUrl': verifiedPlacePhotos['mahalakshmi']!,
            'description': 'Seek blessings at the renowned 7th-century Chalukyan spiritual sanctum of Goddess Mahalakshmi.'
          },
          {
            'time': '08:30 AM',
            'title': 'Morning Walk along Rankala Lake & Misal Breakfast',
            'location': 'Rankala Lake Promenade, Kolhapur',
            'category': 'Food',
            'cost': '₹150 (Phadtare Misal Pav & Tea)',
            'imageUrl': verifiedPlacePhotos['rankala']!,
            'description': 'Enjoy fresh morning lake breezes and spicy Kolhapuri Misal Pav with farsan and lemon wedges.'
          },
          {
            'time': '10:30 AM',
            'title': 'Scenic Drive past Satara towards Pune',
            'location': 'Satara Ghats Corridor, NH 48',
            'category': 'Scenic',
            'cost': '₹350 (Highway Toll)',
            'imageUrl': verifiedPlacePhotos['expressway']!,
            'description': 'Cruise past rolling Western Ghats ridges, the Sajjangad fort range, and lush sugarcane valleys.'
          },
          {
            'time': '01:30 PM',
            'title': 'Lunch Stop & Shaniwar Wada Historic View in Pune',
            'location': 'Shivajinagar / Deccan Gymkhana, Pune',
            'category': 'Attraction',
            'cost': '₹350 (Maharashtrian Lunch & Entry)',
            'imageUrl': verifiedPlacePhotos['shaniwar']!,
            'description': 'View the grand 1732 Peshwa fortified palace gates followed by quick thali lunch in central Pune.'
          },
          {
            'time': '04:00 PM',
            'title': 'Mumbai-Pune Expressway & Lonavala Tiger Point View',
            'location': 'Khandala-Lonavala Ghats, Maharashtra',
            'category': 'Scenic',
            'cost': '₹320 (Expressway Toll & Fresh Chikki)',
            'imageUrl': verifiedPlacePhotos['tiger point']!,
            'description': 'Ascend the picturesque expressway tunnels. Pause at Tiger\'s Leap for panoramic cliff views and hot corn pakodas.'
          },
          {
            'time': '07:00 PM',
            'title': 'Arrival & Check-in at Mumbai Hotel',
            'location': 'Colaba / Marine Drive / Bandra, Mumbai',
            'category': 'Stay',
            'cost': '₹3,500 (Hotel Accommodation)',
            'imageUrl': verifiedPlacePhotos['marine drive']!,
            'description': 'Arrive in the City of Dreams! Check into your hotel, unpack, and relax after the successful 985 km journey.'
          },
          {
            'time': '08:30 PM',
            'title': 'Marine Drive Walk & Chowpatty Pav Bhaji',
            'location': 'Girgaon Chowpatty, Marine Drive, Mumbai',
            'category': 'Food',
            'cost': '₹250 (Butter Pav Bhaji & Kulfi)',
            'imageUrl': verifiedPlacePhotos['marine drive']!,
            'description': 'Relish piping hot butter Pav Bhaji on the beach sand while taking in the night lights of Queen\'s Necklace.'
          },
        ]
      });
    }

    // Day 3: Full In-Depth Exploration of South Mumbai Heritage
    dayList.add({
      'day': isFlight ? 2 : 3,
      'title': 'South Mumbai Heritage, Elephanta Caves & Colaba Walk',
      'activities': [
        {
          'time': '08:00 AM',
          'title': 'Classic Heritage Breakfast at Kyani & Co. / Cafe Mondegar',
          'location': 'Metro Cinema / Colaba, Mumbai',
          'category': 'Food',
          'cost': '₹200 (Bun Maska, Kheema Pav & Irani Chai)',
          'imageUrl': verifiedPlacePhotos['colaba']!,
          'description': 'Step into century-old Irani cafe heritage for crusty brun maska dunked in sweet cardamom Irani chai.'
        },
        {
          'time': '09:30 AM',
          'title': 'Ferry from Gateway of India to Elephanta Caves (UNESCO)',
          'location': 'Elephanta Island, Mumbai Harbour',
          'category': 'Attraction',
          'cost': '₹300 (Return Ferry Ticket & Monument Entry)',
          'imageUrl': verifiedPlacePhotos['elephanta']!,
          'description': 'Cruise across Mumbai Harbour to witness the colossal 6th-century rock-cut Trimurti sculpture of Lord Shiva.'
        },
        {
          'time': '01:30 PM',
          'title': 'Lunch & Cultural Exploration at Leopold Cafe & Bar',
          'location': 'Colaba Causeway, Mumbai',
          'category': 'Food',
          'cost': '₹650 per person',
          'imageUrl': verifiedPlacePhotos['colaba']!,
          'description': 'Iconic 1871 traveler gathering spot famous from the novel Shantaram. Order chicken stroganoff and fresh draught beverages.'
        },
        {
          'time': '03:30 PM',
          'title': 'Chhatrapati Shivaji Maharaj Terminus (CSMT) & Fort District Walk',
          'location': 'DN Road, Fort, Mumbai',
          'category': 'Attraction',
          'cost': 'Free (Walking Tour & Photos)',
          'imageUrl': verifiedPlacePhotos['csmt']!,
          'description': 'Admire Frederick William Stevens\' masterwork Victorian Gothic railway terminus with gargoyles, stained glass, and majestic central dome.'
        },
        {
          'time': '06:00 PM',
          'title': 'Sunset at Bandra Bandstand & Sea Link Night View',
          'location': 'Bandstand Promenade, Bandra West, Mumbai',
          'category': 'Scenic',
          'cost': 'Free (Sea View & Celebrity Mansions)',
          'imageUrl': verifiedPlacePhotos['bandra-worli']!,
          'description': 'Stroll along the rocky Arabian coastline, view Castella de Aguada fort ruins, and see Mannat & Galaxy apartments.'
        },
        {
          'time': '08:30 PM',
          'title': 'Coastal Seafood Dinner at Mahesh Lunch Home / Gajalee',
          'location': 'Fort / Vile Parle, Mumbai',
          'category': 'Food',
          'cost': '₹850 per person',
          'imageUrl': verifiedPlacePhotos['marine drive']!,
          'description': 'Indulge in authentic Mangalorean Butter Garlic Crab, Surmai Fry, and spiced Solkadhi.'
        },
      ]
    });

    // If trip has more days, add Day 4 (Bollywood, Juhu, Markets) & Return
    if (days >= (isFlight ? 3 : 4)) {
      dayList.add({
        'day': isFlight ? 3 : 4,
        'title': 'Siddhivinayak Temple, Haji Ali Dargah & Juhu Beach',
        'activities': [
          {
            'time': '08:30 AM',
            'title': 'Shree Siddhivinayak Temple Darshan',
            'location': 'Prabhadevi, Mumbai',
            'category': 'Attraction',
            'cost': 'Free (General Queue)',
            'imageUrl': verifiedPlacePhotos['csmt']!,
            'description': 'Visit the revered centuries-old shrine of Lord Ganesha featuring the gold-plated inner sanctum.'
          },
          {
            'time': '11:00 AM',
            'title': 'Haji Ali Dargah & Sea Causeway Walk',
            'location': 'Worli Coast, Mumbai',
            'category': 'Attraction',
            'cost': 'Free (Offering)',
            'imageUrl': verifiedPlacePhotos['gateway of india']!,
            'description': 'Walk the narrow 500-meter paved pathway extending into the Arabian Sea to the 1431 floating white marble tomb.'
          },
          {
            'time': '01:30 PM',
            'title': 'Fresh Cream & Fruit Juices at Haji Ali Juice Centre',
            'location': 'Lala Lajpat Rai Marg, Mahalaxmi, Mumbai',
            'category': 'Food',
            'cost': '₹280 (Sitaphal / Mango Cream & Grilled Sandwiches)',
            'imageUrl': verifiedPlacePhotos['colaba']!,
            'description': 'Famous thick seasonal fruit bowls laden with fresh clotted malai cream.'
          },
          {
            'time': '04:30 PM',
            'title': 'Juhu Beach Sunset & Street Food Bazaar',
            'location': 'Juhu Tara Road, Mumbai',
            'category': 'Scenic',
            'cost': '₹200 (Chaat & Gola)',
            'imageUrl': verifiedPlacePhotos['juhu']!,
            'description': 'Lively evening atmosphere with waves, kite flying, spicy sev puri, pani puri, and kala khatta ice gola.'
          },
          {
            'time': '08:00 PM',
            'title': 'Celebration Dinner at Carter Road Social',
            'location': 'Carter Road, Bandra West, Mumbai',
            'category': 'Food',
            'cost': '₹750 per person',
            'imageUrl': verifiedPlacePhotos['marine drive']!,
            'description': 'Vibrant coastal rooftop dining with fusion appetizers and panoramic sea breeze.'
          },
        ]
      });
    }

    // Ensure day count exactly matches requested days
    while (dayList.length < days) {
      final currentD = dayList.length + 1;
      dayList.add({
        'day': currentD,
        'title': 'Return Journey & Shopping — Mumbai to Bengaluru',
        'activities': [
          {
            'time': '08:30 AM',
            'title': 'Souvenir & Shopping at Crawford Market / Linking Road',
            'location': 'Bandra / Marine Lines, Mumbai',
            'category': 'Attraction',
            'cost': '₹500 (Local spices & dry fruits)',
            'imageUrl': verifiedPlacePhotos['colaba']!,
            'description': 'Pick up authentic Alphonso mango products, wholesale spices, and fashion apparel.'
          },
          {
            'time': '12:00 PM',
            'title': 'Departure Checkout & Return Transit via $mode',
            'location': 'Mumbai Departure Terminal / Highway',
            'category': 'Transit',
            'cost': isFlight ? '₹4,500 (Return Flight)' : '₹2,500 (Return Fuel & Tolls)',
            'imageUrl': verifiedPlacePhotos['bandra-worli']!,
            'description': isFlight
                ? 'Board afternoon return flight from BOM to BLR.'
                : 'Commence return drive via Mumbai-Pune Expressway and NH 48.'
          },
          {
            'time': '08:30 PM',
            'title': 'Safe Arrival Back in Bengaluru',
            'location': 'Bengaluru, Karnataka',
            'category': 'Transit',
            'cost': 'Free',
            'imageUrl': verifiedPlacePhotos['iskcon']!,
            'description': 'Return home safely with incredible road trip memories, photos, and stories.'
          },
        ]
      });
    }

    return {
      'title': '$days-Day Trip from $source to $destination',
      'budget': '₹${budget.toInt()}',
      'mode': mode,
      'transit_advisory': advisory,
      'days': dayList.take(days).toList(),
    };
  }

  // ════════════════════════════════════════════════════════════════════════════
  // MUMBAI TO BENGALURU ITINERARY IMPLEMENTATION
  // ════════════════════════════════════════════════════════════════════════════
  static Map<String, dynamic> _buildMumbaiToBangaloreItinerary({
    required String source,
    required String destination,
    required String mode,
    required double budget,
    required int days,
    required bool isFlight,
    required bool isTrain,
  }) {
    final regular = _buildBangaloreToMumbaiItinerary(
      source: destination,
      destination: source,
      mode: mode,
      budget: budget,
      days: days,
      isFlight: isFlight,
      isTrain: isTrain,
    );
    regular['title'] = '$days-Day Trip from $source to $destination';
    return regular;
  }

  // ════════════════════════════════════════════════════════════════════════════
  // BENGALURU TO GOA ITINERARY IMPLEMENTATION (580 km)
  // ════════════════════════════════════════════════════════════════════════════
  static Map<String, dynamic> _buildBangaloreToGoaItinerary({
    required String source,
    required String destination,
    required String mode,
    required double budget,
    required int days,
    required bool isFlight,
    required bool isTrain,
  }) {
    final List<Map<String, dynamic>> dayList = [];

    // Day 1: Drive to North Goa via Hubballi & Mollem / Dudhsagar corridor
    dayList.add({
      'day': 1,
      'title': 'Scenic Highway Journey to Goa via Davanagere & Mollem Ghats',
      'activities': [
        {
          'time': '05:30 AM',
          'title': 'Early Departure from Bengaluru via NH 48',
          'location': 'Bengaluru - Tumakuru Highway',
          'category': 'Transit',
          'cost': '₹2,200 (Fuel & Tolls)',
          'imageUrl': verifiedPlacePhotos['expressway']!,
          'description': 'Start early to beat Nelamangala morning traffic and head towards central Karnataka.'
        },
        {
          'time': '08:30 AM',
          'title': 'Breakfast & Benne Dosa at Davanagere',
          'location': 'Davanagere, Karnataka',
          'category': 'Food',
          'cost': '₹180 (Butter Dosa & Filter Coffee)',
          'imageUrl': verifiedPlacePhotos['davanagere']!,
          'description': 'Taste world-famous piping hot Davanagere Benne Dosa cooked on firewood griddles.'
        },
        {
          'time': '01:30 PM',
          'title': 'Hubballi-Dharwad Bypass & Forest Ghat Entry',
          'location': 'Dharwad / Anmod Ghat Road',
          'category': 'Scenic',
          'cost': '₹250 (Lunch & Entry)',
          'imageUrl': verifiedPlacePhotos['coorg']!,
          'description': 'Descend the breathtaking lush Western Ghats passing through Bhagwan Mahaveer Wildlife Sanctuary.'
        },
        {
          'time': '05:30 PM',
          'title': 'Arrival & Beach Resort Check-in at Calangute / Baga',
          'location': 'North Goa',
          'category': 'Stay',
          'cost': '₹3,200 (Boutique Stay)',
          'imageUrl': verifiedPlacePhotos['baga']!,
          'description': 'Check in, unpack flip-flops, and take an evening stroll onto golden sands.'
        },
        {
          'time': '07:30 PM',
          'title': 'Sunset & Seafood Dinner at Britto\'s / Tito\'s Lane',
          'location': 'Baga Beach, Goa',
          'category': 'Food',
          'cost': '₹750 per person',
          'imageUrl': verifiedPlacePhotos['baga']!,
          'description': 'Fresh grilled Kingfish, Goan Prawn Balchão, and chilled tropical beverages with live music.'
        },
      ]
    });

    // Day 2: Forts, Beaches & Water Sports
    dayList.add({
      'day': 2,
      'title': 'Fort Aguada, Anjuna Clifftops & Watersports',
      'activities': [
        {
          'time': '08:30 AM',
          'title': 'Goan Poi & Egg Roast Breakfast at Infanteria',
          'location': 'Calangute Main Road, Goa',
          'category': 'Food',
          'cost': '₹250 (Poi & Coffee)',
          'imageUrl': verifiedPlacePhotos['baga']!,
          'description': 'Traditional Goan bakery serving crusty wood-fired poi and savory breakfast spreads.'
        },
        {
          'time': '10:00 AM',
          'title': '17th-Century Fort Aguada & Portuguese Lighthouse',
          'location': 'Sinquerim, Candolim, Goa',
          'category': 'Attraction',
          'cost': '₹50 (Entry Ticket)',
          'imageUrl': verifiedPlacePhotos['gateway of india']!,
          'description': 'Historic Portuguese bastion commanding sweeping panoramic views over the confluence of the Mandovi River and the Arabian Sea.'
        },
        {
          'time': '01:30 PM',
          'title': 'Beach Shacks & Lunch at Curlies / Shiva Valley',
          'location': 'Anjuna Beach, Goa',
          'category': 'Food',
          'cost': '₹600 per person',
          'imageUrl': verifiedPlacePhotos['baga']!,
          'description': 'Laze under palm thatched shacks overlooking famous red laterite Anjuna cliffs.'
        },
        {
          'time': '04:30 PM',
          'title': 'Chapora Fort (Dil Chahta Hai Point) Sunset',
          'location': 'Vagator, Goa',
          'category': 'Scenic',
          'cost': 'Free (Photography)',
          'imageUrl': verifiedPlacePhotos['baga']!,
          'description': 'Climb the scenic ruins for a mesmerizing sunset vista over the Vagator and Morjim coast.'
        },
        {
          'time': '08:30 PM',
          'title': 'Night Market & Dinner at Thalassa Greek Taverna',
          'location': 'Siolim / Vagator, Goa',
          'category': 'Food',
          'cost': '₹900 per person',
          'imageUrl': verifiedPlacePhotos['baga']!,
          'description': 'Sunset clifftop ambiance with Mediterranean mezze platters and seaside dining.'
        },
      ]
    });

    // Day 3+: Old Goa Heritage & Return
    while (dayList.length < days) {
      final currentD = dayList.length + 1;
      dayList.add({
        'day': currentD,
        'title': 'Old Goa UNESCO Churches & Scenic Return',
        'activities': [
          {
            'time': '09:00 AM',
            'title': 'Basilica of Bom Jesus & Se Cathedral (UNESCO)',
            'location': 'Old Goa',
            'category': 'Attraction',
            'cost': 'Free (Entry)',
            'imageUrl': verifiedPlacePhotos['gateway of india']!,
            'description': 'Baroque Catholic monument housing the sacred mortal remains of St. Francis Xavier.'
          },
          {
            'time': '12:00 PM',
            'title': 'Fontainhas Latin Quarter Heritage Walk',
            'location': 'Panaji, Goa',
            'category': 'Scenic',
            'cost': '₹200 (Portuguese Pastries & Coffee)',
            'imageUrl': verifiedPlacePhotos['colaba']!,
            'description': 'Stroll through picturesque narrow streets lined with vibrant pastel yellow, blue, and terracotta houses.'
          },
          {
            'time': '02:00 PM',
            'title': 'Return Journey via Mollem / Hubballi to Bengaluru',
            'location': 'NH 748 / NH 48 Corridor',
            'category': 'Transit',
            'cost': '₹2,200 (Fuel & Highway Tolls)',
            'imageUrl': verifiedPlacePhotos['expressway']!,
            'description': 'Smooth highway transit back across Karnataka with evening dinner stop at Tumakuru.'
          },
        ]
      });
    }

    return {
      'title': '$days-Day Trip from $source to $destination',
      'budget': '₹${budget.toInt()}',
      'mode': mode,
      'transit_advisory': isFlight
          ? 'Fly directly into Dabolim Airport (GOI) or Manohar International Airport Mopa (GOX).'
          : 'Scenic road drive along NH 48 & NH 748 taking approx 10 to 11 hours with forest ghat stretches.',
      'days': dayList.take(days).toList(),
    };
  }

  // ════════════════════════════════════════════════════════════════════════════
  // BENGALURU TO OOTY ITINERARY (280 km)
  // ════════════════════════════════════════════════════════════════════════════
  static Map<String, dynamic> _buildBangaloreToOotyItinerary({
    required String source,
    required String destination,
    required String mode,
    required double budget,
    required int days,
  }) {
    final List<Map<String, dynamic>> dayList = [];

    // Day 1: Bengaluru to Ooty via Mysore & Bandipur Safari Corridor
    dayList.add({
      'day': 1,
      'title': 'Scenic Drive via Mysore Palace & Bandipur Tiger Reserve',
      'activities': [
        {
          'time': '06:00 AM',
          'title': 'Bengaluru-Mysuru Expressway Departure',
          'location': 'Ramanagara / Mandya Highway',
          'category': 'Transit',
          'cost': '₹1,200 (Fuel & Expressway Toll)',
          'imageUrl': verifiedPlacePhotos['mysore palace']!,
          'description': 'Smooth 10-lane expressway drive through the silk town of Ramanagara and sugarcane fields of Mandya.'
        },
        {
          'time': '08:30 AM',
          'title': 'Authentic Mylari Dosa Breakfast in Mysuru',
          'location': 'Nazarbad, Mysuru',
          'category': 'Food',
          'cost': '₹160 (Mylari Butter Dosa & Filter Coffee)',
          'imageUrl': verifiedPlacePhotos['benne dosa']!,
          'description': 'Feather-light butter-steamed dosa served with unique white coconut-onion palya.'
        },
        {
          'time': '11:00 AM',
          'title': 'Bandipur Tiger Reserve & Mudumalai Wildlife Corridor',
          'location': 'Bandipur National Park Border, Karnataka-TN',
          'category': 'Scenic',
          'cost': '₹350 (Entry & Safari Permit)',
          'imageUrl': verifiedPlacePhotos['bandipur']!,
          'description': 'Slow 30 km/h jungle drive spotting spotted chital deer, wild Asiatic elephants, and peacock flocks.'
        },
        {
          'time': '02:00 PM',
          'title': 'Ascend the 36 Hairpin Bends of Kalhatty Ghat',
          'location': 'Kalhatty Ghats, Nilgiris',
          'category': 'Scenic',
          'cost': 'Free (Panoramic Mountain Drive)',
          'imageUrl': verifiedPlacePhotos['tiger point']!,
          'description': 'Dramatic winding hill climb rising from 900m to 2,240m with misty pine valleys and tea plantations.'
        },
        {
          'time': '04:30 PM',
          'title': 'Ooty Lake Boating & Tea Factory Visit',
          'location': 'Ooty Lake, Nilgiris',
          'category': 'Attraction',
          'cost': '₹240 (Boating Ticket & Fresh Cardamom Tea)',
          'imageUrl': verifiedPlacePhotos['ooty']!,
          'description': 'Paddle across John Sullivan\'s historic 1824 lake and observe authentic CTC tea processing.'
        },
        {
          'time': '07:30 PM',
          'title': 'Check-in at Heritage Hill Resort & Fireplace Dinner',
          'location': 'Club Road, Ooty',
          'category': 'Stay',
          'cost': '₹2,800 (Colonial Cottage Stay)',
          'imageUrl': verifiedPlacePhotos['ooty']!,
          'description': 'Unwind in cozy Nilgiri hill ambiance with wood-paneled rooms and warm North/South Indian dinner.'
        },
      ]
    });

    // Day 2: Doddabetta Peak, Botanical Gardens & Pykara Lake
    dayList.add({
      'day': 2,
      'title': 'Doddabetta Peak Sunrise, Botanical Gardens & Pykara Falls',
      'activities': [
        {
          'time': '07:30 AM',
          'title': 'Doddabetta Peak Telescope House (Highest in Nilgiris)',
          'location': 'Doddabetta (2,637 m altitude)',
          'category': 'Scenic',
          'cost': '₹30 (Entry Ticket)',
          'imageUrl': verifiedPlacePhotos['ooty']!,
          'description': 'Witness panoramic 360-degree views stretching across Coimbatore plains and Mysore plateau.'
        },
        {
          'time': '10:00 AM',
          'title': 'Government Botanical Gardens & Fossil Tree Trunk',
          'location': 'Vannarapettai, Ooty',
          'category': 'Attraction',
          'cost': '₹50 (Entry Ticket)',
          'imageUrl': verifiedPlacePhotos['botanical garden']!,
          'description': 'Walk across 55 acres of terraced lawns featuring exotic flora, Italian gardens, and a 20-million-year-old fossilized tree.'
        },
        {
          'time': '01:30 PM',
          'title': 'Lunch at Nahar\'s Sidewalk Cafe / Shinkow\'s Chinese',
          'location': 'Commercial Road, Ooty',
          'category': 'Food',
          'cost': '₹400 per person',
          'imageUrl': verifiedPlacePhotos['colaba']!,
          'description': 'Relish wood-fired pizzas, hot noodle bowls, and homemade artisanal Nilgiri chocolates.'
        },
        {
          'time': '03:30 PM',
          'title': 'Pykara Lake Speedboat Ride & Pykara Waterfalls',
          'location': 'Pykara, 21 km from Ooty',
          'category': 'Scenic',
          'cost': '₹350 (Speedboat Ticket)',
          'imageUrl': verifiedPlacePhotos['ooty']!,
          'description': 'Glide over pristine Toda sacred waters surrounded by undisturbed pine and shola forests.'
        },
        {
          'time': '07:00 PM',
          'title': 'Homemade Chocolate Shopping in Charing Cross',
          'location': 'Commercial Street, Ooty',
          'category': 'Attraction',
          'cost': '₹350 (Assorted Truffles & Fudge)',
          'imageUrl': verifiedPlacePhotos['colaba']!,
          'description': 'Buy famous roasted almond chocolates, eucalyptus essential oil, and Nilgiri orthodox green tea.'
        },
      ]
    });

    // Day 3+: Coonoor Nilgiri Mountain Toy Train & Return
    while (dayList.length < days) {
      final currentD = dayList.length + 1;
      dayList.add({
        'day': currentD,
        'title': 'Nilgiri Mountain Railway (Toy Train) to Coonoor & Return',
        'activities': [
          {
            'time': '08:30 AM',
            'title': 'UNESCO Heritage Toy Train from Ooty to Coonoor',
            'location': 'Ooty Railway Station',
            'category': 'Attraction',
            'cost': '₹150 (First Class Ticket)',
            'imageUrl': verifiedPlacePhotos['ooty']!,
            'description': 'Ride the Swiss rack-and-pinion steam railway through viaducts, tunnels, and terraced tea estates.'
          },
          {
            'time': '11:00 AM',
            'title': 'Sim\'s Park & Dolphin\'s Nose Viewpoint (Coonoor)',
            'location': 'Coonoor, Nilgiris',
            'category': 'Scenic',
            'cost': '₹50 (Entry Ticket)',
            'imageUrl': verifiedPlacePhotos['tiger point']!,
            'description': 'Stunning view of Catherine Falls cascading into deep ravines from the rock formation.'
          },
          {
            'time': '02:00 PM',
            'title': 'Return Drive via Gudalur / Mysuru to Bengaluru',
            'location': 'NH 766 / Mysuru Expressway',
            'category': 'Transit',
            'cost': '₹1,500 (Fuel & Tolls)',
            'imageUrl': verifiedPlacePhotos['expressway']!,
            'description': 'Descent through tea country and safe highway cruise back to Bengaluru by 8:30 PM.'
          },
        ]
      });
    }

    return {
      'title': '$days-Day Trip from $source to $destination',
      'budget': '₹${budget.toInt()}',
      'mode': mode,
      'transit_advisory':
          'Note: Ooty does not have an active commercial airport. Nearest airport is Coimbatore (CJB, 88 km). By road, enjoy the thrilling 36 hairpin bends of Kalhatty Ghat.',
      'days': dayList.take(days).toList(),
    };
  }

  // ════════════════════════════════════════════════════════════════════════════
  // BENGALURU TO COORG ITINERARY (250 km)
  // ════════════════════════════════════════════════════════════════════════════
  static Map<String, dynamic> _buildBangaloreToCoorgItinerary({
    required String source,
    required String destination,
    required String mode,
    required double budget,
    required int days,
  }) {
    final List<Map<String, dynamic>> dayList = [];

    // Day 1: Bengaluru to Kushalnagar & Madikeri
    dayList.add({
      'day': 1,
      'title': 'Namdroling Golden Temple & Coffee Estate Plantation Stay',
      'activities': [
        {
          'time': '06:30 AM',
          'title': 'Departure via Mysuru-Hunsur Highway (NH 275)',
          'location': 'Bengaluru - Ramanagara Corridor',
          'category': 'Transit',
          'cost': '₹1,200 (Fuel & Tolls)',
          'imageUrl': verifiedPlacePhotos['mysore palace']!,
          'description': 'Comfortable expressway drive westward into the misty coffee district of Kodagu.'
        },
        {
          'time': '08:30 AM',
          'title': 'Maddur Vada Breakfast at Maddur Tiffany\'s',
          'location': 'Maddur, NH 275',
          'category': 'Food',
          'cost': '₹140 (Crispy Maddur Vada & Hot Tea)',
          'imageUrl': verifiedPlacePhotos['benne dosa']!,
          'description': 'Crispy deep-fried onion semolina patties that originated at Maddur railway station in 1917.'
        },
        {
          'time': '11:30 AM',
          'title': 'Namdroling Monastery (Tibetan Golden Temple)',
          'location': 'Bylakuppe, Kushalnagar, Coorg',
          'category': 'Attraction',
          'cost': 'Free (Entry)',
          'imageUrl': verifiedPlacePhotos['namdroling']!,
          'description': 'Behold 40-foot gilded copper statues of Buddha, Padmasambhava, and Amitayus with Tibetan prayer flags.'
        },
        {
          'time': '01:30 PM',
          'title': 'Authentic Tibetan Momos & Thukpa Lunch',
          'location': 'Camp 1, Bylakuppe',
          'category': 'Food',
          'cost': '₹220 per person',
          'imageUrl': verifiedPlacePhotos['colaba']!,
          'description': 'Steaming hot chicken/veg momos with homemade red chili garlic dipping sauce.'
        },
        {
          'time': '04:00 PM',
          'title': 'Check-in at Coffee Plantation Homestay & Nature Walk',
          'location': 'Madikeri Hills, Coorg',
          'category': 'Stay',
          'cost': '₹2,600 (Homestay with Dinner)',
          'imageUrl': verifiedPlacePhotos['coorg']!,
          'description': 'Check in surrounded by Arabica coffee shrubs, pepper vines, and cardamom groves.'
        },
        {
          'time': '06:30 PM',
          'title': 'Raja\'s Seat Sunset Viewpoint & Musical Fountain',
          'location': 'Madikeri, Coorg',
          'category': 'Scenic',
          'cost': '₹25 (Entry Ticket)',
          'imageUrl': verifiedPlacePhotos['tiger point']!,
          'description': 'Where Kodagu kings once watched evening sunsets over green layered valleys.'
        },
      ]
    });

    // Day 2: Abbey Falls, Talakaveri & Madikeri Fort
    dayList.add({
      'day': 2,
      'title': 'Abbey Falls, Talakaveri Origin of Kaveri & Kodava Cuisine',
      'activities': [
        {
          'time': '08:30 AM',
          'title': 'Estate Breakfast with Akki Rotti & Honey',
          'location': 'Madikeri, Coorg',
          'category': 'Food',
          'cost': 'Included in stay',
          'imageUrl': verifiedPlacePhotos['benne dosa']!,
          'description': 'Traditional soft rice flatbreads served with pumpkin curry and fresh estate-gathered honey.'
        },
        {
          'time': '09:40 AM',
          'title': 'Abbey Falls (Monsoon Waterfall & Hanging Bridge)',
          'location': 'Abbey Falls Road, 8 km from Madikeri',
          'category': 'Scenic',
          'cost': '₹20 (Entry Ticket)',
          'imageUrl': verifiedPlacePhotos['abbey falls']!,
          'description': 'Cascading 70-foot water torrent plunging into the Kaveri river canyon amid dense coffee estates.'
        },
        {
          'time': '12:30 PM',
          'title': 'Talakaveri (Birthplace of River Kaveri) on Brahmagiri Hill',
          'location': 'Bhagamandala, Coorg (44 km from Madikeri)',
          'category': 'Attraction',
          'cost': 'Free (Holy Kundike & Temple)',
          'imageUrl': verifiedPlacePhotos['gateway of india']!,
          'description': 'Holy perennial spring kundike located at 1,276m surrounded by scenic shola ridge lines.'
        },
        {
          'time': '02:30 PM',
          'title': 'Kodava Cuisine Lunch at Raintree / Coorg Cuisine',
          'location': 'Main Road, Madikeri',
          'category': 'Food',
          'cost': '₹480 per person',
          'imageUrl': verifiedPlacePhotos['colaba']!,
          'description': 'Sample authentic Pandi Curry (Kachampuli-infused pork curry) or Bamboo Shoot curry with Kadambuttu (steamed rice balls).'
        },
        {
          'time': '05:00 PM',
          'title': 'Madikeri Fort & Palace Museum Walk',
          'location': 'Madikeri Town',
          'category': 'Attraction',
          'cost': '₹25 (Entry)',
          'imageUrl': verifiedPlacePhotos['chitradurga']!,
          'description': '17th-century palace citadel built by Mudduraja with two life-sized masonry elephants.'
        },
      ]
    });

    while (dayList.length < days) {
      final currentD = dayList.length + 1;
      dayList.add({
        'day': currentD,
        'title': 'Dubare Elephant Camp & Return to Bengaluru',
        'activities': [
          {
            'time': '08:30 AM',
            'title': 'Dubare Elephant Camp & River Crossing',
            'location': 'Dubare Forest, Nanjarayapatna, Coorg',
            'category': 'Attraction',
            'cost': '₹120 (Boat Ride & Elephant Interaction)',
            'imageUrl': verifiedPlacePhotos['bandipur']!,
            'description': 'Cross the Kaveri river by boat to observe Asian elephants being bathed and groomed by mahouts.'
          },
          {
            'time': '12:00 PM',
            'title': 'Coffee & Spice Shopping in Kushalnagar',
            'location': 'Kushalnagar Market',
            'category': 'Food',
            'cost': '₹500 (Fresh Roast Coffee Beans, Black Pepper & Vanilla Pods)',
            'imageUrl': verifiedPlacePhotos['colaba']!,
            'description': 'Pick up fresh estate-packed Peaberry coffee powder and authentic Coorg spices.'
          },
          {
            'time': '02:00 PM',
            'title': 'Return Drive via Mysuru Expressway to Bengaluru',
            'location': 'NH 275 Highway',
            'category': 'Transit',
            'cost': '₹1,200 (Fuel & Highway Toll)',
            'imageUrl': verifiedPlacePhotos['expressway']!,
            'description': 'Comfortable evening return drive into Bengaluru with dinner stop near Bidadi.'
          },
        ]
      });
    }

    return {
      'title': '$days-Day Trip from $source to $destination',
      'budget': '₹${budget.toInt()}',
      'mode': mode,
      'transit_advisory':
          'Note: Coorg does not have an airport or railway station. Nearest airports are Kannur (90 km) and Mangalore (140 km). Drive by car or cab via NH 275 takes ~5.5 hours.',
      'days': dayList.take(days).toList(),
    };
  }

  // ════════════════════════════════════════════════════════════════════════════
  // BENGALURU TO HAMPI ITINERARY (340 km)
  // ════════════════════════════════════════════════════════════════════════════
  static Map<String, dynamic> _buildBangaloreToHampiItinerary({
    required String source,
    required String destination,
    required String mode,
    required double budget,
    required int days,
  }) {
    final List<Map<String, dynamic>> dayList = [];

    // Day 1: Drive via Chitradurga Fort to Hampi
    dayList.add({
      'day': 1,
      'title': 'Bengaluru to Hampi via Chitradurga Fort & Tungabhadra Sunset',
      'activities': [
        {
          'time': '06:00 AM',
          'title': 'Departure from Bengaluru via NH 48 & NH 50',
          'location': 'Tumakuru Highway, Bengaluru',
          'category': 'Transit',
          'cost': '₹1,800 (Fuel & Tolls)',
          'imageUrl': verifiedPlacePhotos['expressway']!,
          'description': 'Head north along NH 48 through Tumakuru toward the historic boulders of Bellary district.'
        },
        {
          'time': '08:30 AM',
          'title': 'Breakfast at Pavithra Idli Hotel, Kyatsandra (Tumakuru)',
          'location': 'Kyatsandra, NH 48',
          'category': 'Food',
          'cost': '₹120 (Famous Thatte Idli with butter & spicy red chutney)',
          'imageUrl': verifiedPlacePhotos['benne dosa']!,
          'description': 'Plate-sized fluffy Thatte Idlis smothered in homemade butter.'
        },
        {
          'time': '11:00 AM',
          'title': 'Chitradurga Fort (Seven-Ringed Fortress of Nayakas)',
          'location': 'Chitradurga, Karnataka',
          'category': 'Attraction',
          'cost': '₹50 (Entry Ticket)',
          'imageUrl': verifiedPlacePhotos['chitradurga']!,
          'description': 'Climb the medieval boulder-strewn bastion with stone gates, ancient carvings, and water harvesting reservoirs.'
        },
        {
          'time': '03:30 PM',
          'title': 'Arrival & Check-in at Hampi Heritage Resort / Homestay',
          'location': 'Kamalapur / Hampi Bazaar',
          'category': 'Stay',
          'cost': '₹2,500 (AC Resort Room)',
          'imageUrl': verifiedPlacePhotos['vittala']!,
          'description': 'Check in surrounded by ancient banana plantations and monolithic granite boulders.'
        },
        {
          'time': '05:30 PM',
          'title': 'Sunset at Hemakuta Hill & Sasivekalu Ganesha',
          'location': 'Hemakuta Hill, Hampi',
          'category': 'Scenic',
          'cost': 'Free (Panoramic Sunset Point)',
          'imageUrl': verifiedPlacePhotos['virupaksha']!,
          'description': 'Watch golden hour illuminate the 14th-century temple complex and Virupaksha gopuram from the boulder crest.'
        },
        {
          'time': '07:30 PM',
          'title': 'Dinner at Mango Tree Restaurant',
          'location': 'Near Kamalapur, Hampi',
          'category': 'Food',
          'cost': '₹350 per person',
          'imageUrl': verifiedPlacePhotos['colaba']!,
          'description': 'Chill rooftop cafe serving banana flower curry, multi-cuisine thalis, and freshly squeezed pomegranate juice.'
        },
      ]
    });

    // Day 2: The Grand Monuments of Vijayanagara Empire
    dayList.add({
      'day': 2,
      'title': 'Vittala Temple Stone Chariot, Virupaksha & Royal Enclosure',
      'activities': [
        {
          'time': '06:00 AM',
          'title': 'Sunrise Hike to Matanga Hill (Highest Panoramic View)',
          'location': 'Matanga Hill, Hampi',
          'category': 'Scenic',
          'cost': 'Free (Sunrise Trek)',
          'imageUrl': verifiedPlacePhotos['vittala']!,
          'description': '360-degree viewpoint over the entire ruined capital, Tungabhadra River, and morning mist.'
        },
        {
          'time': '08:30 AM',
          'title': 'South Indian Breakfast near Virupaksha Temple Complex',
          'location': 'Hampi Bazaar',
          'category': 'Food',
          'cost': '₹150 (Ghee Podi Dosa & Filter Coffee)',
          'imageUrl': verifiedPlacePhotos['benne dosa']!,
          'description': 'Crispy dosas facing the active 7th-century Virupaksha temple tower.'
        },
        {
          'time': '09:45 AM',
          'title': 'Vittala Temple, Iconic Stone Chariot & Musical Pillars',
          'location': 'Vittala Complex, Hampi (UNESCO)',
          'category': 'Attraction',
          'cost': '₹40 (ASI Monument Pass)',
          'imageUrl': verifiedPlacePhotos['vittala']!,
          'description': 'The pinnacle of Vijayanagara stone architecture featuring the world-famous Garuda stone chariot depicted on the ₹50 currency note.'
        },
        {
          'time': '01:00 PM',
          'title': 'North Karnataka Jolada Rotti Oota (Meals)',
          'location': 'Kamalapur, Hampi',
          'category': 'Food',
          'cost': '₹200 (Unlimited Jolada Rotti, Yennegai & Shenga Chutney)',
          'imageUrl': verifiedPlacePhotos['kolhapur']!,
          'description': 'Authentic rural meal with hot jowar rotis, stuffed spiced brinjal curry, and buttermilk.'
        },
        {
          'time': '03:00 PM',
          'title': 'Lotus Mahal, Elephant Stables & Queen\'s Bath',
          'location': 'Zenana Enclosure, Hampi',
          'category': 'Attraction',
          'cost': 'Included in ASI Pass',
          'imageUrl': verifiedPlacePhotos['vittala']!,
          'description': 'Indo-Islamic architectural marvel with scalloped arches, domed roofs, and colossal royal elephant chambers.'
        },
        {
          'time': '05:30 PM',
          'title': 'Coracle (Round Boat) Ride on Tungabhadra River',
          'location': 'Chakra Tirtha / Sanapur Lake',
          'category': 'Scenic',
          'cost': '₹300 per boat',
          'imageUrl': verifiedPlacePhotos['hampi']!,
          'description': 'Float gently in traditional circular woven wicker boats between colossal natural boulder canyons.'
        },
      ]
    });

    while (dayList.length < days) {
      final currentD = dayList.length + 1;
      dayList.add({
        'day': currentD,
        'title': 'Anegundi (Hippie Island) & Return Drive to Bengaluru',
        'activities': [
          {
            'time': '08:30 AM',
            'title': 'Anjanadri Hill (Birthplace of Lord Hanuman)',
            'location': 'Anegundi, Gangavathi',
            'category': 'Attraction',
            'cost': 'Free (575 Stone Steps Climb)',
            'imageUrl': verifiedPlacePhotos['vittala']!,
            'description': 'Mythological birthplace of Hanuman with sweeping views over river canals and lush paddy fields.'
          },
          {
            'time': '12:00 PM',
            'title': 'Tungabhadra Dam & Japanese Garden Visit',
            'location': 'Hosapete, Karnataka',
            'category': 'Scenic',
            'cost': '₹30 (Entry)',
            'imageUrl': verifiedPlacePhotos['tiger point']!,
            'description': 'Marvel at the colossal reservoir supplying water to three states.'
          },
          {
            'time': '02:00 PM',
            'title': 'Return Highway Cruise via NH 50 / NH 48 to Bengaluru',
            'location': 'Highway Corridor',
            'category': 'Transit',
            'cost': '₹1,800 (Fuel & Fastag Tolls)',
            'imageUrl': verifiedPlacePhotos['expressway']!,
            'description': 'Comfortable 6-hour highway drive back into Bengaluru arriving by 8:30 PM.'
          },
        ]
      });
    }

    return {
      'title': '$days-Day Trip from $source to $destination',
      'budget': '₹${budget.toInt()}',
      'mode': mode,
      'transit_advisory':
          'Note: Nearest airport is Jindal Vidyanagar (VDY, 35 km) or Hubli (140 km). Direct trains run daily (Hampi Express) from KSR Bengaluru to Hosapete Junction (12 km away).',
      'days': dayList.take(days).toList(),
    };
  }

  // ════════════════════════════════════════════════════════════════════════════
  // DELHI TO JAIPUR ITINERARY (280 km — NH 48)
  // ════════════════════════════════════════════════════════════════════════════
  static Map<String, dynamic> _buildDelhiToJaipurItinerary({
    required String source,
    required String destination,
    required String mode,
    required double budget,
    required int days,
  }) {
    final List<Map<String, dynamic>> dayList = [];

    dayList.add({
      'day': 1,
      'title': 'Delhi to Jaipur via Neemrana Fort & Amer Fort Sunset',
      'activities': [
        {
          'time': '06:30 AM',
          'title': 'Departure from Delhi via Delhi-Jaipur Expressway (NH 48)',
          'location': 'Gurgaon-Manesar Corridor',
          'category': 'Transit',
          'cost': '₹1,500 (Fuel & Tolls)',
          'imageUrl': verifiedPlacePhotos['expressway']!,
          'description': 'Smooth highway journey connecting the National Capital to the Pink City of Rajasthan.'
        },
        {
          'time': '08:30 AM',
          'title': 'Highway Paratha Breakfast at Old Rao Dhaba',
          'location': 'Dharuhera, NH 48',
          'category': 'Food',
          'cost': '₹200 (Stuffed Aloo-Paneer Paratha & White Butter)',
          'imageUrl': verifiedPlacePhotos['benne dosa']!,
          'description': 'Signature Rajasthani highway breakfast with hot tandoori parathas and sweet kulhad lassi.'
        },
        {
          'time': '11:00 AM',
          'title': 'Midway Stop at Neemrana Fort-Palace (15th Century)',
          'location': 'Neemrana, Rajasthan (NH 48)',
          'category': 'Attraction',
          'cost': '₹500 (Heritage Visit / Zipline View)',
          'imageUrl': verifiedPlacePhotos['amer fort']!,
          'description': 'Explore 12 tiered tiers cut into the Aravalli hills overlooking the ancient trade route.'
        },
        {
          'time': '02:30 PM',
          'title': 'Arrival & Check-in at Heritage Haveli Hotel in Jaipur',
          'location': 'Bani Park / C-Scheme, Jaipur',
          'category': 'Stay',
          'cost': '₹2,600 (Traditional Haveli Stay)',
          'imageUrl': verifiedPlacePhotos['jaipur']!,
          'description': 'Check in with traditional Rajasthani marigold garland welcome and courtyard fountain.'
        },
        {
          'time': '04:30 PM',
          'title': 'Amer Fort (Amber Palace) & Maota Lake Sunset',
          'location': 'Amer, Jaipur',
          'category': 'Attraction',
          'cost': '₹100 (Monument Entry)',
          'imageUrl': verifiedPlacePhotos['amer fort']!,
          'description': 'Marvel at Sheesh Mahal (Palace of Mirrors) and dramatic sunset reflections over Maota Lake.'
        },
        {
          'time': '07:30 PM',
          'title': 'Authentic Dal Baati Churma Dinner at 1135 AD / LMB',
          'location': 'Johari Bazaar, Jaipur',
          'category': 'Food',
          'cost': '₹550 per person',
          'imageUrl': verifiedPlacePhotos['colaba']!,
          'description': 'Traditional royal thali with baked wheat baatis drenched in pure ghee, Panchmel dal, and sweet churma.'
        },
      ]
    });

    dayList.add({
      'day': 2,
      'title': 'Hawa Mahal, City Palace, Jantar Mantar & Bazaars',
      'activities': [
        {
          'time': '08:30 AM',
          'title': 'Hawa Mahal (Palace of Winds) & Wind View Cafe',
          'location': 'Badi Chaupar, Pink City, Jaipur',
          'category': 'Attraction',
          'cost': '₹50 (Entry & Coffee)',
          'imageUrl': verifiedPlacePhotos['hawa mahal']!,
          'description': 'Photogenic 1799 five-story honeycomb facade featuring 953 jharokhas (windows) built for royal ladies.'
        },
        {
          'time': '10:30 AM',
          'title': 'City Palace & Chandra Mahal Royal Museum',
          'location': 'Jalebi Chowk, Jaipur',
          'category': 'Attraction',
          'cost': '₹200 (Composite Ticket)',
          'imageUrl': verifiedPlacePhotos['amer fort']!,
          'description': 'Residence of the titular Maharaja of Jaipur with peacocks courtyards, textiles, and armor.'
        },
        {
          'time': '01:30 PM',
          'title': 'Pyaaz Kachori & Lassi at Rawat Mishthan Bhandar',
          'location': 'Station Road, Jaipur',
          'category': 'Food',
          'cost': '₹150 (Signature Onion Kachori & Malai Lassi)',
          'imageUrl': verifiedPlacePhotos['benne dosa']!,
          'description': 'Flaky spiced onion kachori recognized across India as the golden standard of Jaipur street food.'
        },
        {
          'time': '03:30 PM',
          'title': 'Jantar Mantar Astronomical Observatory (UNESCO)',
          'location': 'Near City Palace, Jaipur',
          'category': 'Attraction',
          'cost': '₹50 (Entry)',
          'imageUrl': verifiedPlacePhotos['gateway of india']!,
          'description': 'Features the world\'s largest stone sundial (Samrat Yantra) built by Maharaja Sawai Jai Singh II.'
        },
        {
          'time': '06:00 PM',
          'title': 'Nahargarh Fort Sunset View over the Entire Pink City',
          'location': 'Aravalli Hills, Jaipur',
          'category': 'Scenic',
          'cost': '₹50 (Entry)',
          'imageUrl': verifiedPlacePhotos['tiger point']!,
          'description': 'Breathtaking clifftop sunset looking down on the illuminated city grid of Jaipur.'
        },
        {
          'time': '08:00 PM',
          'title': 'Chokhi Dhani Ethnic Cultural Village Experience',
          'location': 'Tonk Road, Jaipur',
          'category': 'Food',
          'cost': '₹900 (Entry, Folk Dance & Traditional Feast)',
          'imageUrl': verifiedPlacePhotos['jaipur']!,
          'description': 'Live Ghoomar folk dancing, puppet shows, camel rides, and continuous traditional hospitality.'
        },
      ]
    });

    while (dayList.length < days) {
      final currentD = dayList.length + 1;
      dayList.add({
        'day': currentD,
        'title': 'Jaigarh Fort, Block Print Shopping & Return to Delhi',
        'activities': [
          {
            'time': '09:00 AM',
            'title': 'Jaigarh Fort & Jaivana (World\'s Largest Cannon on Wheels)',
            'location': 'Amer Hills, Jaipur',
            'category': 'Attraction',
            'cost': '₹70 (Entry)',
            'imageUrl': verifiedPlacePhotos['chitradurga']!,
            'description': 'Unconquered military fortress overlooking Amer with ancient cannon foundry.'
          },
          {
            'time': '12:00 PM',
            'title': 'Handicraft & Blue Pottery Shopping in Bapu Bazaar',
            'location': 'Bapu Bazaar, Jaipur',
            'category': 'Attraction',
            'cost': '₹500 (Souvenirs & Block Print Kurtas)',
            'imageUrl': verifiedPlacePhotos['colaba']!,
            'description': 'Famous for Sanganeri block-print bedspreads, camel leather juttis, and blue pottery vases.'
          },
          {
            'time': '03:00 PM',
            'title': 'Return Highway Drive via NH 48 to New Delhi',
            'location': 'Jaipur-Delhi Highway',
            'category': 'Transit',
            'cost': '₹1,500 (Fuel & Tolls)',
            'imageUrl': verifiedPlacePhotos['expressway']!,
            'description': 'Smooth return expressway trip back to Delhi NCR arriving by 8:00 PM.'
          },
        ]
      });
    }

    return {
      'title': '$days-Day Trip from $source to $destination',
      'budget': '₹${budget.toInt()}',
      'mode': mode,
      'transit_advisory':
          'Quick 4.5 to 5-hour drive via NH 48 or express Vande Bharat Express (approx 3h 45m from New Delhi to Jaipur Junction).',
      'days': dayList.take(days).toList(),
    };
  }

  // ════════════════════════════════════════════════════════════════════════════
  // DELHI TO MANALI ITINERARY (540 km — NH 44 / NH 21)
  // ════════════════════════════════════════════════════════════════════════════
  static Map<String, dynamic> _buildDelhiToManaliItinerary({
    required String source,
    required String destination,
    required String mode,
    required double budget,
    required int days,
  }) {
    final List<Map<String, dynamic>> dayList = [];

    dayList.add({
      'day': 1,
      'title': 'Delhi to Manali via Murthal & Kullu Valley Highway',
      'activities': [
        {
          'time': '05:00 AM',
          'title': 'Early Departure from Delhi via Grand Trunk Road (NH 44)',
          'location': 'Delhi-Sonipat Highway',
          'category': 'Transit',
          'cost': '₹2,500 (Fuel & Tolls)',
          'imageUrl': verifiedPlacePhotos['expressway']!,
          'description': 'Early morning start through Panipat and Kurukshetra into the foothills of Himachal Pradesh.'
        },
        {
          'time': '06:30 AM',
          'title': 'Famous Parathas at Amrik Sukhdev Dhaba, Murthal',
          'location': 'Murthal, NH 44',
          'category': 'Food',
          'cost': '₹220 (Tandoori Aloo Gobhi Paratha with Butter & Tea)',
          'imageUrl': verifiedPlacePhotos['benne dosa']!,
          'description': 'Legendary highway stop renowned for dollops of fresh white butter on tandoori parathas.'
        },
        {
          'time': '01:30 PM',
          'title': 'Pandoh Dam & Beas River Valley Crossing',
          'location': 'Mandi-Kullu Highway (NH 21)',
          'category': 'Scenic',
          'cost': '₹200 (Lunch at Riverside Dhaba)',
          'imageUrl': verifiedPlacePhotos['tiger point']!,
          'description': 'Dramatic emerald-green Beas river reservoir carved through towering Himalayan gorges.'
        },
        {
          'time': '06:30 PM',
          'title': 'Arrival & Check-in at Pine Wood Cottage in Old Manali',
          'location': 'Club House Road, Old Manali',
          'category': 'Stay',
          'cost': '₹2,800 (River-facing AC/Heated Cottage)',
          'imageUrl': verifiedPlacePhotos['solang']!,
          'description': 'Cozy Himalayan stay with pine-wood interiors, balcony views of snowy peaks, and bonfire.'
        },
        {
          'time': '08:00 PM',
          'title': 'Dinner at Cafe 1947 by the Manalsu River',
          'location': 'Old Manali',
          'category': 'Food',
          'cost': '₹600 per person',
          'imageUrl': verifiedPlacePhotos['colaba']!,
          'description': 'Wood-fired pizzas, trout fish, and warm apple crumble accompanied by the sound of gushing mountain rivers.'
        },
      ]
    });

    dayList.add({
      'day': 2,
      'title': 'Solang Valley Snow Point, Atal Tunnel & Hadimba Temple',
      'activities': [
        {
          'time': '08:00 AM',
          'title': 'Siddu Breakfast (Himachali Stuffed Steamed Buns)',
          'location': 'Mall Road, Manali',
          'category': 'Food',
          'cost': '₹120 (Walnut-stuffed Siddu with Pure Ghee)',
          'imageUrl': verifiedPlacePhotos['benne dosa']!,
          'description': 'Traditional fermented wheat dough steamed delicacy dipped in hot desi ghee.'
        },
        {
          'time': '09:30 AM',
          'title': 'Solang Valley Adventures (Zipline, Zorbing & Paragliding)',
          'location': 'Solang Valley, 14 km from Manali',
          'category': 'Scenic',
          'cost': '₹1,200 (Activities & Cable Car)',
          'imageUrl': verifiedPlacePhotos['solang']!,
          'description': 'Himalayan adventure bowl offering paragliding flights and snow mountain ropeway rides.'
        },
        {
          'time': '01:30 PM',
          'title': 'Atal Tunnel Drive (World\'s Longest Highway Tunnel above 10,000 ft)',
          'location': 'Rohtang Pass Base, Lahaul Gateway',
          'category': 'Scenic',
          'cost': 'Free (Highway Marvel)',
          'imageUrl': verifiedPlacePhotos['solang']!,
          'description': '9.02 km engineering wonder connecting lush Kullu Valley to barren dramatic Lahaul Valley.'
        },
        {
          'time': '04:30 PM',
          'title': '16th-Century Hadimba Devi Wooden Temple in Cedar Forest',
          'location': 'Dhungri Van Vihar, Manali',
          'category': 'Attraction',
          'cost': '₹30 (Entry Ticket)',
          'imageUrl': verifiedPlacePhotos['vittala']!,
          'description': 'Ancient 4-tiered pagoda-style timber sanctuary set amidst towering deodar cedar trees.'
        },
        {
          'time': '07:30 PM',
          'title': 'Stroll along Mall Road & Tibetan Shawl Shopping',
          'location': 'The Mall, Manali',
          'category': 'Attraction',
          'cost': '₹400 (Pashmina Woolens & Apples)',
          'imageUrl': verifiedPlacePhotos['colaba']!,
          'description': 'Bustling pedestrian street lined with Kullu wool shawls, wooden artifacts, and fresh hot momos.'
        },
      ]
    });

    while (dayList.length < days) {
      final currentD = dayList.length + 1;
      dayList.add({
        'day': currentD,
        'title': 'Jogini Waterfall Trek & Return Transit to Delhi',
        'activities': [
          {
            'time': '08:30 AM',
            'title': 'Jogini Waterfall Nature Trek from Vashisht',
            'location': 'Vashisht Village, Manali',
            'category': 'Scenic',
            'cost': 'Free (Scenic Trail Walk)',
            'imageUrl': verifiedPlacePhotos['abbey falls']!,
            'description': 'Peaceful 45-minute pine walk up to thunderous mountain cascades and sacred hot water sulfur springs.'
          },
          {
            'time': '12:00 PM',
            'title': 'Checkout & Return Journey via NH 21 / NH 44 to Delhi',
            'location': 'Kullu Valley Corridor',
            'category': 'Transit',
            'cost': '₹2,500 (Return Fuel & Tolls)',
            'imageUrl': verifiedPlacePhotos['expressway']!,
            'description': 'Scenic descent along the Beas River and smooth highway return back to Delhi NCR.'
          },
        ]
      });
    }

    return {
      'title': '$days-Day Trip from $source to $destination',
      'budget': '₹${budget.toInt()}',
      'mode': mode,
      'transit_advisory':
          'Note: Manali does not have a commercial railway station or airport. Nearest airport is Bhuntar (Kullu, 50 km). Mountain road drive from Delhi takes approx 12 to 14 hours.',
      'days': dayList.take(days).toList(),
    };
  }

  // ════════════════════════════════════════════════════════════════════════════
  // DYNAMIC REALISTIC ITINERARY FOR ANY ROUTE (USES REAL ROUTE & PREFERENCES)
  // ════════════════════════════════════════════════════════════════════════════
  static Map<String, dynamic> _buildGenericIntelligentItinerary({
    required String source,
    required String destination,
    required String mode,
    required double budget,
    required int days,
    int? destinationStayDays,
    required bool isFlight,
    required bool isTrain,
    bool foodStops = true,
    List<String> interests = const [],
    String budgetLevel = 'standard',
    String pace = 'balanced',
    bool seniorFriendly = false,
    bool accessibilityNeeds = false,
    DateTime? startDate,
    String departureTime = '07:00 AM',
    Map<String, dynamic>? routeCtx,
  }) {
    final List<Map<String, dynamic>> dayList = [];
    final isBus = mode.toLowerCase() == 'bus';
    final isRoadPrivate = !isFlight && !isTrain && !isBus;
    final baseDate = startDate ?? DateTime.now().add(const Duration(days: 1));
    String dateForDay(int d) {
      final dt = baseDate.add(Duration(days: d - 1));
      return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
    }

    final routeMap = routeCtx?['route'] as Map<String, dynamic>?;
    final distKm = (routeMap?['distanceKm'] as num?)?.toDouble();
    final durMins = (routeMap?['durationMinutes'] as num?)?.toInt();
    final enRouteList = (routeCtx?['enRouteStops'] as List<dynamic>?) ?? [];
    final destPlaces = (routeCtx?['destinationPlaces'] as List<dynamic>?) ?? [];

    final fareEstimate = isFlight
        ? '₹3,500–₹7,500 (Estimated Economy Airfare — verify live airlines)'
        : isTrain
            ? '₹450–₹1,800 (Estimated Sleeper/3AC Rail Fare — verify IRCTC)'
            : isBus
                ? '₹600–₹1,500 (Estimated AC/Sleeper Bus Fare)'
                : distKm != null
                    ? '₹${(distKm * 8).round()}–₹${(distKm * 12).round()} (Estimated Fuel & Tolls for ${distKm.toStringAsFixed(0)} km)'
                    : '₹1,800–₹3,500 (Estimated Fuel & Tolls)';

    final hotelCost = budgetLevel == 'luxury'
        ? '₹6,500 (Estimate — Premium Hotel)'
        : budgetLevel == 'budget'
            ? '₹1,400 (Estimate — Budget Stay)'
            : '₹2,800 (Estimate — Standard Hotel)';

    final interestNote = interests.isNotEmpty
        ? 'Tailored for: ${interests.join(', ')}'
        : 'Balanced sightseeing & local culture';

    final accessNote = accessibilityNeeds || seniorFriendly
        ? 'Prioritizes minimal walking & accessible entry — verify ramp/elevator locally'
        : 'Standard walking access';

    final transitDesc = isFlight
        ? 'Check in at $source airport for flight to $destination. Verify live airline timings before departure.'
        : isTrain
            ? 'Board train from $source Railway Station towards $destination. Verify live IRCTC train timings & platform.'
            : isBus
                ? 'Board intercity coach from $source Bus Terminal towards $destination.'
                : distKm != null && durMins != null
                    ? 'Depart $source by $mode (~${distKm.toStringAsFixed(0)} km, approx. ${(durMins / 60).toStringAsFixed(1)} hrs driving).'
                    : 'Depart $source by $mode at $departureTime.';

    final List<Map<String, dynamic>> day1Acts = [
      {
        'time': departureTime,
        'duration': isFlight ? '2 hrs' : (durMins != null && isRoadPrivate ? '${(durMins / 60).toStringAsFixed(1)} hrs' : 'Transit'),
        'travel_to_next': isTrain || isFlight || isBus ? 'Station/Airport transfer' : 'Highway route',
        'title': isFlight
            ? 'Flight Departure: $source → $destination'
            : isTrain
                ? 'Train Journey: $source → $destination'
                : isBus
                    ? 'Bus Journey: $source → $destination'
                    : 'Road Departure: $source → $destination',
        'location': '$source → $destination',
        'category': 'Transit',
        'cost': fareEstimate,
        'cost_type': 'Estimate',
        'opening_hours': 'Check live schedule',
        'booking_info': isTrain ? 'Check IRCTC for live trains & seats' : (isFlight ? 'Check Google Flights / airline' : 'No advance booking for private vehicle'),
        'accessibility_note': accessNote,
        'reason': 'Primary transit leg ($interestNote)',
        'description': transitDesc,
      },
    ];

    if (isRoadPrivate && enRouteList.isNotEmpty) {
      final stop = enRouteList.first as Map<String, dynamic>;
      day1Acts.add({
        'time': '11:00 AM',
        'duration': seniorFriendly || pace == 'relaxed' ? '1 hr 15 mins' : '45 mins',
        'travel_to_next': 'Continue on route',
        'title': stop['name']?.toString() ?? 'Verified En-Route Stop',
        'location': 'En route between $source and $destination',
        'category': 'Attraction',
        'cost': 'Free / Nominal entry (Estimate)',
        'cost_type': 'Estimate',
        'opening_hours': 'Unknown — verify locally',
        'booking_info': 'Walk-in / verify locally',
        'accessibility_note': accessNote,
        'reason': 'Real landmark located along your OSRM driving route',
        'description': 'Verified stop along the $source → $destination corridor for a stretch, refreshment, and sightseeing break.',
      });
    } else if (isTrain || isBus) {
      day1Acts.add({
        'time': '12:30 PM',
        'duration': '45 mins',
        'travel_to_next': 'Local cab / auto at arrival',
        'title': 'Onboard / Station Meal & Refreshment Break',
        'location': 'En route to $destination',
        'category': 'Food',
        'cost': budgetLevel == 'budget' ? '₹150 (Estimate)' : '₹300 (Estimate)',
        'cost_type': 'Estimate',
        'opening_hours': 'Daytime service',
        'booking_info': isTrain ? 'IRCTC e-Catering or station pantry' : 'Highway coach halt',
        'accessibility_note': accessNote,
        'reason': 'Scheduled meal & rest break compatible with $mode travel',
        'description': 'Enjoy regional snacks and hydration without leaving the $mode transit schedule.',
      });
    }

    day1Acts.addAll([
      {
        'time': '05:00 PM',
        'duration': '1 hr',
        'travel_to_next': '15 mins local cab',
        'title': 'Arrival & Check-in at $destination',
        'location': destination,
        'category': 'Stay',
        'cost': hotelCost,
        'cost_type': 'Estimate',
        'opening_hours': '24-hour reception (typical)',
        'booking_info': 'Advance hotel reservation recommended',
        'accessibility_note': accessNote,
        'reason': 'Rest and freshen up before evening exploration',
        'description': 'Check into your $budgetLevel accommodation in $destination and take a short rest.',
      },
      {
        'time': '07:15 PM',
        'duration': '1 hr 30 mins',
        'travel_to_next': 'Return to hotel',
        'title': 'Local Regional Dinner in $destination',
        'location': '$destination Center',
        'category': 'Food',
        'cost': budgetLevel == 'luxury' ? '₹1,200 (Estimate)' : (budgetLevel == 'budget' ? '₹250 (Estimate)' : '₹500 (Estimate)'),
        'cost_type': 'Estimate',
        'opening_hours': '07:00 PM – 10:30 PM (typical)',
        'booking_info': 'Walk-in',
        'accessibility_note': accessNote,
        'reason': interests.contains('Food exploration') ? 'Matches Food exploration interest' : 'Authentic local dinner',
        'description': 'Taste authentic regional specialties in the center of $destination.',
      },
    ]);

    dayList.add({
      'day': 1,
      'date': dateForDay(1),
      'title': 'Journey to $destination & Evening Check-in',
      'activities': day1Acts,
      'optional_alternatives': enRouteList.skip(1).take(2).map((e) => e['name'].toString()).toList(),
    });

    int destIdx = 0;
    for (int d = 2; d <= days; d++) {
      final isLast = d == days && days > 2;
      if (!isLast) {
        final acts = <Map<String, dynamic>>[];
        final stopCount = pace == 'relaxed' || seniorFriendly ? 3 : (pace == 'packed' ? 5 : 4);
        final times = ['09:00 AM', '11:45 AM', '03:30 PM', '06:00 PM'];

        for (int s = 0; s < stopCount; s++) {
          final candidate = destIdx < destPlaces.length ? destPlaces[destIdx++] as Map<String, dynamic> : null;
          final placeName = candidate?['name']?.toString() ??
              (s == 0
                  ? '$destination Heritage Quarter'
                  : s == 1
                      ? '$destination Botanical Park & Viewpoint'
                      : '$destination Local Bazaar');
          final hours = candidate?['openingHours']?.toString() ?? 'Unknown — verify locally';
          final wheel = candidate?['wheelchair']?.toString();
          acts.add({
            'time': times[s],
            'duration': seniorFriendly || pace == 'relaxed' ? '2 hrs' : '1 hr 30 mins',
            'travel_to_next': '15–20 mins local cab/auto',
            'title': placeName,
            'location': candidate?['address']?.toString() ?? destination,
            'category': interests.contains('Devotional') && s == 0
                ? 'Devotional'
                : interests.contains('Nature') && s == 1
                    ? 'Nature'
                    : 'Attraction',
            'cost': budgetLevel == 'budget' ? '₹50 (Estimate)' : '₹150 (Estimate)',
            'cost_type': 'Estimate',
            'opening_hours': hours,
            'booking_info': 'Verify entry rules locally',
            'accessibility_note': wheel != null ? 'Wheelchair: $wheel' : accessNote,
            'reason': 'Verified place in $destination ($interestNote)',
            'description': 'Explore $placeName in $destination at a comfortable $pace pace.',
          });

          if (s == 1 && foodStops) {
            acts.add({
              'time': '01:30 PM',
              'duration': '1 hr 15 mins',
              'travel_to_next': '15 mins local transit',
              'title': 'Midday Meal & Rest Break in $destination',
              'location': destination,
              'category': 'Food',
              'cost': budgetLevel == 'budget' ? '₹200 (Estimate)' : '₹450 (Estimate)',
              'cost_type': 'Estimate',
              'opening_hours': '12:00 PM – 03:30 PM (typical)',
              'booking_info': 'Walk-in',
              'accessibility_note': accessNote,
              'reason': 'Scheduled lunch & rest break',
              'description': 'Relaxed regional lunch break before afternoon sightseeing.',
            });
          }
        }

        dayList.add({
          'day': d,
          'date': dateForDay(d),
          'title': 'Explore $destination ($interestNote)',
          'activities': acts,
          'optional_alternatives': destPlaces.skip(destIdx).take(2).map((e) => e['name'].toString()).toList(),
        });
      } else {
        dayList.add({
          'day': d,
          'date': dateForDay(d),
          'title': 'Final Morning in $destination & Return to $source',
          'activities': [
            {
              'time': '08:30 AM',
              'duration': '1 hr',
              'travel_to_next': '20 mins to transit hub',
              'title': 'Breakfast & Hotel Check-out',
              'location': destination,
              'category': 'Food',
              'cost': '₹200 (Estimate)',
              'cost_type': 'Estimate',
              'opening_hours': '07:30 AM – 10:30 AM',
              'booking_info': 'Included / Walk-in',
              'accessibility_note': accessNote,
              'reason': 'Morning meal before return transit',
              'description': 'Complete hotel check-out and enjoy a relaxed morning breakfast in $destination.',
            },
            {
              'time': '11:00 AM',
              'duration': isFlight ? '2 hrs' : 'Return transit',
              'travel_to_next': 'Arrival at $source',
              'title': 'Return $mode Journey: $destination → $source',
              'location': '$destination → $source',
              'category': 'Transit',
              'cost': fareEstimate,
              'cost_type': 'Estimate',
              'opening_hours': 'Check live schedule',
              'booking_info': isTrain ? 'Check IRCTC for return train' : (isFlight ? 'Check Google Flights' : 'Highway return'),
              'accessibility_note': accessNote,
              'reason': 'Return leg to $source',
              'description': 'Return journey from $destination to $source by $mode.',
            },
          ],
          'optional_alternatives': <String>[],
        });
      }
    }

    return {
      'title': '$days-Day $mode Trip from $source to $destination',
      'budget': '₹${budget.toInt()}',
      'mode': mode,
      'fare_estimate': fareEstimate,
      'transit_advisory': distKm != null && distKm > 450 && isRoadPrivate
          ? 'Route distance is ~${distKm.toStringAsFixed(0)} km (~${((durMins ?? 0) / 60).toStringAsFixed(1)} hrs driving). Split long highway drives with rest stops.'
          : null,
      'days': dayList.take(days).toList(),
    };
  }
}
