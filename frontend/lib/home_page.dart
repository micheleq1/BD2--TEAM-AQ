import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'login.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {

  List<Marker> markers = [];
  Map<String, dynamic>? selectedParcheggio;
  final MapController mapController = MapController();

  bool isLogged = false;

  @override
  void initState() {
    super.initState();
    loadParcheggi();
    loadLoginStatus();
  }

  // 🔐 LOGIN STATUS
  Future<void> loadLoginStatus() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      isLogged = prefs.getBool("isLogged") ?? false;
    });
  }

  // 📍 PARCHEGGI API
  Future<void> loadParcheggi() async {

    final response = await http.get(
      Uri.parse("http://192.168.1.47:5000/Disponibilità"),
    );

    if (response.statusCode == 200) {

      final data = json.decode(response.body);
      List<Marker> loadedMarkers = [];

      double parseCoord(dynamic v) =>
          v is double ? v : double.parse(v.toString());

      for (var p in data) {

        final lat = parseCoord(p["coordinate"][0]);
        final lng = parseCoord(p["coordinate"][1]);

        loadedMarkers.add(
          Marker(
            point: LatLng(lat, lng),
            width: 45,
            height: 45,
            child: GestureDetector(
              onTap: () {

                // ❌ NO ZOOM
                setState(() {
                  selectedParcheggio = p;
                });
              },
              child: Icon(
                Icons.location_on,
                size: 38,
                color: p["posti_liberi"] > 0
                    ? Colors.green
                    : Colors.red,
              ),
            ),
          ),
        );
      }

      setState(() {
        markers = loadedMarkers;
      });
    }
  }

  // 🚪 LOGOUT
  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();

    setState(() {
      isLogged = false;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Logout effettuato")),
    );
  }

  // 🎯 INFO BOX
  Widget _infoBox(IconData icon, String label, String value, Color color) {
    return Column(
      children: [
        Icon(icon, color: color, size: 28),
        const SizedBox(height: 5),
        Text(
          value,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        Text(label, style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(

      // 📌 APPBAR
      appBar: AppBar(
        title: const Text("Smart Parking"),
        actions: [

          IconButton(
            icon: Icon(isLogged ? Icons.logout : Icons.login),
            onPressed: () async {

              if (isLogged) {
                await logout();
              } else {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const LoginPage()),
                ).then((_) => loadLoginStatus());
              }
            },
          ),

        ],
      ),

      body: Stack(
        children: [

          // 🗺 MAPPA
          FlutterMap(
            mapController: mapController,
            options: const MapOptions(
              initialCenter: LatLng(44.4949, 11.3426),
              initialZoom: 14,
            ),
            children: [
              TileLayer(
                urlTemplate:
                "https://{s}.basemaps.cartocdn.com/light_all/{z}/{x}/{y}{r}.png",
                subdomains: ['a', 'b', 'c'],
              ),
              MarkerLayer(markers: markers),
            ],
          ),

          // 📦 CARD MODERNA
          if (selectedParcheggio != null)
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(
                    top: Radius.circular(28),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black26,
                      blurRadius: 20,
                    )
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [

                    // HANDLE
                    Center(
                      child: Container(
                        width: 50,
                        height: 5,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade300,
                          borderRadius: BorderRadius.circular(20),
                        ),
                      ),
                    ),

                    const SizedBox(height: 15),

                    // TITLE
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [

                        Expanded(
                          child: Text(
                            selectedParcheggio!["parcheggio"],
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),

                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () {
                            setState(() {
                              selectedParcheggio = null;
                            });
                          },
                        ),

                      ],
                    ),

                    const SizedBox(height: 15),

                    // INFO ROW
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [

                        _infoBox(
                          Icons.local_parking,
                          "Liberi",
                          "${selectedParcheggio!["posti_liberi"].toInt()}",
                          Colors.green,
                        ),

                        _infoBox(
                          Icons.directions_car,
                          "Occupati",
                          "${selectedParcheggio!["posti_occupati"].toInt()}",
                          Colors.red,
                        ),

                        _infoBox(
                          Icons.percent,
                          "Occupazione",
                          "${selectedParcheggio!["percentuale_occupazione"]}%",
                          Colors.blue,
                        ),

                      ],
                    ),

                    const SizedBox(height: 15),

                    // PROGRESS BAR
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: LinearProgressIndicator(
                        minHeight: 10,
                        value: selectedParcheggio!["percentuale_occupazione"] / 100,
                        backgroundColor: Colors.grey.shade200,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          selectedParcheggio!["percentuale_occupazione"] > 70
                              ? Colors.red
                              : Colors.green,
                        ),
                      ),
                    ),

                    const SizedBox(height: 10),
                  ],
                ),
              ),
            ),

        ],
      ),
    );
  }
}