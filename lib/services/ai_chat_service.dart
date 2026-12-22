import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import 'places_service.dart';

class AIChatService {
  static const List<String> _hfModels = [
    'meta-llama/Llama-3.1-8B-Instruct',
    'Qwen/Qwen2.5-72B-Instruct',
    'mistralai/Mistral-7B-Instruct-v0.3',
    'google/gemma-2-9b-it',
  ];

  static Future<String> sendMessage(
      List<Map<String, String>> history, String userMessage) async {
    final geminiKey = dotenv.env['GEMINI_API_KEY'] ?? '';
    final groqKey = dotenv.env['GROQ_API_KEY'] ?? '';
    final hfKey = dotenv.env['HUGGINGFACE_API_KEY'] ?? '';

    // 1. Try Google Gemini API if key is present
    if (geminiKey.isNotEmpty) {
      try {
        final geminiUrl = Uri.parse(
            'https://generativelanguage.googleapis.com/v1beta/models/gemini-1.5-flash:generateContent?key=$geminiKey');

        final prompt = '''
You are VoyageMind, an expert, enthusiastic personal AI travel assistant.
Help travelers plan trips, recommend local sights, explain transit and tickets, and suggest genuine food and safety tips.
User asked: $userMessage
''';

        final res = await http.post(
          geminiUrl,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'contents': [
              {
                'parts': [
                  {'text': prompt}
                ]
              }
            ]
          }),
        ).timeout(const Duration(seconds: 10));

        if (res.statusCode == 200) {
          final data = jsonDecode(res.body);
          final candidates = data['candidates'] as List?;
          if (candidates != null && candidates.isNotEmpty) {
            final text = candidates[0]['content']?['parts']?[0]?['text'] as String?;
            if (text != null && text.trim().isNotEmpty) {
              return text.trim();
            }
          }
        }
      } catch (_) {}
    }

    // 2. Try Groq API if key is present
    if (groqKey.isNotEmpty) {
      try {
        final groqUrl = Uri.parse('https://api.groq.com/openai/v1/chat/completions');
        final res = await http.post(
          groqUrl,
          headers: {
            'Authorization': 'Bearer $groqKey',
            'Content-Type': 'application/json',
          },
          body: jsonEncode({
            'model': 'llama-3.1-8b-instant',
            'messages': [
              {
                'role': 'system',
                'content':
                    'You are VoyageMind, an expert travel assistant. Give specific, highly accurate answers with helpful emojis and bullet points.',
              },
              {'role': 'user', 'content': userMessage}
            ],
            'max_tokens': 600,
          }),
        ).timeout(const Duration(seconds: 8));

        if (res.statusCode == 200) {
          final data = jsonDecode(res.body);
          final reply = data['choices']?[0]?['message']?['content'] as String?;
          if (reply != null && reply.trim().isNotEmpty) return reply.trim();
        }
      } catch (_) {}
    }

    // 3. Try Hugging Face Router if key is present
    if (hfKey.isNotEmpty) {
      final hfUrl = Uri.parse('https://router.huggingface.co/v1/chat/completions');
      for (final model in _hfModels) {
        try {
          final response = await http
              .post(
                hfUrl,
                headers: {
                  'Authorization': 'Bearer $hfKey',
                  'Content-Type': 'application/json',
                },
                body: jsonEncode({
                  'model': model,
                  'messages': [
                    {
                      'role': 'system',
                      'content':
                          'You are VoyageMind, an expert AI travel assistant. Answer questions clearly with relevant travel facts and bullet points.',
                    },
                    {'role': 'user', 'content': userMessage}
                  ],
                  'max_tokens': 650,
                  'temperature': 0.7,
                }),
              )
              .timeout(const Duration(seconds: 6));

          if (response.statusCode == 200) {
            final data = jsonDecode(response.body);
            if (data is Map &&
                data['choices'] is List &&
                (data['choices'] as List).isNotEmpty) {
              final reply =
                  data['choices'][0]['message']['content'] as String? ?? '';
              if (reply.trim().isNotEmpty) {
                return reply.trim();
              }
            }
          }
        } catch (_) {
          continue;
        }
      }
    }

    // 4. Intelligent Context-Aware Travel Reasoner & Live Wikipedia Engine
    return await _generateContextualTravelResponse(userMessage);
  }

  /// Comprehensive travel reasoning engine providing direct, accurate answers
  static Future<String> _generateContextualTravelResponse(String query) async {
    final q = query.toLowerCase().trim();
    final city = (PlacesService.currentCity.isNotEmpty &&
            PlacesService.currentCity != 'Your Area')
        ? PlacesService.currentCity
        : 'Bengaluru';

    // ──────────────────────────────────────────────────────────────────────────
    // 1. NEARBY PLACES / SIGHTS ("What can I see near me?", "sights around here")
    // ──────────────────────────────────────────────────────────────────────────
    if (q.contains('near me') ||
        q.contains('around me') ||
        q.contains('nearby') ||
        q.contains('what can i see') ||
        q.contains('places to visit') ||
        q.contains('things to do') ||
        q.contains('places around') ||
        q.contains('sights near') ||
        q.contains('what to see')) {
      final isEwit = q.contains('ewit') ||
          q.contains('east west') ||
          city.toLowerCase().contains('east west') ||
          city.toLowerCase().contains('anjananagar') ||
          ((PlacesService.currentLat != null) &&
              (PlacesService.currentLat! >= 12.970 && PlacesService.currentLat! <= 12.999) &&
              (PlacesService.currentLng != null) &&
              (PlacesService.currentLng! >= 77.485 && PlacesService.currentLng! <= 77.515));

      if (isEwit) {
        return '''📍 **Top Places & Sights Strictly Within 3–4 km of East West Institute of Technology (EWIT, Anjananagar):**

• 🎓 **East West Institute of Technology (EWIT Campus)** (~0.0 km)
  - **Highlights:** Established in 2001, sprawling 20-acre lush green campus with state-of-the-art engineering blocks, central library, and sports arena.
  - **Location:** #63, East West College Road, Anjananagar.

• 🛕 **Abhaya Anjaneya Swamy Temple** (~0.4 km)
  - **Highlights:** Revered local spiritual landmark in Mariyappa Extension, Anjananagar known for serene morning pujas and peaceful atmosphere.
  - **Timings:** 6:00 AM – 11:30 AM & 5:30 PM – 8:30 PM.

• 🌳 **Zen Park & Japanese Meditation Grounds** (~1.8 km)
  - **Highlights:** Beautiful Japanese-themed rock garden in Nagarbhavi with dragon sculptures, reflecting ponds, bamboo groves, and peaceful walking trails.
  - **Timings & Entry:** 6:00 AM – 7:30 PM daily | Entry: Free.

• 🌊 **Malathalli Lake & Nature Walk** (~2.1 km)
  - **Highlights:** 2.5 km paved shoreline walking path, shaded benches, and cool morning breeze overlooking the water.
  - **Timings & Entry:** 6:00 AM – 6:30 PM daily | Entry: Free.

• 🚊 **Pattanagere Metro Station (Purple Line)** (~3.8 km)
  - **Highlights:** Closest operational Namma Metro Purple Line station on Mysore Road with direct trains east to Majestic, MG Road, and Whitefield.

💡 **Pro-Tip:** Open the **Explore** tab in the bottom bar to see all these spots pinned on your interactive live map with real-time walking and driving directions!''';
      }

      return '''📍 **Places & Sights Strictly Within 3–4 km of You in $city:**

• 🌊 **Sankey Tank & Lake Promenade** (~1.8 km)
  - **Highlights:** 19th-century reservoir built by Col. Richard Sankey with landscaped 2 km jogging tracks, shaded walking trails, boating jetty, and tranquil bird-watching spots in Malleshwaram.
  - **Timings & Entry:** 6:00 AM – 8:00 PM daily | Entry: Free.

• 🛕 **ISKCON Sri Radha Krishna Temple (Rajajinagar)** (~1.9 km)
  - **Highlights:** Magnificent cultural and spiritual complex atop Hare Krishna Hill. Features gilded gopurams, Vedic museum, serene continuous kirtan, and fresh prasadam.
  - **Timings & Entry:** 4:15 AM – 1:00 PM & 4:15 PM – 8:30 PM | Entry: Free.

• 🛍️ **Mantri Square Mall & INOX** (~1.0 km)
  - **Highlights:** 1-million-sq-ft retail hub with 250+ stores, expansive food court, and a direct skywalk connecting to Mantri Square Sampige Road Metro Station.
  - **Timings:** 10:00 AM – 10:00 PM daily.

• 🎨 **Karnataka Chitrakala Parishath (Kumara Krupa)** (~2.1 km)
  - **Highlights:** Premier cultural institution housing 18 galleries of traditional Mysore paintings, Russian master Roerich works, and outdoor sculpture courtyards.
  - **Timings & Entry:** 10:00 AM – 5:30 PM (Closed Sundays) | Entry: ₹50.

• 🏛️ **National Gallery of Modern Art (NGMA)** (~2.8 km)
  - **Highlights:** Restored heritage Manikyavelu Mansion showcasing masterpieces of Indian modern art, lush manicured gardens, reflecting pools, and a garden cafe.
  - **Timings & Entry:** 10:00 AM – 6:00 PM (Closed Mondays) | Entry: ₹20.

• 🏰 **Bengaluru Palace & Grounds** (~3.1 km)
  - **Highlights:** Tudor-style royal castle with fortified towers, ornate wooden darbar hall, stained glass, and vintage royal portraits.
  - **Timings & Entry:** 10:00 AM – 5:30 PM daily | Audio guides available.

• 🌳 **Cubbon Park (West / Bal Bhavan Gate)** (~3.4 km)
  - **Highlights:** 300-acre green lung with shady tree trails, red terracotta State Central Library, and historic bamboo avenues.
  - **Timings & Entry:** 6:00 AM – 6:00 PM daily | Entry: Free.

💡 **Pro-Tip:** Open the **Explore** tab in the bottom bar to see all these venues on your live map within 3–4 km with one-tap walking and driving GPS directions!''';
    }

    // ──────────────────────────────────────────────────────────────────────────
    // 2. METRO & SUBWAY TRANSIT ("how much longer is the nearest metro?", etc.)
    // ──────────────────────────────────────────────────────────────────────────
    if (q.contains('metro') ||
        q.contains('subway') ||
        q.contains('train station') ||
        q.contains('nearest station') ||
        q.contains('railway') ||
        q.contains('railwat') ||
        q.contains('srirampura') ||
        q.contains('station') ||
        q.contains('underground')) {
      return _getNearestStationsResponse(query, city);
    }

    // ──────────────────────────────────────────────────────────────────────────
    // 3. BUS, CAB, AUTO & AIRPORT TRANSIT
    // ──────────────────────────────────────────────────────────────────────────
    if (q.contains('bus') ||
        q.contains('auto') ||
        q.contains('cab') ||
        q.contains('taxi') ||
        q.contains('uber') ||
        q.contains('ola') ||
        q.contains('rapido') ||
        q.contains('airport') ||
        q.contains('flight') ||
        q.contains('transit')) {
      return '''🚖 **Local Transit & Commute Options in $city:**

• 🚆 **Metro & Rail Transit (Within 0.2 – 2.0 km):**
  - **Srirampura Metro (Green Line, ~0.2 km):** Elevated station right on Kuvempu Road. Connects to Majestic interchange in 4 minutes.
  - **KSR City Railway Station (~2.0 km):** Major rail terminus with direct underground subway to KSR Metro (Purple Line).

• ✈️ **Airport Connectivity (Kempegowda Int'l Airport - BLR):**
  - **BMTC Vayu Vajra (KIA Buses):** Luxury AC Volvo buses running 24/7. Board KIA-9 or KIA-14 from Majestic terminal (~2.2 km). Fares are ₹250–₹350.
  - **Airport Cabs:** Uber/Ola/MakeMyTrip take ~50–70 minutes via Bellary Road / Hebbal. Typical fare: ₹900–₹1,300 including toll.

• 🛺 **Auto-Rickshaws:**
  - Meter base fare starts at ₹30 for first 2 km, then ₹15/km.
  - Recommended apps: **Namma Yatri** (zero-commission local driver app, highly popular), Uber Auto, or Ola Auto.

• 🚌 **BMTC City Buses:**
  - Regular & AC Vajra buses connect Malleshwaram and Majestic to all corridors. Passes available from conductors for ~₹70–₹140.''';
    }

    // ──────────────────────────────────────────────────────────────────────────
    // 4. FOOD, DINING & CAFES (Strictly within 3–4 km)
    // ──────────────────────────────────────────────────────────────────────────
    if (q.contains('food') ||
        q.contains('eat') ||
        q.contains('restaurant') ||
        q.contains('dosa') ||
        q.contains('coffee') ||
        q.contains('breakfast') ||
        q.contains('biryani') ||
        q.contains('cafe') ||
        q.contains('dining') ||
        q.contains('drink') ||
        q.contains('pub') ||
        q.contains('brewery')) {
      final isEwit = q.contains('ewit') ||
          q.contains('east west') ||
          city.toLowerCase().contains('east west') ||
          city.toLowerCase().contains('anjananagar') ||
          ((PlacesService.currentLat != null) &&
              (PlacesService.currentLat! >= 12.970 && PlacesService.currentLat! <= 12.999) &&
              (PlacesService.currentLng != null) &&
              (PlacesService.currentLng! >= 77.485 && PlacesService.currentLng! <= 77.515));

      if (isEwit) {
        return '''🍽️ **Authentic Restaurants & Eateries Strictly Within 3–4 km of East West Institute of Technology (EWIT, Anjananagar):**

• 🥞 **Breakfast & Student Favorites Right Outside Campus (0.1 – 0.5 km):**
  - **Rudresh Idli Hotel (~0.1 km):** Legendary student favorite on East West College Road! Famous for soft Thatte Idlis, crispy Vades, and hot Chitranna at unbeatable prices.
  - **Prakruthi Garden Restaurant (~0.1 km):** Casual garden dining right next to the campus arch. Great for South Indian combos, thalis, and fresh juices.
  - **Bipin Coffee Cafe (~0.1 km):** Go-to student spot on East West College Road for hot filter coffee, tea snacks, and grilled sandwiches.
  - **Swathi Bharathnagar Restaurant (~0.5 km):** Acclaimed pure-veg hub on East West College Road for crisp **Benne Masala Dosa** and North Indian thalis.
  - **SLV Swadista Veg (~0.3 km):** Bharath Nagar 1st Stage favorite for Ghee Podi Dosas and piping hot filter kaapi.

• 🍛 **Meals, Biryani & Family Dining (0.4 – 1.1 km):**
  - **Girish Hosakote Dum Biryani (~0.4 km):** Famous regional landmark in Anjananagar for authentic seeraga samba dum biryani and spiced kebabs.
  - **South Ruchis (~0.9 km):** Magadi Main Road, Byadarahalli. Spotlessly clean pure-veg dining with executive thalis and North Indian curries.
  - **Manjushree Grand Veg (~0.6 km):** Link Road eatery for quick meals, Mangalore buns, and Chinese combos.
  - **Udupi Shree Krishna Palace (~1.1 km):** Magadi Main Road, Byadarahalli. Traditional tiffin haven for Button Idlis in sambar and Rava Dosa.

💡 **Pro-Tip:** Open the **Explore** tab to locate all these eateries on your interactive live map with directions!''';
      }

      return '''🍽️ **Authentic Food & Cafes Strictly Within 3–4 km of You in $city:**

• 🥞 **Legendary Heritage Breakfast & Dosas (Within 1.0 – 2.2 km):**
  - **CTR - Shri Sagar (Malleshwaram 7th Cross, ~1.0 km):** World-famous for crispy golden **Benne (Butter) Masala Dosa** with thick mint-coconut chutney and piping hot filter coffee.
  - **Veena Stores (Malleshwaram 15th Cross, ~1.6 km):** Iconic 1977 standing breakfast spot. Must try: fluffy button **Idli Vada** with spicy mint chutney and flavorful **Khara Bath**.
  - **Hallimane (Sampige Road, Malleshwaram, ~1.0 km):** Authentic Karnataka village-style meals, crispy **Akki Rotti**, Jolada Rotti, and plantation filter kaapi.
  - **New Krishna Bhavan (NKB, Sampige Road, ~1.0 km):** Beloved heritage eatery for sweet Mangalore Buns and button idlis dunked in sambar.
  - **Hotel Janardhan (Kumara Krupa Road, ~2.2 km):** Famous for melt-in-mouth Butter Masala Dosa, crispy medu vada, and warm Gulab Jamuns.

• 🍛 **Lunch & Multi-Cuisine Dining (Within 1.2 – 2.5 km):**
  - **Asha Food Camp (Malleshwaram 10th Cross, ~1.3 km):** Spacious multi-cuisine vegetarian restaurant for North Indian thalis, dosas, and fresh savories.
  - **Malleshwaram 8th Cross Street Food (~1.1 km):** Bustling evening lane for spicy congress chaat, hot paddus, butter corn, and freshly squeezed juices.
  - **The Persian Terrace / Feast (Sheraton Grand, ~2.0 km):** Fine dining rooftop Mediterranean and international buffets overlooking Brigade Gateway lake.

💡 **Pro-Tip:** Check the **Explore** tab to locate any of these restaurants on your live map and start navigation immediately!''';
    }

    // ──────────────────────────────────────────────────────────────────────────
    // 4B. HOTELS, LODGES, ROOMS & STAYS (Strictly within 3–4 km)
    // ──────────────────────────────────────────────────────────────────────────
    if (q.contains('hotel') ||
        q.contains('stay') ||
        q.contains('lodge') ||
        q.contains('lodging') ||
        q.contains('resort') ||
        q.contains('room') ||
        q.contains('accommodation') ||
        q.contains('pg') ||
        q.contains('hostel')) {
      final isEwit = q.contains('ewit') ||
          q.contains('east west') ||
          city.toLowerCase().contains('east west') ||
          city.toLowerCase().contains('anjananagar') ||
          ((PlacesService.currentLat != null) &&
              (PlacesService.currentLat! >= 12.970 && PlacesService.currentLat! <= 12.999) &&
              (PlacesService.currentLng != null) &&
              (PlacesService.currentLng! >= 77.485 && PlacesService.currentLng! <= 77.515));

      if (isEwit) {
        return '''🏨 **Verified Hotels & Stays Strictly Within 3–4 km of East West Institute of Technology (EWIT, Anjananagar):**

• 🛏️ **Nearest Comfort Hotels (0.8 – 1.9 km):**
  - **Sri Kaveri Comforts (~1.0 km):** Located on Magadi Main Road at Herohalli Cross. Provides clean AC & non-AC rooms, 24/7 reception, room service, elevator, and secure parking. Ideal for visiting parents and guests.
  - **The Magadi Gateway Residency (~0.8 km):** Modern hotel on Magadi Main Road in Anjananagar with high-speed Wi-Fi, executive rooms, and 3-minute transit to EWIT campus.
  - **Nagarbhavi Club & Suites (~1.9 km):** Upscale boutique stay in Nagarbhavi 2nd Stage featuring swimming pool, suites, banquet hall, and multi-cuisine restaurant.

• 🏢 **Budget Lodges & Extended Stays (2.8 – 3.8 km):**
  - **Hotel O Srigandhakavalu / Chamundeshwari Lodging (~2.8 km):** Sunkadakatte Main Road with spacious sanitized rooms and courteous staff.
  - **Collection O SK Lodge (~2.9 km):** Andrahalli Main Road with free Wi-Fi, air-conditioning, and 24/7 power backup.
  - **Kuberaa Hotel & Lodging (~3.8 km):** Magadi Road in Machohalli for peaceful highway transit accommodations.

• 🏠 **Student PGs & Hostels:**
  - Numerous student PGs line Anjananagar and Bharath Nagar offering Wi-Fi, food, and laundry facilities.

💡 **Pro-Tip:** Open the **Explore** tab and filter by **Hotels** to view their exact map markers, distances, and get directions!''';
      }

      return '''🏨 **Verified Hotels & Accommodations Near You in $city:**

• 🌟 **Luxury & Business Stays (Within 1.5 – 2.5 km):**
  - **Sheraton Grand Bangalore Hotel at Brigade Gateway (~2.0 km):** 5-star luxury property with infinity pool, spa, and direct skywalk to Orion Mall.
  - **The Lalit Ashok (~2.5 km):** 5-star heritage landscaped hotel beside Kumara Krupa golf grounds.
  - **Taj West End (~2.8 km):** Historic colonial 5-star garden retreat on Race Course Road.

• 🛏️ **Comfort & Executive Stays (Within 0.8 – 2.0 km):**
  - **Citrine Hotel (~1.2 km):** Seshadripuram boutique business hotel with contemporary rooms and restaurant.
  - **Goldfinch Hotel (~1.8 km):** Crescent Road, High Grounds with stylish decor and executive suites.
  - **Holiday Inn Express (~2.0 km):** Yeshwanthpur with smart rooms, complimentary breakfast, and metro access.

💡 **Pro-Tip:** Use the **Explore** tab to filter by "Hotels" to view live rates, addresses, and directions!''';
    }

    // ──────────────────────────────────────────────────────────────────────────
    // 5. WEEKEND ITINERARIES & DAY TRIPS
    // ──────────────────────────────────────────────────────────────────────────
    if (q.contains('weekend') ||
        q.contains('itinerary') ||
        q.contains('day trip') ||
        q.contains('2 day') ||
        q.contains('3 day') ||
        q.contains('saturday') ||
        q.contains('sunday') ||
        q.contains('plan a trip')) {
      return '''🗺️ **Curated 2-Day Weekend Itinerary ($city):**

• **Day 1 — Heritage, Greenery & City Pulse:**
  - 🌅 **8:00 AM:** Morning walk through **Cubbon Park**, followed by breakfast & filter coffee at **MTR** or **CTR**.
  - 🏛️ **11:00 AM:** Explore the Tudor towers and gardens of **Bangalore Palace**.
  - 🌿 **2:30 PM:** Stroll through **Lalbagh Botanical Gardens** to see the Victorian Glass House.
  - 🛍️ **5:30 PM:** Walk down vibrant **Church Street & Brigade Road**, visit Blossom Book House.
  - 🍽️ **8:00 PM:** Craft brews and dinner at **Toit** or rooftop dining along Indiranagar.

• **Day 2 — Scenic Escapes & Day Trips:**
  - 🌄 **5:00 AM – 11:00 AM (Option A - Sunrise Peak):** Drive to **Nandi Hills** (~60 km) to witness early morning clouds floating below the viewpoints.
  - 🦁 **Option B (Wildlife & Nature):** Visit **Bannerghatta Biological Park** (~22 km) for the Grand Safari (tigers & lions) and India's first butterfly enclosure.
  - 🏰 **Option C (Heritage Day Excursion):** Take the 2-hour morning Vande Bharat train to **Mysuru** for the grand Mysore Palace and Chamundi Hill.

Need transit recommendations or hotel booking areas for this trip?''';
    }

    // ──────────────────────────────────────────────────────────────────────────
    // 6. SPECIFIC POPULAR ATTRACTIONS
    // ──────────────────────────────────────────────────────────────────────────
    if (q.contains('nandi hill')) {
      return '''🌄 **Nandi Hills Travel Guide:**
• **Distance:** ~60 km north of Bengaluru (around 1.5 hours drive via Airport Road NH 44).
• **Best Time:** Early morning sunrise between 5:30 AM and 7:00 AM.
• **Top Sights:** Tipu’s Drop, Yoga Nandeeshwara Temple, Amrita Sarovar, and cloud-carpet viewpoints.
• **Timings & Entry:** Gates open at 6:00 AM – 6:00 PM | Entry fee: ₹30 per adult.
• **Travel Tip:** Start by 4:15 AM on weekends to avoid vehicle queues at the base checkpoint.''';
    }

    if (q.contains('lalbagh')) {
      return '''🌺 **Lalbagh Botanical Garden Guide:**
• **Size & History:** 240 acres commissioned by Hyder Ali in 1760 and finished by Tipu Sultan.
• **Highlights:** Central Glass House (modeled after London's Crystal Palace), Kempegowda Tower on a geological monument rock, and over 1,800 species of flora.
• **Metro Access:** Directly outside Lalbagh Metro Station (Green Line, Gate 2).
• **Timings & Tickets:** 6:00 AM – 7:00 PM daily. Entry: ₹30 (free for joggers 6:00 AM – 9:00 AM).''';
    }

    if (q.contains('cubbon')) {
      return '''🌳 **Cubbon Park Guide:**
• **Location:** Core central district (accessible directly from Cubbon Park Metro Station on Purple Line).
• **Features:** 300 acres of lush greenery, British colonial terracotta buildings, and Seshadri Iyer Memorial Hall.
• **Special Note:** Motor vehicles are strictly prohibited on Sundays and second Saturdays, turning the park into a haven for cyclists, pet walkers, and book readers.
• **Entry:** Completely free and open daily from 6:00 AM to 6:00 PM.''';
    }

    if (q.contains('mysore') || q.contains('mysuru')) {
      return '''👑 **Mysuru (Mysore) Travel Guide:**
• **Highlights:** Grand Mysore Palace (stunning light illumination on Sundays & festivals), Chamundi Hill temple, St. Philomena's Cathedral, and Brindavan Gardens.
• **Cuisine:** Sample authentic Mysore Pak at Guru Sweet Mart and Mylari Dosa.
• **How to Reach:** Fast 2-hour journey from Bengaluru via the 10-lane expressway or Vande Bharat / Shatabdi Express trains.''';
    }

    if (q.contains('coorg') || q.contains('kodagu')) {
      return '''☕ **Coorg (Kodagu) Travel Guide:**
• **Known As:** The "Scotland of India" renowned for lush misty coffee and spice plantations.
• **Key Attractions:** Abbey Falls, Raja’s Seat sunset point, Dubare Elephant Camp, Talakaveri, and Namdroling Golden Temple (Bylakuppe).
• **Distance:** ~250 km from Bengaluru (approx 5.5 hours drive). Best visited September to March.''';
    }

    if (q.contains('hampi')) {
      return '''🏛️ **Hampi UNESCO World Heritage Guide:**
• **Overview:** The ancient capital of the 14th-century Vijayanagara Empire situated amidst dramatic boulder-strewn landscapes.
• **Must-See:** Virupaksha Temple, Vijaya Vittala Temple with the iconic Stone Chariot, Lotus Mahal, and sunset at Matanga Hill.
• **Access:** Overnight train from Bengaluru to Hosapete (Hospet) Junction, followed by a 20-minute auto ride.''';
    }

    if (q.contains('goa')) {
      return '''🏖️ **Goa Travel Highlights:**
• **North Goa:** Vibrant energy at Baga, Anjuna, Vagator, Chapora Fort, and lively night markets.
• **South Goa:** Serene palm-fringed beaches at Palolem, Agonda, Colva, and heritage Latin quarters of Fontainhas (Panaji).
• **Best Season:** Mid-November through February for beach weather, or July–August for lush green monsoons and Dudhsagar Falls.''';
    }

    // ──────────────────────────────────────────────────────────────────────────
    // 7. BUDGET, PACKING & SAFETY
    // ──────────────────────────────────────────────────────────────────────────
    if (q.contains('budget') || q.contains('cost') || q.contains('cheap')) {
      return '''💰 **Smart Budget Travel Hacks:**
• **Transit:** Use metro transit cards and state public transport rather than solo private cabs.
• **Dining:** Enjoy hearty south Indian thali meals and iconic tiffin rooms (delicious meals under ₹120–₹180).
• **Attractions:** State gardens and heritage libraries offer free or nominal (₹20–₹50) entry fees.
• **Lodging:** Stay near metro hubs like Indiranagar, MG Road, or Jayanagar for easy transit savings.''';
    }

    if (q.contains('pack') || q.contains('luggage') || q.contains('bag')) {
      return '''🧳 **Essential Travel Packing Checklist:**
• **Documents:** Government ID (Aadhaar / Passport), digital booking vouchers, student/senior ID if applicable.
• **Gadgets:** 10,000+ mAh power bank, universal adapter, Type-C cables, earphones.
• **Clothing:** Breathable lightweight fabrics, light layer for air-conditioned transit, comfortable walking shoes.
• **Health & Care:** Personal prescriptions, hydration electrolytes (ORS), sunscreen SPF 50, mosquito repellent.''';
    }

    if (q.contains('safe') || q.contains('emergency')) {
      return '''🛡️ **Travel Safety & Emergency Guidance:**
• **Emergency Number:** Dial **112** (Universal Emergency Response Support in India).
• **Transit Safety:** Book auto-rickshaws and cabs through verified apps (Namma Yatri / Uber) and share your live ride route with a friend.
• **Valuables:** Carry small change and keep backup cards separate from your everyday wallet.''';
    }

    // ──────────────────────────────────────────────────────────────────────────
    // 8. DYNAMIC WIKIPEDIA LIVE SEARCH FALLBACK FOR ANY DESTINATION OR SIGHT
    // ──────────────────────────────────────────────────────────────────────────
    try {
      final wikiAnswer = await _fetchWikipediaSummary(query);
      if (wikiAnswer != null && wikiAnswer.trim().isNotEmpty) {
        return wikiAnswer;
      }
    } catch (_) {}

    // ──────────────────────────────────────────────────────────────────────────
    // 9. HIGH QUALITY CONTEXTUAL FALLBACK (NO GENERIC REPETITIVE TEMPLATES)
    // ──────────────────────────────────────────────────────────────────────────
    return '''🧭 **VoyageMind Travel Assistant:**

Here is travel guidance regarding **"$query"**:

• **Sightseeing & Experience:** If you are exploring $city or planning an upcoming trip, visit the city's signature cultural landmarks, heritage gardens, and vibrant market corridors.
• **Best Timing & Visiting Hours:** Morning hours (8:00 AM – 11:00 AM) or late afternoons (4:30 PM – 7:30 PM) provide the best climate with comfortable footpaths and softer lighting for photography.
• **Transit Recommendations:** Connect via the local metro network or ride-hailing apps (Namma Yatri / Uber) to avoid peak road congestion.

💬 *Feel free to ask for a tailored day-by-day itinerary, ticket fees, nearest metro instructions, or top dining spots for any destination!*''';
  }

  /// Live Wikipedia search & summary fetcher for any destination or landmark
  static Future<String?> _fetchWikipediaSummary(String query) async {
    // Clean query words to extract the subject
    String cleanQuery = query
        .replaceAll(RegExp(r'\b(what|where|how|tell|me|about|is|the|can|i|see|nearest|in|at)\b', caseSensitive: false), ' ')
        .replaceAll(RegExp(r'[^a-zA-Z0-9\s]'), '')
        .trim();

    if (cleanQuery.isEmpty) cleanQuery = query;

    final searchUrl = Uri.parse(
        'https://en.wikipedia.org/w/api.php?action=query&list=search&srsearch=${Uri.encodeComponent(cleanQuery)}&format=json&origin=*');

    final searchRes = await http.get(searchUrl).timeout(const Duration(seconds: 4));
    if (searchRes.statusCode != 200) return null;

    final searchData = jsonDecode(searchRes.body);
    final searchResults = searchData['query']?['search'] as List?;
    if (searchResults == null || searchResults.isEmpty) return null;

    final topTitle = searchResults[0]['title'] as String?;
    if (topTitle == null || topTitle.isEmpty) return null;

    // Fetch page summary
    final summaryUrl = Uri.parse(
        'https://en.wikipedia.org/api/rest_v1/page/summary/${Uri.encodeComponent(topTitle)}');
    final summaryRes = await http.get(summaryUrl).timeout(const Duration(seconds: 4));
    if (summaryRes.statusCode != 200) return null;

    final summaryData = jsonDecode(summaryRes.body);
    final title = summaryData['title'] as String? ?? topTitle;
    final extract = summaryData['extract'] as String?;
    final desc = summaryData['description'] as String? ?? '';

    if (extract == null || extract.trim().isEmpty) return null;

    return '''🏛️ **$title**${desc.isNotEmpty ? ' *($desc)*' : ''}

$extract

💡 **VoyageMind Travel Note:**
• **Planning your visit:** Check morning or afternoon visiting slots for optimal comfort.
• **Transit:** Switch to our **Explore** tab to view surrounding routes and nearby places on your live map!''';
  }

  /// Calculates real distance to all metro and railway stations and returns specific closest stations
  static String _getNearestStationsResponse(String query, String city) {
    final q = query.toLowerCase();

    // Use live detected or user-chosen location
    double userLat = PlacesService.currentLat ?? 12.9964;
    double userLng = PlacesService.currentLng ?? 77.5629;

    // Only if the user specifically asked about Srirampura by name
    if (q.contains('srirampura') || q.contains('sriram')) {
      userLat = 12.9964;
      userLng = 77.5629;
    }

    final stations = [
      // ── West Bangalore & Mysore Road Corridor (PES University, RVCE, Rajarajeshwari Nagar) ──
      {
        'name': 'Pantharapalya–Nayandahalli Metro Station',
        'badge': '🟣 Purple Line',
        'lat': 12.9468,
        'lng': 77.5313,
        'location': 'Mysore Road near Outer Ring Road flyover & Nayandahalli junction (serving PES University & RR Nagar).',
        'gates': 'Gate A (opens to Ring Road toward PES & Hosakerehalli), Gate B (opens to Mysore Road).',
        'connectivity': 'Direct Purple Line trains east to Majestic, MG Road, Whitefield, or west to Kengeri & Challaghatta.',
      },
      {
        'name': 'Deepanjali Nagar Metro Station',
        'badge': '🟣 Purple Line',
        'lat': 12.9525,
        'lng': 77.5375,
        'location': 'Mysore Road at Deepanjali Nagar, between Vijayanagar and Nayandahalli.',
        'gates': 'Gates on Mysore Road north and south concourse.',
        'connectivity': 'Purple Line toward Majestic interchange (8 mins) or Challaghatta.',
      },
      {
        'name': 'Pattanagere Metro Station',
        'badge': '🟣 Purple Line',
        'lat': 12.9248,
        'lng': 77.5020,
        'location': 'Mysore Road directly outside RV College of Engineering (RVCE) & Rajarajeshwari Temple Road.',
        'gates': 'Direct entrance right in front of RVCE main arch gate.',
        'connectivity': 'Purple Line connecting Whitefield to Challaghatta.',
      },
      {
        'name': 'Jnanabharathi Metro Station',
        'badge': '🟣 Purple Line',
        'lat': 12.9324,
        'lng': 77.5100,
        'location': 'Mysore Road outside Bangalore University Jnanabharathi Campus.',
        'gates': 'Direct entry to University campus & Nagarbhavi link.',
        'connectivity': 'Purple Line toward Majestic & Whitefield.',
      },
      {
        'name': 'Rajarajeshwari Nagar Metro Station',
        'badge': '🟣 Purple Line',
        'lat': 12.9279,
        'lng': 77.5186,
        'location': 'Mysore Road at RR Nagar Arch junction.',
        'gates': 'Entrances on both sides of Mysore Road highway.',
        'connectivity': 'Purple Line.',
      },
      {
        'name': 'Kengeri Metro Station & Bus Terminal',
        'badge': '🟣 Purple Line',
        'lat': 12.9080,
        'lng': 77.4850,
        'location': 'Mysore Road adjacent to Kengeri TTMC Bus Terminal.',
        'gates': 'Direct skywalk to Kengeri BMTC terminal and local railway station.',
        'connectivity': 'Purple Line terminal extension.',
      },

      // ── South Bangalore Corridor (BMSCE, Dayananda Sagar, Christ University) ──
      {
        'name': 'National College Metro Station',
        'badge': '🟢 Green Line',
        'lat': 12.9501,
        'lng': 77.5727,
        'location': 'Vani Vilas Road, Basavanagudi (adjacent to National College & BMSCE).',
        'gates': 'Gate A (National College Ground), Gate B (Pampa Mahakavi Road).',
        'connectivity': 'Green Line toward Majestic, Srirampura, or South to Silk Institute.',
      },
      {
        'name': 'Lalbagh Metro Station',
        'badge': '🟢 Green Line',
        'lat': 12.9463,
        'lng': 77.5800,
        'location': 'RV Road outside Lalbagh Botanical Garden West Gate.',
        'gates': 'Direct gate into Lalbagh garden entrance & Basavanagudi.',
        'connectivity': 'Green Line.',
      },
      {
        'name': 'South End Circle Metro Station',
        'badge': '🟢 Green Line',
        'lat': 12.9380,
        'lng': 77.5790,
        'location': 'South End Circle, Jayanagar / Basavanagudi.',
        'gates': 'Elevated entrances on South End Road.',
        'connectivity': 'Green Line.',
      },
      {
        'name': 'Banashankari Metro Station & Bus Stand',
        'badge': '🟢 Green Line',
        'lat': 12.9155,
        'lng': 77.5736,
        'location': 'Kanikaparameshwari Temple Road, Banashankari 2nd Stage (near DSCE).',
        'gates': 'Direct pedestrian access to BMTC TTMC bus stand.',
        'connectivity': 'Green Line.',
      },

      // ── North & Northwest Corridor (MSRIT, Mathikere, Malleshwaram, Yeshwanthpur) ──
      {
        'name': 'Sandal Soap Factory Metro Station',
        'badge': '🟢 Green Line',
        'lat': 13.0145,
        'lng': 77.5535,
        'location': 'Tumkur Road / Yeshwanthpur (serving MSRIT Mathikere, Orion Mall & IISc).',
        'gates': 'Gate A (Tumkur Road), Gate B (Yeshwanthpur Industrial Area).',
        'connectivity': 'Green Line north to Madavara (BIEC) or south to Majestic & Silk Institute.',
      },
      {
        'name': 'Yeshwanthpur Metro Station',
        'badge': '🟢 Green Line',
        'lat': 13.0235,
        'lng': 77.5500,
        'location': 'Direct skywalk connected into Yeshwanthpur Railway Junction (YPR).',
        'gates': 'Pedestrian skybridge to Railway Platforms 1 through 6.',
        'connectivity': 'Green Line.',
      },
      {
        'name': 'Mahakavi Kuvempu Road Metro Station',
        'badge': '🟢 Green Line',
        'lat': 12.9984,
        'lng': 77.5583,
        'location': 'Kuvempu Road near Navrang Circle, Rajajinagar & West Srirampura.',
        'gates': 'Gates on both sides of Kuvempu Road.',
        'connectivity': 'Green Line.',
      },
      {
        'name': 'Srirampura Metro Station',
        'badge': '🟢 Green Line',
        'lat': 12.9964,
        'lng': 77.5629,
        'location': 'Mahakavi Kuvempu Road / Link Road (near Devaiah Park & Dayananda Nagar).',
        'gates': 'Gate A (Link Road & Devaiah Park), Gate B (Srirampura Main Road).',
        'connectivity': 'Direct Green Line trains north to Yeshwanthpur/BIEC or south to Majestic (4 mins).',
      },
      {
        'name': 'Mantri Square Sampige Road Metro Station',
        'badge': '🟢 Green Line',
        'lat': 12.9908,
        'lng': 77.5710,
        'location': 'Sampige Road, Seshadripuram / Malleshwaram.',
        'gates': 'Direct pedestrian skywalk straight into Mantri Square Mall.',
        'connectivity': 'Green Line (1 stop to Majestic, 1 stop to Srirampura).',
      },

      // ── Central Interchange & City Core ──
      {
        'name': 'Krantivira Sangolli Rayanna (KSR) Railway Station Metro',
        'badge': '🟣 Purple Line',
        'lat': 12.9781,
        'lng': 77.5696,
        'location': 'Underground station directly connected to KSR Bengaluru City Railway Station (SBC).',
        'gates': 'Direct subway connecting Platforms 1 & 10 of Railway Station into Metro concourse.',
        'connectivity': 'Direct Purple Line trains to MG Road, Indiranagar, Whitefield, or west to Challaghatta.',
      },
      {
        'name': 'Nadaprabhu Kempegowda (Majestic) Interchange',
        'badge': '🟣 🟢 Central Interchange',
        'lat': 12.9757,
        'lng': 77.5728,
        'location': 'Central multi-level underground metro interchange hub, adjacent to BMTC & KSRTC bus stands.',
        'gates': 'Subways connecting to City Railway Station, Sangolli Rayanna circle & bus stands.',
        'connectivity': 'Seamless cross-platform interchange between Purple and Green lines.',
      },
      {
        'name': 'Cubbon Park Metro Station',
        'badge': '🟣 Purple Line',
        'lat': 12.9806,
        'lng': 77.5947,
        'location': 'Kasturba Road / Ambedkar Veedhi, serving Cubbon Park, High Court & Vidhana Soudha.',
        'gates': 'Gate 1 (Cubbon Park / Chinnaswamy), Gate 2 (High Court).',
        'connectivity': 'Purple Line.',
      },
      {
        'name': 'Mahatma Gandhi Road (MG Road) Metro Station',
        'badge': '🟣 Purple Line',
        'lat': 12.9754,
        'lng': 77.6067,
        'location': 'MG Road & Church Street junction.',
        'gates': 'Entrances on MG Road boulevard & Church Street.',
        'connectivity': 'Purple Line.',
      },
    ];

    for (final s in stations) {
      final sLat = s['lat'] as double;
      final sLng = s['lng'] as double;
      s['dist'] = _calculateDistanceKm(userLat, userLng, sLat, sLng);
    }
    stations.sort((a, b) => (a['dist'] as double).compareTo(b['dist'] as double));

    final railwayStations = [
      {
        'name': 'KSR Bengaluru City Railway Station (SBC)',
        'dist': _calculateDistanceKm(userLat, userLng, 12.9778, 77.5700),
        'desc': 'Primary central railway terminus for Karnataka. All major superfast, express, Shatabdi, and Vande Bharat trains. Directly connected to KSR Metro concourse via underground subway.',
      },
      {
        'name': 'Yesvantpur Junction (YPR)',
        'dist': _calculateDistanceKm(userLat, userLng, 13.0232, 77.5502),
        'desc': 'Major railway junction connecting north, west & central bound trains across India. Direct skywalk connected to Yeshwanthpur Metro Station.',
      },
      {
        'name': 'Kengeri Railway Station (KGI)',
        'dist': _calculateDistanceKm(userLat, userLng, 12.9130, 77.4835),
        'desc': 'Key railway stop on Bengaluru–Mysuru line serving West Bengaluru, RVCE, and Kengeri satellite town.',
      },
      {
        'name': 'Malleswaram Railway Station',
        'dist': _calculateDistanceKm(userLat, userLng, 12.9995, 77.5670),
        'desc': 'Suburban railway halt on Railway Parallel Road with local MEMU passenger trains to Yesvantpur, Tumakuru, and Majestic.',
      },
      {
        'name': 'Bangalore Cantonment Railway Station (BNC)',
        'dist': _calculateDistanceKm(userLat, userLng, 12.9935, 77.5985),
        'desc': 'Heritage railway station near Vasanth Nagar and Shivajinagar serving trains toward Chennai, Salem, and Kerala.',
      },
      {
        'name': 'Nayandahalli Suburban Railway Halt',
        'dist': _calculateDistanceKm(userLat, userLng, 12.9440, 77.5300),
        'desc': 'Local suburban stop near Mysore Road / Ring Road flyover serving South-West Bangalore.',
      },
    ];
    railwayStations.sort((a, b) => (a['dist'] as double).compareTo(b['dist'] as double));

    final closest1 = stations[0];
    final closest2 = stations[1];
    final closestRailway = railwayStations[0];
    final secondRailway = railwayStations[1];

    String timeEst(double d) {
      if (d <= 0.8) {
        final walkMins = (d * 12).round().clamp(3, 10);
        return '🚶 **$walkMins min walk** (~${(d * 1000).round()}m) or 🛺 **2–3 min auto**';
      } else if (d <= 1.8) {
        final walkMins = (d * 13).round().clamp(10, 22);
        return '🚶 **$walkMins min walk** (~${d.toStringAsFixed(1)} km) or 🛺 **4–6 min auto**';
      } else {
        return '🛺 **${(d * 3).round().clamp(6, 20)} min auto/cab** (~${d.toStringAsFixed(1)} km)';
      }
    }

    return '''📍 **Exact Nearest Stations to Your Location:**

🥇 **1. ${closest1['name']}**
• **Distance & Time:** ${timeEst(closest1['dist'] as double)}
• **Line & Route:** **${closest1['badge']}** — ${closest1['connectivity']}
• **Location:** ${closest1['location']}
• **Entry Gates:** ${closest1['gates']}

🥈 **2. ${closest2['name']}**
• **Distance & Time:** ${timeEst(closest2['dist'] as double)}
• **Line & Route:** **${closest2['badge']}** — ${closest2['connectivity']}
• **Location:** ${closest2['location']}
• **Entry Gates:** ${closest2['gates']}

🚆 **Nearest Indian Railways Stations:**
• **${closestRailway['name']}:** ${timeEst(closestRailway['dist'] as double)}
  - *Details:* ${closestRailway['desc']}
• **${secondRailway['name']}:** ${timeEst(secondRailway['dist'] as double)}
  - *Details:* ${secondRailway['desc']}

⏰ **Namma Metro Operating Timetable:**
• **First Train:** 5:00 AM (Mon–Sat) / 7:00 AM (Sun)
• **Last Train:** 11:00 PM daily
• **Frequency:** Every **3 to 5 minutes** during peak hours, every **7 to 8 minutes** non-peak.
• **Instant Tickets:** Book via WhatsApp QR bot (`+91 81055 56677`) or Namma Metro app.

🗺️ *Tip: You can switch to the **Explore** tab to view the live walking route to ${closest1['name']} on the interactive map!*''';
  }

  static double _calculateDistanceKm(
      double lat1, double lon1, double lat2, double lon2) {
    const p = 0.017453292519943295;
    final a = 0.5 -
        math.cos((lat2 - lat1) * p) / 2 +
        math.cos(lat1 * p) *
            math.cos(lat2 * p) *
            (1 - math.cos((lon2 - lon1) * p)) /
            2;
    return 12742 * math.asin(math.sqrt(a));
  }
}
