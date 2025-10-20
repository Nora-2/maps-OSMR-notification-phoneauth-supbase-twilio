import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:location/location.dart';
import 'package:http/http.dart' as http;
import 'package:maps/features/maps/url_constant.dart';
import 'package:material_floating_search_bar_2/material_floating_search_bar_2.dart'; // For generating session tokens if needed

// --- New Models for ORS Geocoding Suggestions ---
class PlaceSuggestion {
  final String label;
  final LatLng coordinates;
  final String? layer;

  PlaceSuggestion({required this.label, required this.coordinates, this.layer});

  factory PlaceSuggestion.fromJson(Map<String, dynamic> json) {
    // OpenRouteService returns coordinates as [longitude, latitude]
    final List<dynamic> coords = json['geometry']['coordinates'];
    return PlaceSuggestion(
      label: json['properties']['label'],
      coordinates: LatLng(coords[1], coords[0]), // LatLng expects (latitude, longitude)
      layer: json['properties']['layer'],
    );
  }
}

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  _MapScreenState createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final MapController mapController = MapController();
  LocationData? currentLocation;
  List<LatLng> routePoints = [];
  List<Marker> markers = [];
 
  FloatingSearchBarController searchBarController = FloatingSearchBarController();
  List<PlaceSuggestion> placeSuggestions = [];
  Timer? debounce; // For debouncing search queries
  bool _isSearching = false; // To show a progress indicator in search bar
  // ignore: unused_field
  PlaceSuggestion? _selectedSearchPlace; // To hold the selected place from search
  String? travelTime; // To store the estimated travel time string
  String? travelDistance;

  @override
  void initState() {
    super.initState();
    _getCurrentLocation();
  }

  @override
  void dispose() {
    debounce?.cancel();
    searchBarController.dispose();
    super.dispose();
  }

  Future<void> _getCurrentLocation() async {
    var location = Location();

    bool serviceEnabled;
    PermissionStatus permissionGranted;

    serviceEnabled = await location.serviceEnabled();
    if (!serviceEnabled) {
      serviceEnabled = await location.requestService();
      if (!serviceEnabled) {
        return;
      }
    }

    permissionGranted = await location.hasPermission();
    if (permissionGranted == PermissionStatus.denied) {
      permissionGranted = await location.requestPermission();
      if (permissionGranted != PermissionStatus.granted) {
        return;
      }
    }

    try {
      var userLocation = await location.getLocation();
      setState(() {
        currentLocation = userLocation;
        _updateCurrentLocationMarker();
      });
      mapController.move(
        LatLng(userLocation.latitude!, userLocation.longitude!),
        15.0,
      );
    } on Exception {


      currentLocation = null;
    }

    location.onLocationChanged.listen((LocationData newLocation) {
      if (newLocation.latitude != null && newLocation.longitude != null) {
        setState(() {
          currentLocation = newLocation;
          _updateCurrentLocationMarker();
        });
      }
    });
  }

  void _updateCurrentLocationMarker() {
    markers.removeWhere((marker) =>
        marker.key == const ValueKey('current_location_marker'));
    if (currentLocation != null) {
      markers.insert(
        0,
        Marker(
          key: const ValueKey('current_location_marker'),
          width: 80.0,
          height: 80.0,
          point: LatLng(currentLocation!.latitude!, currentLocation!.longitude!),
          child: const Icon(Icons.my_location, color: Colors.blue, size: 40.0),
        ),
      );
    }
  }

  Future<void> _getRoute(LatLng destination) async {
    if (currentLocation == null) {
      return;
    }

    final start =
        LatLng(currentLocation!.latitude!, currentLocation!.longitude!);

    final url = Uri.parse(
        'https://api.openrouteservice.org/v2/directions/driving-car?api_key=$orsApiKey&start=${start.longitude},${start.latitude}&end=${destination.longitude},${destination.latitude}');

    try {
      final response = await http.get(url, headers: {
        "Accept": "application/geo+json, application/json"
      });

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['features'] != null && data['features'].isNotEmpty) {
          final List<dynamic> coords =
              data['features'][0]['geometry']['coordinates'];
          final double durationSeconds =
              data['features'][0]['properties']['summary']['duration']; // Get duration in seconds
          final double distanceMeters =
              data['features'][0]['properties']['summary']['distance'];
          setState(() {
            routePoints =
                coords.map((coord) => LatLng(coord[1], coord[0])).toList();
            _addDestinationMarker(destination); // Add or update the destination marker
            travelTime = _formatDuration(durationSeconds); // Format and set travel time
          travelDistance = _formatDistance(distanceMeters); 
          });
        } else {
          setState(() {
            routePoints = [];
            travelTime = null;
               travelDistance = null; // // Clear travel time if no route
          });
        }
      } else {
        setState(() {
          routePoints = [];
          travelTime = null; 
             travelDistance = null; //// Clear travel time on error
        });
      }
    } catch (e) {
      setState(() {
        routePoints = [];
        travelTime = null; 
           travelDistance = null; //// Clear travel time on error
      });
    }
  }

  // Helper to format duration from seconds to a readable string
  String _formatDuration(double totalSeconds) {
    final int hours = (totalSeconds ~/ 3600);
    final int minutes = ((totalSeconds % 3600) ~/ 60);

    String durationString = '';
    if (hours > 0) {
      durationString += '${hours}h ';
    }
    if (minutes > 0 || hours == 0) { // Show minutes even if less than an hour, or if it's the only component
      durationString += '${minutes}m';
    }
    return durationString.trim();
  }
  String _formatDistance(double totalMeters) {
    if (totalMeters >= 1000) {
      return '${(totalMeters / 1000).toStringAsFixed(1)} km';
    } else {
      return '${totalMeters.toStringAsFixed(0)} m';
    }
  }

  // Modified to be called from _getRoute to ensure marker is added after route calculation
  void _addDestinationMarker(LatLng point) {
    setState(() {
      markers.removeWhere((marker) => marker.key == const ValueKey('destination_marker'));
      markers.add(
        Marker(
          key: const ValueKey('destination_marker'),
          width: 80.0,
          height: 80.0,
          point: point,
          child: const Icon(Icons.place, color: Colors.red, size: 40.0),
        ),
      );
    });
  }

  // --- New Geocoding Logic ---
  Future<void> _getPlaceSuggestions(String query) async {
    if (query.isEmpty) {
      setState(() {
        placeSuggestions = [];
      });
      return;
    }

    setState(() {
      _isSearching = true; // Show loading indicator in search bar
    });

    final url = Uri.parse(
        'https://api.openrouteservice.org/geocode/search?api_key=$orsApiKey&text=$query&size=10'); // Limit to 10 results

    try {
      final response = await http.get(url, headers: {
         "Accept": "application/geo+json, application/json",
      });

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['features'] != null && data['features'].isNotEmpty) {
          setState(() {
            placeSuggestions = (data['features'] as List)
                .map((feature) => PlaceSuggestion.fromJson(feature))
                .toList();
          });
        } else {
          setState(() {
            placeSuggestions = [];
          });
        }
      } else {
        setState(() {
          placeSuggestions = [];
        });
      }
    } catch (e) {
      setState(() {
        placeSuggestions = [];
      });
    } finally {
      setState(() {
        _isSearching = false; // Hide loading indicator
      });
    }
  }

  // --- Search Bar Widget ---
  Widget _buildFloatingSearchBar() {
    final isPortrait =
        MediaQuery.of(context).orientation == Orientation.portrait;

    return FloatingSearchBar(
      controller: searchBarController,
      backgroundColor: Colors.white,
      elevation: 6,
      hintStyle: const TextStyle(fontSize: 18),
      queryStyle: const TextStyle(fontSize: 18),
      hint: 'Search for a place...',
      border: const BorderSide(style: BorderStyle.none),
      margins: const EdgeInsets.fromLTRB(20, 70, 20, 0),
      padding: const EdgeInsets.fromLTRB(2, 0, 2, 0),
      height: 52,
      iconColor: Colors.blue, // Reusing MyColors.blue indirectly
      scrollPadding: const EdgeInsets.only(top: 16, bottom: 56),
      transitionDuration: const Duration(milliseconds: 600),
      transitionCurve: Curves.easeInOut,
      physics: const BouncingScrollPhysics(),
      axisAlignment: isPortrait ? 0.0 : -1.0,
      openAxisAlignment: 0.0,
      width: isPortrait ? 600 : 500,
      debounceDelay: const Duration(milliseconds: 500),
      progress: _isSearching, // Show progress when searching
      onQueryChanged: (query) {
        if (debounce?.isActive ?? false) debounce!.cancel();
        debounce = Timer(const Duration(milliseconds: 700), () {
          _getPlaceSuggestions(query);
        });
      },
      onSubmitted: (query) {
        if (placeSuggestions.isNotEmpty) {
          _selectPlaceFromSearch(placeSuggestions.first); // Auto-select first result on submit
          searchBarController.close();
        }
      },
      transition: CircularFloatingSearchBarTransition(),
      actions: [
        FloatingSearchBarAction(
          showIfOpened: false,
          child: CircularButton(
            icon: const Icon(Icons.search, color: Colors.black54),
            onPressed: () {},
          ),
        ),
      ],
      builder: (context, transition) {
        return ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Material(
            color: Colors.white,
            elevation: 4.0,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (placeSuggestions.isNotEmpty)
                  _buildSuggestionsList(),
                if (placeSuggestions.isEmpty && searchBarController.query.isNotEmpty && !_isSearching)
                  const Padding(
                    padding: EdgeInsets.all(8.0),
                    child: Text('No results found.'),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSuggestionsList() {
    return ListView.builder(
      shrinkWrap: true,
      physics: const ClampingScrollPhysics(),
      itemCount: placeSuggestions.length,
      itemBuilder: (context, index) {
        final suggestion = placeSuggestions[index];
        return InkWell(
          onTap: () {
            _selectPlaceFromSearch(suggestion);
            searchBarController.close();
          },
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Text(
              suggestion.label,
              style: const TextStyle(fontSize: 16),
            ),
          ),
        );
      },
    );
  }

  void _selectPlaceFromSearch(PlaceSuggestion suggestion) {
    setState(() {
      _selectedSearchPlace = suggestion;
      routePoints.clear(); // Clear previous route
      travelTime = null; // Clear previous travel time
      // No need to manually add marker here, _getRoute will handle it
    });
    mapController.move(suggestion.coordinates, 15.0); // Move map to selected place
    _getRoute(suggestion.coordinates); // Get route to the selected place
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        elevation: 0,
      backgroundColor: Colors.transparent,
      ),
      body: Stack(
            fit: StackFit.expand,
        children: [
          currentLocation == null
              ? const Center(child: CircularProgressIndicator())
              : FlutterMap(
                  mapController: mapController,
                  options: MapOptions(
                    // Ensure initialCenter is not null when map is built
                    initialCenter: LatLng(
                        currentLocation!.latitude!, currentLocation!.longitude!),
                    initialZoom: 15.0,
                    onTap: (tapPosition, point) {
                      _selectedSearchPlace = null; // Clear selected search place if user taps on map
                      setState(() {
                        routePoints.clear(); // Clear route if user taps new destination
                        travelTime = null; // Clear travel time
                      });
                      _addDestinationMarker(point); // Add marker for tapped point
                      _getRoute(point); // Get route for tapped point
                    },
                    minZoom: 3.0,
                    maxZoom: 18.0,
                  ),
                  children: [
                    TileLayer(
                      urlTemplate: "https://tile.openstreetmap.org/{z}/{x}/{y}.png",
                      userAgentPackageName: 'com.example.your_app_name',
                    ),
                    MarkerLayer(
                      markers: markers,
                    ),
                    if (routePoints.isNotEmpty)
                      PolylineLayer(
                        polylines: [
                          Polyline(
                            points: routePoints,
                            strokeWidth: 4.0,
                            color: Colors.blue,
                          ),
                        ],
                      ),
                  ],
                ),
          _buildFloatingSearchBar(), // Add the search bar to the Stack

          if (travelTime != null|| travelDistance != null) // Only show if travel time is available
            Positioned(
              bottom: 16.0,
              left: 16.0,
              right: 16.0,
              child: Card(
                elevation: 4,
                color: Colors.white,
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child:Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (travelTime != null)
                        Row(
                          children: [
                            Icon(Icons.access_time, color: Colors.blue),
                            SizedBox(width: 8),
                            Text(
                              'Travel Time: $travelTime',
                              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      if (travelDistance != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 8.0),
                          child: Row(
                            children: [
                              Icon(Icons.directions, color: Colors.green),
                              SizedBox(width: 8),
                              Text(
                                'Travel Distance: $travelDistance',
                                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        focusColor: Colors.white,
        splashColor: Colors.white,
        backgroundColor: Colors.white,
        onPressed: () {
          if (currentLocation != null) {
            mapController.move(
              LatLng(currentLocation!.latitude!, currentLocation!.longitude!),
              15.0,
            );
          }
        },
        child: const Icon(Icons.place,color: Colors.blue,size: 30,),
      ),
    );
  }
}