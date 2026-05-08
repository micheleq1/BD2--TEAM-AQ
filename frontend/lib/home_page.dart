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
  Map<String, dynamic>? selectedParcheggio;
  final MapController mapController = MapController();

  @override
  void initState() {
    super.initState();
    loadParcheggi();
  }

  // 🔥 CHIAMATA BACKEND
  Future<void> loadParcheggi() async {
    final response = await http.get(
      Uri.parse("http://10.0.2.2:8000/Disponibilità"),
    );

    if (response.statusCode == 200) {
      final data = json.decode(response.body);

      List<Marker> loadedMarkers = [];

      for (var p in data) {

        final lat = p["coordinate"][0] is String
            ? double.parse(p["coordinate"][0])
            : p["coordinate"][0];

        final lng = p["coordinate"][1] is String
            ? double.parse(p["coordinate"][1])
            : p["coordinate"][1];

        loadedMarkers.add(
          Marker(
            point: LatLng(lat, lng),
            width: 40,
            height: 40,
            child: GestureDetector(
              onTap: () {
                // 🔥 zoom + selezione
                mapController.move(LatLng(lat, lng), 17);

                setState(() {
                  selectedParcheggio = p;
                });
              },
              child: Icon(
                Icons.location_on,
                size: 35,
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

      body: Stack(
        children: [

          // 🔥 MAPPA
          FlutterMap(
            mapController: mapController,
            options: MapOptions(
              initialCenter: LatLng(44.4949, 11.3426),
              initialZoom: 14,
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

          // 🔥 CARD DETTAGLI (SOLO SE SELEZIONATO)
          if (selectedParcheggio != null)
            Positioned(
              bottom: 20,
              left: 20,
              right: 20,
              child: Container(
                padding: EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black26,
                      blurRadius: 10,
                    )
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [

                    // 🔥 TITOLO
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          selectedParcheggio!["parcheggio"],
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),

                        // ❌ CHIUDI
                        IconButton(
                          icon: Icon(Icons.close),
                          onPressed: () {
                            setState(() {
                              selectedParcheggio = null;
                            });
                          },
                        )
                      ],
                    ),

                    SizedBox(height: 10),

                    Text("Posti liberi: ${selectedParcheggio!["posti_liberi"]}"),
                    Text("Posti occupati: ${selectedParcheggio!["posti_occupati"]}"),

                    SizedBox(height: 10),

                    Text(
                      "Occupazione: ${selectedParcheggio!["percentuale_occupazione"]}%",
                    ),

                    SizedBox(height: 10),

                    LinearProgressIndicator(
                      value: selectedParcheggio!["percentuale_occupazione"] / 100,
                    ),

                    SizedBox(height: 15),

                    // 🔥 BOTTONE AZIONE
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () {
                          print("Dettagli");

                          // 🔥 QUI puoi:
                          // - aprire navigazione
                          // - andare a pagina dettagli
                          // - salvare preferito
                        },
                        child: Text("Dettagli"),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}