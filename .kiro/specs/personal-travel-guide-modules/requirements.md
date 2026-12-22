# Requirements Document

## Introduction

The Personal Travel Guide is an AI-powered Flutter mobile application that serves as an intelligent travel companion. The application enables users to query location history and cultural information using text or photos via the Gemini multimodal API, discover nearby points of interest via Google Maps and Google Places, plan complete multi-stop trips with cost estimates, translate content in real time across 15+ languages, and save trips, places, and AI responses for later retrieval. User identity and data persistence are managed through Supabase Auth and Supabase Database, with offline caching for core features. A backend proxy server (FastAPI or Node.js) secures all third-party API keys.

## Glossary

- **App**: The Personal Travel Guide Flutter mobile application.
- **User**: An authenticated person using the App on a mobile device.
- **AI Assistant**: The Gemini multimodal API integration that processes text and image queries to return location history and cultural information.
- **Query**: A text message or photo submitted by the User to the AI Assistant.
- **AI Response**: The structured answer returned by the AI Assistant for a given Query.
- **Places Service**: The Google Maps and Google Places API integration that returns nearby place results.
- **Place**: A physical location (restaurant, hotel, attraction, or transport hub) returned by the Places Service.
- **Trip Planner**: The module that accepts a source, destination, optional waypoints, and transport modes to generate a complete travel route with stops and cost estimates.
- **Trip**: A saved travel itinerary consisting of source, destination, waypoints, stops, selected transport mode, and cost estimate.
- **Translator**: The translation module powered by Google Translate API or LibreTranslate that converts text between languages.
- **Offline Cache**: The local device storage layer that persists AI Responses, saved Places, saved Trips, and search history for use without an internet connection.
- **Supabase Auth**: The Supabase authentication service managing User registration, login, and session tokens.
- **Supabase DB**: The Supabase PostgreSQL database storing User profiles, saved Places, saved Trips, and saved AI Responses.
- **Proxy Server**: The FastAPI or Node.js backend service that proxies requests to third-party APIs, keeping API keys out of the client bundle.
- **Riverpod**: The state management library used throughout the App.
- **Session**: An authenticated user session maintained by Supabase Auth.

---

## Requirements

### Requirement 1 — User Authentication and Profile

**User Story:** As a traveler, I want to create an account and log in securely, so that my saved places, trips, and AI responses are tied to my identity and accessible across devices.

#### Acceptance Criteria

1. THE App SHALL provide a registration screen that accepts an email address and a password of at least 8 characters before creating a new account via Supabase Auth.

2. WHEN a User submits valid registration credentials, THE App SHALL create a Supabase Auth account and a corresponding user profile record in Supabase DB within 5 seconds.

3. IF a User submits a registration email that already exists in Supabase Auth, THEN THE App SHALL display an inline error message stating the email is already registered without clearing the password field.

4. WHEN a User submits valid login credentials, THE App SHALL authenticate via Supabase Auth, store the Session token securely in device keychain/keystore, and navigate to the home screen within 3 seconds.

5. IF a User submits incorrect login credentials, THEN THE App SHALL display an inline error message and increment a failed-attempt counter; WHEN the failed-attempt counter reaches 5, THE App SHALL disable the login form for 60 seconds and display a countdown timer.

6. THE App SHALL support password reset by sending a reset link to the User's registered email address via Supabase Auth within 10 seconds of the reset request.

7. WHEN a User is authenticated, THE App SHALL display a profile screen showing the User's email address, display name, and account creation date retrieved from Supabase DB.

8. WHEN a User updates the display name on the profile screen, THE App SHALL persist the change to Supabase DB within 3 seconds and reflect the updated name in the profile screen.

9. WHEN a User logs out, THE App SHALL invalidate the Session token in Supabase Auth, clear the Session from device storage, and navigate to the login screen.

10. WHILE a valid Session exists on device startup, THE App SHALL restore the authenticated state and navigate directly to the home screen without requiring re-login.

---

### Requirement 2 — AI Location Q&A (Text and Photo)

**User Story:** As a traveler, I want to ask questions about a location using text or a photo, so that I receive contextual history and cultural information about where I am or where I am going.

#### Acceptance Criteria

1. THE App SHALL provide a query input screen with a text field and a camera/gallery button for submitting text Queries, image Queries, or combined text-and-image Queries to the AI Assistant via the Proxy Server.

2. WHEN a User submits a text-only Query, THE App SHALL forward the text to the Proxy Server, which SHALL relay it to the Gemini multimodal API, and THE App SHALL display the AI Response within 10 seconds.

3. WHEN a User submits an image-only Query by capturing a photo or selecting one from the gallery, THE App SHALL encode the image as base64, forward it with a default contextual prompt to the Proxy Server, which SHALL relay it to the Gemini multimodal API, and THE App SHALL display the AI Response within 15 seconds.

4. WHEN a User submits a combined text-and-image Query, THE App SHALL forward both the text and the encoded image to the Proxy Server in a single request, which SHALL relay them to the Gemini multimodal API, and THE App SHALL display the AI Response within 15 seconds.

5. WHILE an AI Response is being fetched, THE App SHALL display a loading indicator and disable the query submit button to prevent duplicate submissions.

6. IF the Proxy Server returns an error or the Gemini API request times out after 15 seconds, THEN THE App SHALL display an error message describing the failure and provide a retry button without clearing the Query input.

7. THE App SHALL display each AI Response in a scrollable card that preserves Markdown formatting (headings, bold, lists) returned by the Gemini API.

8. WHEN an AI Response is displayed, THE App SHALL provide a save button; WHEN the save button is tapped, THE App SHALL persist the Query text, image reference (if any), and AI Response text to Supabase DB under the authenticated User's account within 3 seconds.

9. THE App SHALL maintain an in-session query history list showing the last 20 Queries and their AI Responses, ordered newest first, accessible from the query screen without a network call.

10. WHILE the device has no internet connectivity, THE App SHALL serve the last 20 AI Responses from the Offline Cache and display a banner indicating cached results are shown.

---

### Requirement 3 — Nearby Recommendations

**User Story:** As a traveler, I want to see nearby restaurants, hotels, attractions, and transport options, so that I can quickly find relevant places at my current or searched location.

#### Acceptance Criteria

1. THE App SHALL provide a recommendations screen that displays nearby Places grouped into four categories: restaurants, hotels, attractions, and transport hubs, retrieved from the Places Service via the Proxy Server.

2. WHEN the recommendations screen is opened and location permission has been granted, THE App SHALL obtain the device's current GPS coordinates via the geolocator package and request nearby Places within a default radius of 1000 meters from the Places Service within 5 seconds.

3. IF location permission has not been granted, THEN THE App SHALL display a permission-request dialog explaining why location access is needed; IF the User denies permission, THEN THE App SHALL allow the User to enter a location manually via a search field.

4. WHEN a User changes the search radius using a provided slider (range: 500 m to 10 000 m in 500 m increments), THE App SHALL re-fetch nearby Places from the Places Service for the updated radius within 5 seconds.

5. WHEN a User selects a Place from the recommendations list, THE App SHALL display a detail screen showing the Place's name, address, rating, opening hours, and a Google Maps embedded preview.

6. THE App SHALL render the Google Maps embedded preview on the Place detail screen using the google_maps_flutter package centered on the Place's coordinates with a map pin.

7. WHEN a User taps a save button on a Place detail screen, THE App SHALL persist the Place's Places Service ID, name, address, coordinates, and category to Supabase DB under the authenticated User's account within 3 seconds.

8. IF the Places Service returns zero results for a given location and radius, THEN THE App SHALL display an empty-state message suggesting the User increase the search radius or try a different location.

9. WHILE the device has no internet connectivity, THE App SHALL display the most recently cached Places list from the Offline Cache for the last searched location and display a banner indicating cached results are shown.

10. THE App SHALL display a maximum of 20 Places per category per request, sorted by distance ascending from the searched location.

---

### Requirement 4 — Trip Planner

**User Story:** As a traveler, I want to plan a complete trip from a starting point to a destination with stops and transport options, so that I have a ready-made itinerary with cost estimates before I travel.

#### Acceptance Criteria

1. THE App SHALL provide a trip planner screen with input fields for a source location, a destination location, and an optional list of up to 10 intermediate waypoints, each resolved to coordinates via the Places Service.

2. THE App SHALL provide a transport mode selector with the following options: walking, cycling, driving, and public transit; THE App SHALL require exactly one transport mode to be selected before generating a Trip.

3. WHEN a User taps "Generate Trip" with a valid source and destination, THE App SHALL request a route from the Google Maps Directions API via the Proxy Server and render the polyline route on a full-screen google_maps_flutter map within 8 seconds.

4. THE App SHALL display a trip summary card beneath the map showing total distance in kilometers, estimated travel duration in hours and minutes, number of stops, and a cost estimate in the User's local currency.

5. WHEN waypoints are provided, THE App SHALL include each waypoint in the Directions API request and display an ordered stop list on the trip summary card, with the stop name and estimated arrival time for each stop.

6. THE App SHALL calculate cost estimates using the following rules: walking and cycling trips show 0 cost; driving trips compute fuel cost as (distance_km / 12) × current_fuel_price_per_liter where the fuel price is a User-configurable value defaulting to 1.50 USD/liter; public transit trips display "Varies — check local transit fares".

7. WHEN a User taps "Save Trip" on the trip summary screen, THE App SHALL persist the source, destination, waypoints, transport mode, route polyline, total distance, estimated duration, and cost estimate to Supabase DB under the authenticated User's account within 3 seconds.

8. IF the Directions API returns no route for the selected source, destination, and transport mode combination, THEN THE App SHALL display an error message naming the unsupported combination and prompt the User to change the transport mode or adjust the waypoints.

9. WHEN a User opens the saved trips list, THE App SHALL retrieve all saved Trips from Supabase DB for the authenticated User, ordered by creation date descending, and display each Trip's name (source → destination), transport mode icon, and total distance.

10. WHILE the device has no internet connectivity, THE App SHALL load previously cached saved Trips from the Offline Cache and display a banner indicating offline mode is active.

---

### Requirement 5 — Real-Time Translation

**User Story:** As a traveler, I want to translate text between languages in real time, so that I can communicate and understand content in countries where I do not speak the local language.

#### Acceptance Criteria

1. THE App SHALL provide a translation screen with a source text input field, a source language selector, a target language selector, and a translated text display area.

2. THE App SHALL support a minimum of 15 languages in both the source and target language selectors, including: English, Spanish, French, German, Italian, Portuguese, Japanese, Chinese (Simplified), Korean, Arabic, Hindi, Russian, Dutch, Turkish, and Thai.

3. WHEN a User selects a source language and target language and enters text of at least 1 character in the source field, THE App SHALL send the text and language pair to the Proxy Server, which SHALL relay it to Google Translate API or LibreTranslate, and THE App SHALL display the translated result within 3 seconds.

4. THE App SHALL provide a language auto-detect option in the source language selector; WHEN auto-detect is selected, THE App SHALL pass a language detection request to the translation service and display the detected language label above the translated result.

5. WHEN a User taps the swap button between the source and target language selectors, THE App SHALL swap the selected languages and, if the translated text area is non-empty, re-translate the current source text with the swapped language pair within 3 seconds.

6. THE App SHALL provide a copy-to-clipboard button on the translated text display area; WHEN tapped, THE App SHALL copy the translated text to the device clipboard and display a brief confirmation snackbar.

7. IF the translation service returns an error or times out after 5 seconds, THEN THE App SHALL display an inline error message and provide a retry button without clearing the source text field.

8. WHERE the device supports text-to-speech, THE App SHALL provide a speaker icon on the translated text display area; WHEN tapped, THE App SHALL read aloud the translated text using the device's text-to-speech engine at the target language's locale.

9. THE App SHALL maintain a translation history list of the last 50 translations in the current session, stored in Riverpod state, accessible from the translation screen without a network call.

10. WHILE the device has no internet connectivity and LibreTranslate is configured as the translation provider, THE App SHALL display a connectivity error banner and disable the translation input field until connectivity is restored.

---

### Requirement 6 — Offline Caching

**User Story:** As a traveler, I want the app to work with limited or no internet connectivity for basic features, so that I can access essential travel information even in areas with poor network coverage.

#### Acceptance Criteria

1. THE App SHALL cache the last 20 AI Responses, the last searched nearby Places list, all saved Trips, and all saved Places to local device storage using the Offline Cache upon each successful network response.

2. WHEN the device transitions from online to offline, THE App SHALL detect the connectivity change within 5 seconds using a network connectivity listener and display a persistent offline mode banner on all affected screens.

3. WHEN the device transitions from offline to online, THE App SHALL remove the offline mode banner, sync any locally created or modified records to Supabase DB within 10 seconds, and refresh the active screen's data from the network.

4. WHILE in offline mode, THE App SHALL serve the AI Query history screen, saved Places list, and saved Trips list entirely from the Offline Cache without displaying loading indicators that imply network activity.

5. THE App SHALL store Offline Cache data in the device's application-scoped storage directory so that cached data persists across App restarts and is not accessible to other applications.

6. THE App SHALL limit the Offline Cache size to a maximum of 50 MB; WHEN the cache reaches 50 MB, THE App SHALL evict the oldest cached entries first (LRU eviction) until cache size falls below 40 MB.

7. IF a User attempts to perform an action while offline that requires a live network request (such as submitting a new Query or fetching new nearby Places), THEN THE App SHALL display an informative message stating the action requires connectivity and is unavailable offline, without crashing or navigating away.

8. THE App SHALL encrypt all data written to the Offline Cache using AES-256 encryption, keyed to the authenticated User's Supabase Auth UID stored in the device keychain/keystore.

9. WHEN a User logs out, THE App SHALL purge all Offline Cache data associated with that User's Supabase Auth UID from device storage.

10. THE App SHALL expose a "Clear Cache" option in the User profile screen; WHEN tapped and confirmed, THE App SHALL delete all Offline Cache entries for the authenticated User and display a confirmation message stating the cache has been cleared.

---

### Requirement 7 — Saved Content Management

**User Story:** As a traveler, I want to view, organize, and delete my saved places, trips, and AI responses, so that I can manage my personal travel library and avoid clutter.

#### Acceptance Criteria

1. THE App SHALL provide a saved content screen with three tabs: Saved Places, Saved Trips, and Saved AI Responses, each populated from Supabase DB for the authenticated User.

2. WHEN a User opens the Saved Places tab, THE App SHALL retrieve all saved Places from Supabase DB and display each entry with the Place's name, category icon, address, and saved date, ordered by saved date descending.

3. WHEN a User opens the Saved Trips tab, THE App SHALL retrieve all saved Trips from Supabase DB and display each entry with the source and destination names, transport mode icon, total distance, and saved date, ordered by saved date descending.

4. WHEN a User opens the Saved AI Responses tab, THE App SHALL retrieve all saved AI Responses from Supabase DB and display each entry with a truncated Query preview (first 80 characters), saved date, and a thumbnail if an image was included in the Query.

5. WHEN a User taps a saved Place entry, THE App SHALL navigate to the Place detail screen pre-populated with the stored Place data without issuing a new Places Service request.

6. WHEN a User taps a saved Trip entry, THE App SHALL navigate to the trip summary screen and re-render the route polyline on the map using the stored polyline data without issuing a new Directions API request.

7. WHEN a User long-presses or swipes a saved content entry, THE App SHALL reveal a delete option; WHEN delete is confirmed, THE App SHALL remove the entry from Supabase DB and the Offline Cache within 3 seconds and update the list immediately.

8. THE App SHALL support multi-select deletion on the saved content screen; WHEN a User selects two or more entries and taps "Delete Selected", THE App SHALL display a confirmation dialog stating how many items will be deleted before executing the deletion.

9. IF a Supabase DB retrieval request fails, THEN THE App SHALL fall back to the Offline Cache data and display a banner indicating the data may not reflect the latest changes.

10. THE App SHALL display an empty-state illustration and message on each tab when no saved content exists for that category, with a call-to-action button navigating the User to the relevant feature screen.
