// import 'package:dio/dio.dart';
// import 'package:latlong2/latlong.dart';
// import 'package:connectivity_plus/connectivity_plus.dart';

// class PlaceService {
//   final _dio = Dio();
//   final _connectivity = Connectivity();

//   final String _nominatimBaseUrl = 'https://nominatim.openstreetmap.org';
//   final String _osrmBaseUrl = 'https://router.project-osrm.org';
//   final String _overpassBaseUrl = 'https://overpass-api.de/api/interpreter';

//   // Check internet connectivity
//   Future<bool> checkConnectivity() async {
//     final result = await _connectivity.checkConnectivity();
//     return result != ConnectivityResult.none;
//   }

//   Future<LatLng?> destinationCalculator({required String destination}) async {
//     if (!await checkConnectivity()) throw Exception('No internet connection');

//     try {
//       final encodedName = Uri.encodeComponent(destination.trim());
//       final response = await _dio.get(
//         '$_nominatimBaseUrl/search?q=$encodedName&format=json&limit=1',
//         options: Options(
//           headers: {
//             'User-Agent': 'com.example.flutter_map_integration/1.0.0'
//           },
//           receiveTimeout: const Duration(seconds: 10),
//           sendTimeout: const Duration(seconds: 10),
//         ),
//       );
      
//       if (response.statusCode == 200) {
//         final List data = response.data;
//         if (data.isNotEmpty) {
//           final lat = double.parse(data[0]['lat']);
//           final lon = double.parse(data[0]['lon']);
//           return LatLng(lat, lon);
//         }
//       }
//     } on DioException catch (e) {
//       print('Error in destinationCalculator: $e');
//       if (e.type == DioExceptionType.connectionTimeout) {
//         throw Exception('Connection timeout. Please try again.');
//       }
//       throw Exception('Failed to find destination: ${e.message}');
//     } on Exception catch (e) {
//       print('Error in destinationCalculator: $e');
//       throw Exception('Failed to find destination');
//     }
//     return null;
//   }

//   Future<List<Map<String, dynamic>>> searchPlaces(String query) async {
//     if (!await checkConnectivity()) throw Exception('No internet connection');

//     final encodedQuery = Uri.encodeComponent(query);
//     final url = '$_nominatimBaseUrl/search?q=$encodedQuery&format=json&limit=13';
    
//     try {
//       final response = await _dio.get(
//         url,
//         options: Options(
//           headers: {
//             'User-Agent': 'com.example.flutter_map_integration/1.0.0'
//           },
//           receiveTimeout: const Duration(seconds: 10),
//         ),
//       );
      
//       if (response.statusCode == 200 && response.data.isNotEmpty) {
//         return List<Map<String, dynamic>>.from(response.data);
//       }
//     } on DioException catch (e) {
//       print('Error in searchPlaces: $e');
//       throw Exception('Search failed: ${e.message}');
//     }
//     return [];
//   }

//   Future<List<LatLng>> getBestRoutePoints({
//     required LatLng initialPosition,
//     required LatLng destinationPosition,
//     required String routeMode,
//   }) async {
//     if (!await checkConnectivity()) throw Exception('No internet connection');

//     if (!['driving', 'walking', 'cycling'].contains(routeMode)) {
//       throw Exception('Invalid route mode: $routeMode');
//     }

//     final url = '$_osrmBaseUrl/route/v1/$routeMode/'
//         '${initialPosition.longitude},${initialPosition.latitude};'
//         '${destinationPosition.longitude},${destinationPosition.latitude}'
//         '?overview=full&geometries=geojson&steps=true';

//     try {
//       final response = await _dio.get(
//         url,
//         options: Options(receiveTimeout: const Duration(seconds: 15)),
//       );
//       final data = response.data;

//       if (data['code'] == 'Ok' && data['routes'] != null && data['routes'].isNotEmpty) {
//         final coordinates = (data['routes'][0]['geometry']['coordinates'] as List)
//             .cast<List<dynamic>>();

//         return coordinates
//             .map((coord) => LatLng(coord[1] as double, coord[0] as double))
//             .toList();
//       } else {
//         throw Exception('No route found for the selected points');
//       }
//     } on DioException catch (e) {
//       print('Error in getBestRoutePoints: $e');
//       throw Exception('Route calculation failed: ${e.message}');
//     }
//   }

//   Future<String?> getAddressFromLatLng(LatLng latLng) async {
//     if (!await checkConnectivity()) throw Exception('No internet connection');

//     try {
//       final url = '$_nominatimBaseUrl/reverse?format=json&'
//           'lat=${latLng.latitude}&lon=${latLng.longitude}&'
//           'zoom=18&addressdetails=1';
      
//       final response = await _dio.get(
//         url,
//         options: Options(
//           headers: {
//             'User-Agent': 'com.example.flutter_map_integration/1.0.0'
//           },
//           receiveTimeout: const Duration(seconds: 10),
//         ),
//       );
      
//       if (response.statusCode == 200 && response.data != null) {
//         final data = response.data;
//         return data['display_name'];
//       }
//     } on DioException catch (e) {
//       print('Error during reverse geocoding: $e');
//       throw Exception('Address lookup failed: ${e.message}');
//     }
//     return null;
//   }

//   Future<List<Map<String, dynamic>>> getNearbyPlaces(
//       LatLng position, double radius) async {
//     if (!await checkConnectivity()) throw Exception('No internet connection');

//     final url = _overpassBaseUrl;
//     final query = '''
//       [out:json];
//       (
//         node["amenity"](around:$radius,${position.latitude},${position.longitude});
//         node["shop"](around:$radius,${position.latitude},${position.longitude});
//         node["tourism"](around:$radius,${position.latitude},${position.longitude});
//       );
//       out body;
//     ''';

//     try {
//       final response = await _dio.post(
//         url,
//         data: query,
//         options: Options(
//           headers: {
//             'User-Agent': 'com.example.flutter_map_integration/1.0.0'
//           },
//           receiveTimeout: const Duration(seconds: 15),
//         ),
//       );
      
//       if (response.statusCode == 200) {
//         final elements = response.data['elements'] as List?;
//         if (elements != null) {
//           return elements.map((element) {
//             final tags = element['tags'] as Map? ?? {};
//             return {
//               'id': element['id'],
//               'lat': element['lat'],
//               'lon': element['lon'],
//               'name': tags['name'] ?? 'Unknown',
//               'type': tags['amenity'] ??
//                   tags['shop'] ??
//                   tags['tourism'] ??
//                   'place',
//               'tags': tags,
//             };
//           }).toList();
//         }
//       }
//     } on DioException catch (e) {
//       print('Error fetching nearby places: $e');
//       throw Exception('Failed to fetch nearby places: ${e.message}');
//     }
//     return [];
//   }
// }