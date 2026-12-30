# Store Location Picker Refinement TODO

This checklist tracks the remaining work for selecting store locations after a receipt or price-tag scan.

## Current Behavior

- [x] Extract an optional store address from the AI receipt response.
- [x] Geocode the extracted receipt address and use it as the initial map location.
- [x] Show the extracted address as an address candidate in the picker.
- [x] Rank nearby saved-store candidates against the extracted address.
- [x] Allow the user to choose an extracted address or a saved-store candidate.
- [x] Capture total paid separately from unit price.
- [x] Support decimal quantities and weights such as pounds and grams.
- [x] Open a store location picker after a successful scan.
- [x] Start the map at the extracted coordinates or current device position.
- [x] Allow the user to drag the map and select the center-point location.
- [x] Resolve and display the selected address with reverse geocoding.
- [x] Return selected coordinates and address to the scan form.
- [x] Load nearby saved stores from `/api/v1/stores/nearby`.
- [x] Show nearby saved stores as clickable map markers.
- [x] Support tapping any map location to select coordinates.
- [x] Preserve the map's center-pin workflow.

## Marker and Store Selection

- [ ] Integrate Google Places lookup for tapped store locations.
- [ ] Extract place name and formatted address from Google Places place details.
- [ ] Extract place latitude, longitude, and place ID for exact store selection.
- [ ] Reverse geocode only as a fallback when Places cannot find a nearby store.
- [ ] Search nearby Places candidates when the map tap or marker coordinate is selected.
- [ ] Match the closest place in the store category to the tapped coordinate.
- [ ] Return the place name, formatted address, coordinates, and place ID to the picker.
- [ ] Keep the Google Places API key in the backend rather than exposing it in the Flutter app.
- [ ] Add Spring Boot endpoints for nearby Places search and place-details lookup.
- [ ] Enable and restrict Google Places APIs in Google Cloud Console.
- [ ] Add Android and iOS API-key restrictions for the Flutter app if a client-side key is unavoidable.
- [ ] Persist Google place ID alongside the ShareCart Store record to support deduplication.
- [ ] Store a normalized display name and formatted address from the Places result.
- [ ] Define the fallback behavior when a place is not found near the selected coordinate.
- [ ] Prevent a generic street address from overriding an exact store name.
- [ ] Add loading, timeout, and API-error states for Places requests.
- [ ] Replace or supplement database-only pins with validated Google Places store results.
- [ ] Prevent pins that were created from incorrect or stale receipt locations.
- [ ] Define whether pins represent exact store entrances or database coordinates.
- [ ] Deduplicate repeated stores returned by the backend.
- [ ] Filter out records with missing or invalid latitude/longitude values.
- [ ] Limit markers to the visible map area instead of always showing the nearest 10 database records.
- [ ] Reload or update markers as the user pans the map.
- [ ] Add a minimum distance check before creating a new store record.
- [ ] Improve marker icons to distinguish verified stores, saved stores, and the selected location.
- [ ] Add a clear store name and address label for every marker.
- [ ] Display nearby stores in a bottom list alongside the map for easier selection.

## Store Name Refinement

- [ ] Pre-fill the store name from the selected marker.
- [ ] Prevent an address from incorrectly becoming the store name after manual taps.
- [ ] Ask the user to confirm or edit the store name after marker selection.
- [ ] Support searching for a store by name.
- [ ] Match OCR store names to the nearest existing store.
- [ ] Detect possible store-name/address mismatches and warn the user.
- [ ] Prevent blank or placeholder store names.

## Location Accuracy

- [ ] Prefer an exact place coordinate when a Google Places result is selected.
- [ ] Use an address geocoder fallback for places without coordinates.
- [ ] Decide whether coordinate selection should represent the store entrance or the scan position.
- [ ] Recalculate coordinates when the user drags the center pin.
- [ ] Cancel stale reverse-geocoding responses after newer selections.
- [ ] Add loading and retry states for reverse geocoding.
- [ ] Add a clear message when reverse geocoding cannot determine an address.
- [ ] Validate latitude/longitude ranges before confirming price data.

## Map Interaction

- [ ] Add zoom buttons or retain the existing zoom controls consistently.
- [ ] Improve marker tap handling if marker taps are intercepted by the fixed center pin.
- [ ] Add an explicit "Select this store" action in the marker info window.
- [ ] Add a "Use my location" action.
- [ ] Add a "Search this area" action after panning.
- [ ] Add a visual distinction between marker selection and center-pin selection.
- [ ] Improve behavior when the map is reopened from the scan form.
- [ ] Preserve the last selected location within the open picker.
- [ ] Preserve nearby markers while camera movement is in progress.

## Backend and Data Quality

- [ ] Review the bounding-box search in `StoreServiceImpl` for area accuracy.
- [ ] Consider Haversine filtering instead of only a latitude/longitude bounding box.
- [ ] Add configurable nearby distance and result limits.
- [ ] Return distance from the selected map position for marker sorting.
- [ ] Add pagination or a larger result set if many stores exist.
- [ ] Add store verification/source metadata.
- [ ] Add duplicate merging or deactivation for stale stores.
- [ ] Add an endpoint to delete or correct an incorrect store location.
- [ ] Audit which stores have been created from OCR scans versus manual selection.
- [ ] Add backend tests for nearby stores, duplicate matching, and invalid coordinates.

## Error and Permission Handling

- [ ] Add clear messaging when location permission is denied forever.
- [ ] Add clear messaging when location services are disabled.
- [ ] Keep manual map selection available when device location is unavailable.
- [ ] Add retry behavior when `/stores/nearby` fails.
- [ ] Avoid blocking marker loading for the full receipt workflow.
- [ ] Cache nearby store results briefly to reduce repeated API calls.
- [ ] Add timeout handling for store and geocoding requests.

## Testing

- [ ] Add widget tests for manual map taps.
- [ ] Add widget tests for marker selection.
- [ ] Add widget tests for drag-to-center selection.
- [ ] Add tests for missing/invalid nearby-store coordinates.
- [ ] Add tests for stale reverse-geocoding responses.
- [ ] Add tests for store-name/address selection precedence.
- [ ] Add provider tests for nearby-store loading and failures.
- [ ] Add backend tests for nearby-store bounding-box queries.
- [ ] Test on Android and iOS physical devices.
- [ ] Test dense urban areas and sparse rural areas.

## Definition of Done

- [ ] Users can select a real store directly from its marker or a place result.
- [ ] Users can still select an arbitrary location by tapping or dragging the map.
- [ ] Store name, address, latitude, and longitude are consistent after selection.
- [ ] Nearby markers are accurate, relevant, and clearly labeled.
- [ ] Invalid or stale stores do not block location selection.
- [ ] The Flutter app, backend API, and database all agree on the selected store location.
- [ ] Automated tests cover manual selection and marker selection.
- [ ] The feature has been verified on the Pixel 7 Pro and on iOS.



Confirmed. The pins are previously saved Store records, not Google map places.

Flutter loads /stores/nearby in price_scan_screen.dart
The backend queries saved stores in a 0.02-degree (~2 km) bounding box and limits results to 10 in StoreServiceImpl.java
Marker coordinates come directly from each saved Store’s latitude and longitude in store_location_picker_sheet.dart
Every confirmed receipt/price creates or reuses a Store record.

Work to refine this 

----------

Tapping a Google Maps store label currently gives only a map coordinate. It does not provide the place name or Google place ID.

Two practical options:

Reverse geocoding

Convert the tapped coordinates into an address.
This is already close to your existing _resolveAddress() implementation.
It may return a street address, but not always the exact store name.
Google Places lookup

Search Places near the tapped coordinate.
Match the nearest place categorized as a store.
Retrieve place name, formatted address, latitude, longitude, and place ID.
This is the more accurate solution for selecting the exact store.
You would need:

Google Places API enabled.
A Google Cloud API key.
Android/iOS restrictions configured for the key.
A nearby Places search or place details request.
Ideally call Places through the Spring Boot backend so the API key remains private.
The existing database pins could then be replaced or supplemented with Google Places results. Tapping a marker would populate Store Name and Store Address directly, instead of relying only on reverse geocoding.

