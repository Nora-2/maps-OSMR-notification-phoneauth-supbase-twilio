// import 'dart:async';
// import 'dart:convert';
// import 'package:flutter/material.dart';
// import 'package:flutter_map/flutter_map.dart';
// import 'package:flutter_map_location_marker/flutter_map_location_marker.dart';
// import 'package:geolocator/geolocator.dart';
// import 'package:latlong2/latlong.dart';
// import 'package:shared_preferences/shared_preferences.dart';
// import 'package:connectivity_plus/connectivity_plus.dart';
// import 'package:maps/features/maps/place_services.dart';
// import 'package:maps/features/maps/url_constant.dart';
// import 'package:intl/intl.dart';

// // Custom marker model
// class CustomMarker {
//   CustomMarker({
//     required this.id,
//     required this.position,
//     required this.title,
//     this.description = '',
//     this.iconType = MarkerIconType.pin,
//     this.color = Colors.red,
//     this.createdAt = '',
//   });

//   factory CustomMarker.fromJson(Map<String, dynamic> json) {
//     return CustomMarker(
//       id: json['id'] as String,
//       position: LatLng(json['latitude'] as double, json['longitude'] as double),
//       title: json['title'] as String,
//       description: json['description'] as String,
//       iconType: MarkerIconType.values.firstWhere(
//         (e) => e.toString().split('.').last == json['iconType'],
//         orElse: () => MarkerIconType.pin,
//       ),
//       color: Color(json['color'] as int),
//       createdAt: json['createdAt'] as String? ?? '',
//     );
//   }

//   final Color color;
//   final String createdAt;
//   final String description;
//   final MarkerIconType iconType;
//   final String id;
//   final LatLng position;
//   final String title;

//   Map<String, dynamic> toJson() => {
//         'id': id,
//         'latitude': position.latitude,
//         'longitude': position.longitude,
//         'title': title,
//         'description': description,
//         'iconType': iconType.toString().split('.').last,
//         'color': color.value,
//         'createdAt':
//             createdAt.isEmpty ? DateTime.now().toIso8601String() : createdAt,
//       };
// }

// enum MarkerIconType {
//   pin,
//   favorite,
//   home,
//   work,
//   restaurant,
//   shop,
//   hotel,
//   hospital
// }

// class StreetMap extends StatefulWidget {
//   const StreetMap({super.key});

//   @override
//   State<StreetMap> createState() => _StreetMapState();
// }

// class _StreetMapState extends State<StreetMap> with TickerProviderStateMixin {
//   List<CustomMarker> customMarkers = [];
//   LatLng? destinationPosition;
//   LatLng? initialPosition;
//   bool isLoading = true;
//   bool isRouteLoading = false;
//   List<Map<String, dynamic>> nearbyPlaces = [];
//   List<LatLng> routePoints = [];
//   bool showNearbyPlaces = false;
//   ValueNotifier<String> textNotifier = ValueNotifier('');

//   // FIXED: Changed from Map<String, Marker> to Map<String, Widget>
//   final Map<String, Widget> _markerCache = {};

//   Timer? _debounce;
//   Timer? _nearbyDebounce;
//   final TextEditingController _locationTextController = TextEditingController();
//   final MapController _mapController = MapController();
//   final PlaceService _placeService = PlaceService();
//   final Connectivity _connectivity = Connectivity();
//   List<Map<String, dynamic>> _suggestions = [];

//   // Add TickerProvider for animations
//   @override
//   void dispose() {
//     _mapController.dispose();
//     _locationTextController.dispose();
//     textNotifier.dispose();
//     _debounce?.cancel();
//     _nearbyDebounce?.cancel();
//     super.dispose();
//   }

//   @override
//   void initState() {
//     super.initState();
//     _locationTextController.addListener(() {
//       textNotifier.value = _locationTextController.text;
//     });
//     _initConnectivityListener();
//     setInitialPostion().then((_) {
//       _loadSavedMarkers();
//     });
//   }

//   void _initConnectivityListener() {
//     _connectivity.onConnectivityChanged.listen((result) {
//       if (result == ConnectivityResult.none) {
//         ScaffoldMessenger.of(context).showSnackBar(
//           const SnackBar(
//             content: Text('No internet connection'),
//             backgroundColor: Colors.orange,
//           ),
//         );
//       }
//     });
//   }

//   Widget highlightMatch(String text, String query) {
//     if (query.isEmpty) return Text(text);

//     final queryLower = query.toLowerCase();
//     final textLower = text.toLowerCase();

//     final startIndex = textLower.indexOf(queryLower);
//     if (startIndex == -1) {
//       return Text(
//         text,
//         style: const TextStyle(color: Colors.black87),
//       );
//     }

//     final endIndex = startIndex + query.length;

//     return RichText(
//       overflow: TextOverflow.ellipsis,
//       maxLines: 1,
//       text: TextSpan(
//         children: [
//           TextSpan(
//             text: text.substring(0, startIndex),
//             style: const TextStyle(color: Colors.black87),
//           ),
//           TextSpan(
//             text: text.substring(startIndex, endIndex),
//             style: const TextStyle(
//               color: Colors.black,
//               fontWeight: FontWeight.bold,
//             ),
//           ),
//           TextSpan(
//             text: text.substring(endIndex),
//             style: const TextStyle(color: Colors.black87),
//           ),
//         ],
//       ),
//     );
//   }

//   Future<void> showRoute({required String routeMode}) async {
//     if (destinationPosition != null && initialPosition != null) {
//       setState(() => isRouteLoading = true);

//       try {
//         final bestPoints = await _placeService.getBestRoutePoints(
//           initialPosition: initialPosition!,
//           destinationPosition: destinationPosition!,
//           routeMode: routeMode,
//         );

//         if (bestPoints.isNotEmpty) {
//           setState(() {
//             routePoints = bestPoints;
//             isRouteLoading = false;
//           });

//           final bounds = LatLngBounds.fromPoints(routePoints);
//           _mapController.fitCamera(
//             CameraFit.bounds(
//               bounds: bounds,
//               padding: const EdgeInsets.all(100),
//             ),
//           );
//         }
//       } catch (e) {
//         setState(() => isRouteLoading = false);
//         ScaffoldMessenger.of(context).showSnackBar(
//           SnackBar(
//             content: Text(e.toString()),
//             backgroundColor: Colors.red,
//           ),
//         );
//       }
//     } else {
//       ScaffoldMessenger.of(context).showSnackBar(
//         const SnackBar(content: Text(' select a destination first.')),
//       );
//     }
//   }

//   Future<void> setInitialPostion() async {
//     setState(() => isLoading = true);

//     try {
//       final Position? pos = await _initLocation();
//       if (pos != null) {
//         await Future.delayed(const Duration(milliseconds: 500));
//         setState(() {
//           initialPosition = LatLng(pos.latitude, pos.longitude);
//           isLoading = false;
//         });
//         _mapController.move(initialPosition!, 14);
//       } else {
//         setState(() => isLoading = false);
//         _mapController.move(const LatLng(9.00, 38.7), 8);
//       }
//     } catch (e) {
//       setState(() => isLoading = false);
//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(
//           content: Text('Failed to get location: $e'),
//           backgroundColor: Colors.red,
//         ),
//       );
//     }
//   }

//   Future<void> _loadSavedMarkers() async {
//     try {
//       final prefs = await SharedPreferences.getInstance();
//       final markersJson = prefs.getStringList('customMarkers');
//       if (markersJson != null) {
//         setState(() {
//           customMarkers = markersJson
//               .map((jsonString) =>
//                   CustomMarker.fromJson(json.decode(jsonString)))
//               .toList();
//         });
//       }
//     } catch (e) {
//       print('Error loading markers: $e');
//     }
//   }

//   Future<void> _saveMarkers() async {
//     try {
//       final prefs = await SharedPreferences.getInstance();
//       final markersJson =
//           customMarkers.map((marker) => json.encode(marker.toJson())).toList();
//       await prefs.setStringList('customMarkers', markersJson);
//     } catch (e) {
//       print('Error saving markers: $e');
//     }
//   }

//   void _addMarkerAtPosition(LatLng position) {
//     showDialog(
//       context: context,
//       builder: (context) => AddMarkerDialog(
//         onSave: (title, description, iconType, color) {
//           final newMarker = CustomMarker(
//             id: DateTime.now().millisecondsSinceEpoch.toString(),
//             position: position,
//             title: title,
//             description: description,
//             iconType: iconType,
//             color: color,
//             createdAt: DateTime.now().toIso8601String(),
//           );
//           setState(() => customMarkers.add(newMarker));
//           _saveMarkers();
//         },
//       ),
//     );
//   }

//   void _removeMarker(String markerId) {
//     setState(() {
//       customMarkers.removeWhere((marker) => marker.id == markerId);
//     });
//     _saveMarkers();
//     ScaffoldMessenger.of(context).showSnackBar(
//       const SnackBar(content: Text('Marker removed!')),
//     );
//   }

//   Future<void> _toggleNearbyPlaces() async {
//     if (_nearbyDebounce?.isActive ?? false) _nearbyDebounce!.cancel();

//     _nearbyDebounce = Timer(const Duration(milliseconds: 300), () async {
//       if (!showNearbyPlaces && initialPosition != null) {
//         setState(() => isLoading = true);

//         try {
//           final places =
//               await _placeService.getNearbyPlaces(initialPosition!, 1000);

//           setState(() {
//             nearbyPlaces = places;
//             showNearbyPlaces = true;
//             isLoading = false;
//           });

//           if (places.isEmpty) {
//             ScaffoldMessenger.of(context).showSnackBar(
//               const SnackBar(content: Text('No nearby places found.')),
//             );
//           }
//         } catch (e) {
//           setState(() => isLoading = false);
//           ScaffoldMessenger.of(context).showSnackBar(
//             SnackBar(
//               content: Text('Failed to load nearby places: $e'),
//               backgroundColor: Colors.red,
//             ),
//           );
//         }
//       } else {
//         setState(() {
//           showNearbyPlaces = false;
//           nearbyPlaces.clear();
//         });
//       }
//     });
//   }

//   Widget _buildMarkerIcon(CustomMarker marker) {
//     final cacheKey = '${marker.id}_${marker.color.value}_${marker.iconType}';

//     return _markerCache[cacheKey] ??= Container(
//       decoration: BoxDecoration(
//         color: marker.color,
//         shape: BoxShape.circle,
//         boxShadow: const [
//           BoxShadow(
//             color: Colors.black26,
//             blurRadius: 4,
//             offset: Offset(0, 2),
//           ),
//         ],
//       ),
//       child: Icon(
//         _getMarkerIconData(marker.iconType),
//         color: Colors.white,
//         size: 20,
//       ),
//     );
//   }

//   // FIXED: This method correctly returns List<Marker>
//   List<Marker> _buildCustomMarkers() {
//     return customMarkers.map((customMarker) {
//       return Marker(
//         point: customMarker.position,
//         width: 40,
//         height: 40,
//         child: GestureDetector(
//           onTap: () => _showMarkerPopup(context, customMarker),
//           child: _buildMarkerIcon(customMarker),
//         ),
//       );
//     }).toList();
//   }

//   // FIXED: This method correctly returns List<Marker>
//   List<Marker> _buildNearbyPlaceMarkers() {
//     return nearbyPlaces.map((place) {
//       final placeLatLng =
//           LatLng(place['lat'] as double, place['lon'] as double);
//       return Marker(
//         point: placeLatLng,
//         width: 30,
//         height: 30,
//         child: GestureDetector(
//           onTap: () {
//             showDialog(
//               context: context,
//               builder: (context) => PlaceInfoDialog(place: place),
//             );
//           },
//           child: const Icon(
//             Icons.location_on,
//             color: Colors.green,
//             size: 30,
//           ),
//         ),
//       );
//     }).toList();
//   }

//   IconData _getMarkerIconData(MarkerIconType type) {
//     switch (type) {
//       case MarkerIconType.favorite:
//         return Icons.favorite;
//       case MarkerIconType.home:
//         return Icons.home;
//       case MarkerIconType.work:
//         return Icons.work;
//       case MarkerIconType.restaurant:
//         return Icons.restaurant;
//       case MarkerIconType.shop:
//         return Icons.shopping_cart;
//       case MarkerIconType.hotel:
//         return Icons.hotel;
//       case MarkerIconType.hospital:
//         return Icons.local_hospital;
//       default:
//         return Icons.location_pin;
//     }
//   }

//   void _showMarkerPopup(BuildContext context, CustomMarker marker) {
//     showDialog(
//       context: context,
//       builder: (context) => MarkerPopup(
//         marker: marker,
//         onDelete: () {
//           Navigator.of(context).pop();
//           _removeMarker(marker.id);
//         },
//       ),
//     );
//   }

//   Widget _buildSearchUI() {
//     return Column(
//       children: [
//         Container(
//           height: 50,
//           padding:
//               const EdgeInsets.only(left: 12, right: 12, top: 6, bottom: 6),
//           margin: const EdgeInsets.all(12),
//           decoration: BoxDecoration(
//             color: Colors.white,
//             borderRadius: BorderRadius.circular(30),
//             boxShadow: const [
//               BoxShadow(
//                 color: Colors.black26,
//                 blurRadius: 6,
//                 offset: Offset(0, 2),
//               ),
//             ],
//           ),
//           child: ValueListenableBuilder<String>(
//             valueListenable: textNotifier,
//             builder: (context, value, child) {
//               return Center(
//                 child: TextField(
//                   controller: _locationTextController,
//                   textInputAction: TextInputAction.search,
//                   decoration: InputDecoration(
//                     hintText: "Search here...",
//                     prefixIcon: const Icon(Icons.search, color: Colors.blue),
//                     suffixIcon: value.isNotEmpty
//                         ? IconButton(
//                             icon: const Icon(Icons.clear, color: Colors.black),
//                             onPressed: () {
//                               _locationTextController.clear();
//                               setState(() {
//                                 _suggestions = [];
//                                 destinationPosition = null;
//                                 routePoints = [];
//                               });
//                               _debounce?.cancel();
//                             },
//                           )
//                         : null,
//                     border: InputBorder.none,
//                   ),
//                   onChanged: _onSearchChanged,
//                   onTapOutside: (event) => FocusScope.of(context).unfocus(),
//                   onSubmitted: (value) async {
//                     if (value.isNotEmpty) {
//                       try {
//                         final LatLng? latLng = await _placeService
//                             .destinationCalculator(destination: value);
//                         if (latLng != null) {
//                           _mapController.move(latLng, 14);
//                           setState(() {
//                             destinationPosition = latLng;
//                             _suggestions = [];
//                           });
//                         } else {
//                           ScaffoldMessenger.of(context).showSnackBar(
//                             const SnackBar(
//                                 content: Text('Location not found.')),
//                           );
//                         }
//                       } catch (e) {
//                         ScaffoldMessenger.of(context).showSnackBar(
//                           SnackBar(
//                             content: Text(e.toString()),
//                             backgroundColor: Colors.red,
//                           ),
//                         );
//                       }
//                     }
//                   },
//                 ),
//               );
//             },
//           ),
//         ),
//         if (_suggestions.isNotEmpty)
//           Container(
//             constraints: BoxConstraints(
//               maxHeight: MediaQuery.of(context).size.height * 0.4,
//             ),
//             margin: const EdgeInsets.symmetric(horizontal: 12),
//             decoration: BoxDecoration(
//               color: Colors.white,
//               borderRadius: BorderRadius.circular(8),
//               boxShadow: const [
//                 BoxShadow(
//                   color: Colors.black26,
//                   blurRadius: 6,
//                   offset: Offset(0, 2),
//                 ),
//               ],
//             ),
//             child: ListView.builder(
//               shrinkWrap: true,
//               itemCount: _suggestions.length,
//               itemBuilder: (context, index) {
//                 final place = _suggestions[index];
//                 final fullName = place['display_name'] as String;
//                 final parts = fullName.split(',');
//                 final title = parts.isNotEmpty ? parts.first.trim() : fullName;
//                 final subtitle =
//                     parts.length > 1 ? parts.sublist(1).join(',').trim() : '';
//                 return ListTile(
//                   leading: const Icon(
//                     Icons.location_on_outlined,
//                     size: 25,
//                     color: Colors.black54,
//                   ),
//                   title: highlightMatch(title, _locationTextController.text),
//                   subtitle: Text(
//                     subtitle,
//                     maxLines: 1,
//                     overflow: TextOverflow.ellipsis,
//                   ),
//                   trailing: const Icon(
//                     Icons.arrow_outward_outlined,
//                     color: Colors.grey,
//                     size: 30,
//                   ),
//                   onTap: () => _onSuggestionTap(place),
//                 );
//               },
//             ),
//           ),
//       ],
//     );
//   }

//   void _onSearchChanged(String query) {
//     if (_debounce?.isActive ?? false) _debounce!.cancel();

//     if (query.isEmpty) {
//       setState(() {
//         _suggestions = [];
//         destinationPosition = null;
//         routePoints = [];
//       });
//       return;
//     }

//     _debounce = Timer(const Duration(milliseconds: 500), () async {
//       try {
//         final results = await _placeService.searchPlaces(query);
//         if (mounted) {
//           setState(() => _suggestions = results);
//         }
//       } catch (e) {
//         if (mounted) {
//           ScaffoldMessenger.of(context).showSnackBar(
//             SnackBar(
//               content: Text('Search failed: $e'),
//               backgroundColor: Colors.red,
//             ),
//           );
//         }
//       }
//     });
//   }

//   void _onSuggestionTap(Map<String, dynamic> place) {
//     final lat = double.parse(place['lat']);
//     final lon = double.parse(place['lon']);
//     final position = LatLng(lat, lon);
//     _mapController.move(position, 14);

//     setState(() {
//       _suggestions = [];
//       _locationTextController.text = place['display_name'];
//       destinationPosition = position;
//       routePoints = [];
//     });
//     FocusScope.of(context).unfocus();
//   }

//   Future<Position?> _initLocation() async {
//     bool isServiceEnabled = await Geolocator.isLocationServiceEnabled();
//     if (!isServiceEnabled) {
//       final serviceRequested = await showDialog(
//         context: context,
//         builder: (context) {
//           return AlertDialog(
//             title: const Text('Enable Location'),
//             content: const Text(
//                 'Location Services are disabled. Please enable GPS to continue.'),
//             actions: [
//               TextButton(
//                 onPressed: () => Navigator.pop(context, true),
//                 child: const Text('Open Settings'),
//               ),
//               TextButton(
//                 onPressed: () => Navigator.pop(context, false),
//                 child: const Text('Cancel'),
//               ),
//             ],
//           );
//         },
//       );

//       if (serviceRequested == true) {
//         await Geolocator.openLocationSettings();
//         await Future.delayed(const Duration(seconds: 3));
//         isServiceEnabled = await Geolocator.isLocationServiceEnabled();
//         if (!isServiceEnabled) return null;
//       } else {
//         return null;
//       }
//     }

//     LocationPermission permission = await Geolocator.checkPermission();
//     if (permission == LocationPermission.denied) {
//       permission = await Geolocator.requestPermission();
//       if (permission == LocationPermission.denied) {
//         ScaffoldMessenger.of(context).showSnackBar(
//           const SnackBar(
//             content: Text("Location permission denied."),
//           ),
//         );
//         return null;
//       }
//     }

//     if (permission == LocationPermission.deniedForever) {
//       await showDialog(
//         context: context,
//         builder: (context) => AlertDialog(
//           title: const Text("Permission Required"),
//           content: const Text(
//               "Location permission is permanently denied. Please enable it in app settings."),
//           actions: [
//             TextButton(
//               onPressed: () async {
//                 Navigator.pop(context);
//                 await Geolocator.openAppSettings();
//               },
//               child: const Text("Open Settings"),
//             ),
//             TextButton(
//               onPressed: () => Navigator.pop(context),
//               child: const Text("Cancel"),
//             ),
//           ],
//         ),
//       );
//       return null;
//     }

//     return Geolocator.getCurrentPosition(
//       locationSettings: const LocationSettings(
//         accuracy: LocationAccuracy.best,
//         distanceFilter: 10,
//       ),
//     );
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(
//         title: const Text('Enhanced Lucy Map'),
//         backgroundColor: Colors.blue,
//         centerTitle: true,
//         actions: [
//           // FIXED: Use custom tooltip widget instead of Tooltip widget
//           _CustomTooltip(
//             message: 'Clear All Markers and Routes',
//             child: IconButton(
//               icon: const Icon(Icons.layers_clear, color: Colors.white),
//               onPressed: () {
//                 setState(() {
//                   customMarkers.clear();
//                   nearbyPlaces.clear();
//                   routePoints = [];
//                   destinationPosition = null;
//                   _locationTextController.clear();
//                   _suggestions = [];
//                   showNearbyPlaces = false;
//                 });
//                 _saveMarkers();
//                 ScaffoldMessenger.of(context).showSnackBar(
//                   const SnackBar(
//                       content: Text('All markers and routes cleared!')),
//                 );
//               },
//             ),
//           ),
//           // FIXED: Use custom tooltip widget
//           _CustomTooltip(
//             message: 'Toggle Nearby Places',
//             child: IconButton(
//               icon: Icon(
//                 showNearbyPlaces ? Icons.explore_off : Icons.explore,
//                 color: Colors.white,
//               ),
//               onPressed: _toggleNearbyPlaces,
//             ),
//           ),
//         ],
//       ),
//       body: SafeArea(
//         child: Stack(
//           children: [
//             FlutterMap(
//               mapController: _mapController,
//               options: MapOptions(
//                 initialCenter:
//                     isLoading ? const LatLng(9.00, 38.7) : initialPosition!,
//                 initialZoom: 14,
//                 minZoom: 3,
//                 maxZoom: 18,
//                 onTap: (tapPosition, latLng) {
//                   // Hide any open dialogs on map tap
//                 },
//                 onLongPress: (tapPosition, latLng) {
//                   _addMarkerAtPosition(latLng);
//                 },
//               ),
//               children: [
//                 TileLayer(
//                    urlTemplate: 'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}',
//       userAgentPackageName: 'com.example.flutter_map_integration',

//                 ),
//                 CurrentLocationLayer(
//                   positionStream: Geolocator.getPositionStream(
//                     locationSettings: const LocationSettings(
//                       accuracy: LocationAccuracy.best,
//                       distanceFilter: 5,
//                     ),
//                   ).map((position) => LocationMarkerPosition(
//                         latitude: position.latitude,
//                         longitude: position.longitude,
//                         accuracy: position.accuracy,
//                       )),
//                   style: const LocationMarkerStyle(
//                     showAccuracyCircle: false,
//                     marker: DefaultLocationMarker(
//                       color: Colors.blue,
//                       child: Icon(Icons.my_location,
//                           color: Colors.white, size: 20),
//                     ),
//                     markerSize: Size(30, 30),
//                     markerDirection: MarkerDirection.heading,
//                   ),
//                 ),
//                 PolylineLayer(
//                   polylines: [
//                     if (routePoints.isNotEmpty)
//                       Polyline(
//                         points: routePoints,
//                         color: Colors.redAccent.shade700,
//                         strokeWidth: 5,
//                       ),
//                   ],
//                 ),
//                 MarkerLayer(
//                   markers: [
//                     // Destination Marker
//                     if (destinationPosition != null)
//                       Marker(
//                         point: destinationPosition!,
//                         width: 40,
//                         height: 40,
//                         child: const Icon(
//                           Icons.place,
//                           color: Colors.red,
//                           size: 35,
//                         ),
//                       ),
//                     // Custom Markers
//                     ..._buildCustomMarkers(),
//                     // Nearby Place Markers
//                     if (showNearbyPlaces) ..._buildNearbyPlaceMarkers(),
//                   ],
//                 ),
//               ],
//             ),
//             if (isLoading || isRouteLoading)
//               const Center(
//                 child: CircularProgressIndicator(
//                   color: Colors.blue,
//                 ),
//               ),
//             _buildSearchUI(),
//           ],
//         ),
//       ),
//       floatingActionButton: Column(
//         mainAxisAlignment: MainAxisAlignment.end,
//         children: [
//           if (routePoints.isNotEmpty)
//             // FIXED: Use custom tooltip widget
//             _CustomTooltip(
//               message: 'Clear Route',
//               child: FloatingActionButton.small(
//                 heroTag: 'clearRouteBtn',
//                 backgroundColor: Colors.red,
//                 onPressed: () {
//                   setState(() {
//                     routePoints.clear();
//                     destinationPosition = null;
//                   });
//                   ScaffoldMessenger.of(context).showSnackBar(
//                     const SnackBar(content: Text('Route cleared!')),
//                   );
//                 },
//                 child: const Icon(Icons.clear, color: Colors.white),
//               ),
//             ),
//           const SizedBox(height: 8),
//           // FIXED: Use custom tooltip widget
//           _CustomTooltip(
//             message: 'Current Location',
//             child: FloatingActionButton.small(
//               heroTag: 'myLocationBtn',
//               backgroundColor: Colors.green,
//               onPressed: () {
//                 if (initialPosition != null) {
//                   _mapController.move(initialPosition!, 15);
//                 } else {
//                   ScaffoldMessenger.of(context).showSnackBar(
//                     const SnackBar(
//                         content: Text('Current location not available.')),
//                   );
//                 }
//               },
//               child: const Icon(Icons.my_location, color: Colors.white),
//             ),
//           ),
//           const SizedBox(height: 8),
//           // FIXED: Use custom tooltip widget
//           _CustomTooltip(
//             message: 'Show Route',
//             child: FloatingActionButton(
//               heroTag: 'routeBtn',
//               backgroundColor: Colors.blue,
//               onPressed: () async {
//                 if (destinationPosition == null) {
//                   ScaffoldMessenger.of(context).showSnackBar(
//                     const SnackBar(
//                         content: Text('Please select a destination first.')),
//                   );
//                   return;
//                 }

//                 final selectedMode = await showMenu<String>(
//                   context: context,
//                   position: RelativeRect.fromLTRB(
//                     MediaQuery.of(context).size.width - 100,
//                     MediaQuery.of(context).size.height - 150,
//                     0,
//                     0,
//                   ),
//                   items: const [
//                     PopupMenuItem(
//                       value: 'driving',
//                       child: Row(
//                         children: [
//                           Icon(Icons.drive_eta, color: Colors.pinkAccent),
//                           SizedBox(width: 8),
//                           Text('Driving',
//                               style: TextStyle(color: Colors.pinkAccent)),
//                         ],
//                       ),
//                     ),
//                     PopupMenuItem(
//                       value: 'walking',
//                       child: Row(
//                         children: [
//                           Icon(Icons.directions_walk, color: Colors.black),
//                           SizedBox(width: 8),
//                           Text('Walking',
//                               style: TextStyle(color: Colors.black)),
//                         ],
//                       ),
//                     ),
//                     PopupMenuItem(
//                       value: 'cycling',
//                       child: Row(
//                         children: [
//                           Icon(Icons.directions_bike, color: Colors.blue),
//                           SizedBox(width: 8),
//                           Text('Cycling', style: TextStyle(color: Colors.blue)),
//                         ],
//                       ),
//                     ),
//                   ],
//                 );

//                 if (selectedMode != null) {
//                   await showRoute(routeMode: selectedMode);
//                 }
//               },
//               child: const Icon(
//                 Icons.route,
//                 color: Colors.white,
//                 size: 30,
//               ),
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }

// // FIXED: Custom Tooltip Widget to avoid multiple tickers issue
// class _CustomTooltip extends StatefulWidget {
//   final String message;
//   final Widget child;

//   const _CustomTooltip({
//     required this.message,
//     required this.child,
//   });

//   @override
//   State<_CustomTooltip> createState() => _CustomTooltipState();
// }

// class _CustomTooltipState extends State<_CustomTooltip> {
//   final GlobalKey _tooltipKey = GlobalKey();
//   OverlayEntry? _overlayEntry;
//   Timer? _showTimer;
//   Timer? _hideTimer;

//   void _showTooltip() {
//     _hideTimer?.cancel();
//     _showTimer = Timer(const Duration(milliseconds: 500), () {
//       if (_overlayEntry != null) return;

//       final renderBox =
//           _tooltipKey.currentContext?.findRenderObject() as RenderBox?;
//       if (renderBox == null) return;

//       final offset = renderBox.localToGlobal(Offset.zero);
//       final size = renderBox.size;

//       _overlayEntry = OverlayEntry(
//         builder: (context) => Positioned(
//           left: offset.dx,
//           top: offset.dy + size.height + 8,
//           child: Material(
//             color: Colors.transparent,
//             child: Container(
//               padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
//               decoration: BoxDecoration(
//                 color: Colors.grey[800],
//                 borderRadius: BorderRadius.circular(4),
//               ),
//               child: Text(
//                 widget.message,
//                 style: const TextStyle(
//                   color: Colors.white,
//                   fontSize: 12,
//                 ),
//               ),
//             ),
//           ),
//         ),
//       );

//       Overlay.of(context).insert(_overlayEntry!);
//     });
//   }

//   void _hideTooltip() {
//     _showTimer?.cancel();
//     _hideTimer = Timer(const Duration(milliseconds: 100), () {
//       _overlayEntry?.remove();
//       _overlayEntry = null;
//     });
//   }

//   @override
//   void dispose() {
//     _showTimer?.cancel();
//     _hideTimer?.cancel();
//     _overlayEntry?.remove();
//     super.dispose();
//   }

//   @override
//   Widget build(BuildContext context) {
//     return GestureDetector(
//       key: _tooltipKey,
//       onTapDown: (_) => _showTooltip(),
//       onTapUp: (_) => _hideTooltip(),
//       onTapCancel: _hideTooltip,
//       onLongPressDown: (_) => _showTooltip(),
//       onLongPressUp: _hideTooltip,
//       onLongPressEnd: (_) => _hideTooltip(),
//       behavior: HitTestBehavior.opaque,
//       child: widget.child,
//     );
//   }
// }

// // Marker Popup Widget
// class MarkerPopup extends StatelessWidget {
//   const MarkerPopup({
//     Key? key,
//     required this.marker,
//     required this.onDelete,
//   }) : super(key: key);

//   final CustomMarker marker;
//   final VoidCallback onDelete;

//   @override
//   Widget build(BuildContext context) {
//     return AlertDialog(
//       title: Row(
//         children: [
//           Icon(_getMarkerIconData(marker.iconType), color: marker.color),
//           const SizedBox(width: 8),
//           Expanded(
//             child: Text(
//               marker.title,
//               style: TextStyle(
//                 fontWeight: FontWeight.bold,
//                 color: marker.color,
//               ),
//               overflow: TextOverflow.ellipsis,
//             ),
//           ),
//         ],
//       ),
//       content: SingleChildScrollView(
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           mainAxisSize: MainAxisSize.min,
//           children: [
//             if (marker.description.isNotEmpty)
//               Padding(
//                 padding: const EdgeInsets.only(bottom: 8.0),
//                 child: Text(marker.description),
//               ),
//             Text(
//               'Latitude: ${marker.position.latitude.toStringAsFixed(6)}',
//               style: const TextStyle(fontSize: 12, color: Colors.grey),
//             ),
//             Text(
//               'Longitude: ${marker.position.longitude.toStringAsFixed(6)}',
//               style: const TextStyle(fontSize: 12, color: Colors.grey),
//             ),
//             if (marker.createdAt.isNotEmpty)
//               Padding(
//                 padding: const EdgeInsets.only(top: 4.0),
//                 child: Text(
//                   'Created: ${DateFormat('MMM dd, yyyy HH:mm').format(DateTime.parse(marker.createdAt))}',
//                   style: const TextStyle(fontSize: 11, color: Colors.grey),
//                 ),
//               ),
//           ],
//         ),
//       ),
//       actions: [
//         TextButton(
//           onPressed: () => Navigator.of(context).pop(),
//           child: const Text('Close'),
//         ),
//         TextButton(
//           onPressed: onDelete,
//           style: TextButton.styleFrom(foregroundColor: Colors.red),
//           child: const Text('Delete'),
//         ),
//       ],
//     );
//   }

//   IconData _getMarkerIconData(MarkerIconType type) {
//     switch (type) {
//       case MarkerIconType.favorite:
//         return Icons.favorite;
//       case MarkerIconType.home:
//         return Icons.home;
//       case MarkerIconType.work:
//         return Icons.work;
//       case MarkerIconType.restaurant:
//         return Icons.restaurant;
//       case MarkerIconType.shop:
//         return Icons.shopping_cart;
//       case MarkerIconType.hotel:
//         return Icons.hotel;
//       case MarkerIconType.hospital:
//         return Icons.local_hospital;
//       default:
//         return Icons.location_pin;
//     }
//   }
// }

// // Add Marker Dialog (keep the same as before)
// class AddMarkerDialog extends StatefulWidget {
//   const AddMarkerDialog({Key? key, required this.onSave}) : super(key: key);

//   final Function(String, String, MarkerIconType, Color) onSave;

//   @override
//   State<AddMarkerDialog> createState() => _AddMarkerDialogState();
// }

// class _AddMarkerDialogState extends State<AddMarkerDialog> {
//   final List<Color> availableColors = [
//     Colors.red,
//     Colors.blue,
//     Colors.green,
//     Colors.orange,
//     Colors.purple,
//     Colors.pink,
//     Colors.teal,
//     Colors.brown,
//     Colors.indigo,
//     Colors.amber,
//   ];

//   final _descriptionController = TextEditingController();
//   Color _selectedColor = Colors.red;
//   MarkerIconType _selectedIconType = MarkerIconType.pin;
//   final _titleController = TextEditingController();

//   @override
//   void dispose() {
//     _titleController.dispose();
//     _descriptionController.dispose();
//     super.dispose();
//   }

//   @override
//   Widget build(BuildContext context) {
//     return AlertDialog(
//       title: const Text('Add Custom Marker'),
//       content: SingleChildScrollView(
//         child: Column(
//           mainAxisSize: MainAxisSize.min,
//           children: [
//             TextField(
//               controller: _titleController,
//               decoration: const InputDecoration(
//                 labelText: 'Title*',
//                 border: OutlineInputBorder(),
//               ),
//               maxLength: 50,
//             ),
//             const SizedBox(height: 12),
//             TextField(
//               controller: _descriptionController,
//               decoration: const InputDecoration(
//                 labelText: 'Description (Optional)',
//                 border: OutlineInputBorder(),
//               ),
//               maxLines: 2,
//               maxLength: 100,
//             ),
//             const SizedBox(height: 16),
//             Align(
//               alignment: Alignment.centerLeft,
//               child: Text(
//                 'Icon Type:',
//                 style: Theme.of(context).textTheme.titleSmall,
//               ),
//             ),
//             const SizedBox(height: 8),
//             DropdownButtonFormField<MarkerIconType>(
//               value: _selectedIconType,
//               decoration: const InputDecoration(
//                 border: OutlineInputBorder(),
//                 contentPadding: EdgeInsets.symmetric(horizontal: 12),
//               ),
//               onChanged: (MarkerIconType? newValue) {
//                 setState(() => _selectedIconType = newValue!);
//               },
//               items: MarkerIconType.values.map((MarkerIconType type) {
//                 return DropdownMenuItem<MarkerIconType>(
//                   value: type,
//                   child: Row(
//                     children: [
//                       Icon(_getIconData(type), color: _getDefaultColor(type)),
//                       const SizedBox(width: 8),
//                       Text(_getDisplayName(type)),
//                     ],
//                   ),
//                 );
//               }).toList(),
//             ),
//             const SizedBox(height: 16),
//             Align(
//               alignment: Alignment.centerLeft,
//               child: Text(
//                 'Color:',
//                 style: Theme.of(context).textTheme.titleSmall,
//               ),
//             ),
//             const SizedBox(height: 8),
//             Wrap(
//               spacing: 8,
//               runSpacing: 8,
//               children: availableColors.map((color) {
//                 return GestureDetector(
//                   onTap: () => setState(() => _selectedColor = color),
//                   child: Container(
//                     width: 32,
//                     height: 32,
//                     decoration: BoxDecoration(
//                       color: color,
//                       shape: BoxShape.circle,
//                       border: _selectedColor == color
//                           ? Border.all(color: Colors.black, width: 3)
//                           : Border.all(color: Colors.grey.shade300),
//                     ),
//                   ),
//                 );
//               }).toList(),
//             ),
//           ],
//         ),
//       ),
//       actions: [
//         TextButton(
//           onPressed: () => Navigator.of(context).pop(),
//           child: const Text('Cancel'),
//         ),
//         ElevatedButton(
//           onPressed: () {
//             if (_titleController.text.trim().isNotEmpty) {
//               widget.onSave(
//                 _titleController.text.trim(),
//                 _descriptionController.text.trim(),
//                 _selectedIconType,
//                 _selectedColor,
//               );
//               Navigator.of(context).pop();
//             } else {
//               ScaffoldMessenger.of(context).showSnackBar(
//                 const SnackBar(content: Text('Please enter a title!')),
//               );
//             }
//           },
//           child: const Text('Save Marker'),
//         ),
//       ],
//     );
//   }

//   IconData _getIconData(MarkerIconType type) {
//     switch (type) {
//       case MarkerIconType.favorite:
//         return Icons.favorite;
//       case MarkerIconType.home:
//         return Icons.home;
//       case MarkerIconType.work:
//         return Icons.work;
//       case MarkerIconType.restaurant:
//         return Icons.restaurant;
//       case MarkerIconType.shop:
//         return Icons.shopping_cart;
//       case MarkerIconType.hotel:
//         return Icons.hotel;
//       case MarkerIconType.hospital:
//         return Icons.local_hospital;
//       default:
//         return Icons.location_pin;
//     }
//   }

//   Color _getDefaultColor(MarkerIconType type) {
//     switch (type) {
//       case MarkerIconType.favorite:
//         return Colors.pink;
//       case MarkerIconType.home:
//         return Colors.blue;
//       case MarkerIconType.work:
//         return Colors.green;
//       case MarkerIconType.restaurant:
//         return Colors.orange;
//       case MarkerIconType.shop:
//         return Colors.purple;
//       case MarkerIconType.hotel:
//         return Colors.teal;
//       case MarkerIconType.hospital:
//         return Colors.red;
//       default:
//         return Colors.blue;
//     }
//   }

//   String _getDisplayName(MarkerIconType type) {
//     return type.toString().split('.').last;
//   }
// }

// // Place Info Dialog for Nearby Places (keep the same as before)
// class PlaceInfoDialog extends StatelessWidget {
//   const PlaceInfoDialog({Key? key, required this.place}) : super(key: key);

//   final Map<String, dynamic> place;

//   List<Widget> _buildTags(Map<String, dynamic> tags) {
//     return tags.entries.where((entry) {
//       return !['name', 'amenity', 'shop', 'tourism'].contains(entry.key);
//     }).map((entry) {
//       return Padding(
//         padding: const EdgeInsets.only(top: 4.0),
//         child: Row(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             Text(
//               '${entry.key}: ',
//               style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
//             ),
//             Expanded(
//               child: Text(
//                 entry.value.toString(),
//                 style: const TextStyle(fontSize: 13),
//               ),
//             ),
//           ],
//         ),
//       );
//     }).toList();
//   }

//   @override
//   Widget build(BuildContext context) {
//     final name = place['name'] ?? 'Unknown Place';
//     final type = place['type'] ?? 'N/A';
//     final lat = (place['lat'] as double?)?.toStringAsFixed(6) ?? 'N/A';
//     final lon = (place['lon'] as double?)?.toStringAsFixed(6) ?? 'N/A';
//     final tags = place['tags'] as Map<String, dynamic>? ?? {};

//     return AlertDialog(
//       title: Text(name),
//       content: SingleChildScrollView(
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           mainAxisSize: MainAxisSize.min,
//           children: [
//             Text('Type: $type',
//                 style: const TextStyle(fontWeight: FontWeight.bold)),
//             const SizedBox(height: 8),
//             Text('Latitude: $lat'),
//             Text('Longitude: $lon'),
//             if (tags.isNotEmpty) ...[
//               const SizedBox(height: 16),
//               const Text(
//                 'Additional Information:',
//                 style: TextStyle(fontWeight: FontWeight.bold),
//               ),
//               const SizedBox(height: 8),
//               ..._buildTags(tags),
//             ],
//           ],
//         ),
//       ),
//       actions: [
//         TextButton(
//           onPressed: () => Navigator.of(context).pop(),
//           child: const Text('Close'),
//         ),
//       ],
//     );
//   }
// }
