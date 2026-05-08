import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:http/http.dart' as http;

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {

  List<Marker> markers = [];

  @override
  void initState() {
    super.initState();
    loadParcheggi();
  }

  Future<void> loadParcheggi() async {
    final response = await http.get(
      Uri.parse("http://10.0.2.2:8000/ListaParcheggi")
    );

    if (response.statusCode == 200) {
      final data = json.decode(response.body);

      List<Marker> loadedMarkers = [];

      for (var p in data) {
        final lat = double.parse(p["coordinate"][0]);
        final lng = double.parse(p["coordinate"][1]);

        loadedMarkers.add(
          Marker(
            point: LatLng(lat, lng),
            width: 40,
            height: 40,
            child: const Icon(
              Icons.location_on,
              color: Colors.red,
              size: 35,
            ),
          ),
        );
      }

      setState(() {
        markers = loadedMarkers;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Smart Parking"),
        actions: [
          IconButton(
            icon: const Icon(Icons.person),
            onPressed: () {
              // TODO: login
            },
          )
        ],
      ),

      body: Column(
        children: [

          // 🔥 MAPPA NON FULL SCREEN
          Expanded(
            flex: 2,
            child: Center(
              child: Container(
                margin: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black26,
                      blurRadius: 10,
                    )
                  ],
                ),
                clipBehavior: Clip.hardEdge,
                child: FlutterMap(
                  options: MapOptions(
                    initialCenter: LatLng(44.4949, 11.3426),
                    initialZoom: 14,
                    minZoom: 10,
                    maxZoom: 18,

                    interactionOptions: const InteractionOptions(
                      flags: InteractiveFlag.all,
                    ),
                  ),

                  children: [
                    TileLayer(
                      urlTemplate:
                          "https://{s}.basemaps.cartocdn.com/light_all/{z}/{x}/{y}{r}.png",
                      subdomains: ['a', 'b', 'c'],
                      userAgentPackageName: 'smartparkingbologna',
                    ),

                    MarkerLayer(markers: markers),
                  ],
                ),
              ),
            ),
          ),

          // 🔥 SPAZIO SOTTO (puoi usarlo dopo)
          Expanded(
            flex: 1,
            child: Center(
              child: Text(
                "Lista parcheggi (prossimo step)",
                style: TextStyle(color: Colors.grey),
              ),   
            ),
          ),
        ],
      ),
    );
  }
}