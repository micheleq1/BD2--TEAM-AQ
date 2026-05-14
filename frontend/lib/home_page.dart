import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smartparkingbologna/preferiti.dart';
import 'package:smartparkingbologna/profilo.dart';
import 'login.dart';
import 'registrazione.dart';
import 'admin_page.dart';
import 'DettaglioParcheggio.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  List<Marker> markers = [];
  Map<String, dynamic>? selectedParcheggio;
  final MapController mapController = MapController();
  bool isAdmin = false;
  bool isLogged = false;
  Map<String, dynamic>? utente;
  TextEditingController searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      loadParcheggi();
    });
    loadLoginStatus();
  }

  Future<void> loadLoginStatus() async {
    final prefs = await SharedPreferences.getInstance();
    final utenteJson = prefs.getString("utente");

    setState(() {
      isLogged = prefs.getBool("isLogged") ?? false;
      isAdmin = prefs.getBool("isAdmin") ?? false;
      if (utenteJson != null) {
        utente = jsonDecode(utenteJson);
      } else {
        utente = null;
      }
    });
  }

  Future<void> loadParcheggi({String? citta}) async {
    try {
      FocusScope.of(context).unfocus();

      final responseDisponibilita = await http.get(
        Uri.parse("http://192.168.1.24:5000/Disponibilità"),
      );

      if (responseDisponibilita.statusCode != 200) throw Exception("Errore disponibilità");
      final disponibilita = json.decode(responseDisponibilita.body);

      final url = citta == null || citta.trim().isEmpty
          ? "http://192.168.1.24:5000/ListaParcheggi"
          : "http://192.168.1.24:5000/CercaPerCittà/${Uri.encodeComponent(citta.trim())}";

      final responseParcheggi = await http.get(Uri.parse(url));
      if (responseParcheggi.statusCode != 200) throw Exception("Errore parcheggi");

      final parcheggi = json.decode(responseParcheggi.body);
      List<Marker> loadedMarkers = [];

      double parseCoord(dynamic v) => v is double ? v : double.parse(v.toString());

      for (var p in parcheggi) {
        final lat = parseCoord(p["coordinate"][0]);
        final lng = parseCoord(p["coordinate"][1]);

        final match = disponibilita.firstWhere(
          (d) => d["parcheggio"] == p["nome"],
          orElse: () => null,
        );

        final postiLiberi = match?["posti_liberi"] ?? 0;
        final postiOccupati = match?["posti_occupati"] ?? 0;
        final occupazione = match?["percentuale_occupazione"] ?? 0;

        loadedMarkers.add(
          Marker(
            point: LatLng(lat, lng),
            width: 45,
            height: 45,
            child: GestureDetector(
              onTap: () {
                setState(() {
                  selectedParcheggio = {
                    "_id": p["_id"],
                    "parcheggio": p["nome"],
                    "posti_liberi": postiLiberi,
                    "posti_occupati": postiOccupati,
                    "percentuale_occupazione": occupazione
                  };
                });
              },
              child: Icon(
                Icons.location_on,
                size: 38,
                color: postiLiberi > 0 ? Colors.green : Colors.red,
              ),
            ),
          ),
        );
      }

      if (parcheggi.isNotEmpty) {
        final first = parcheggi[0];
        mapController.move(LatLng(parseCoord(first["coordinate"][0]), parseCoord(first["coordinate"][1])), 14);
      }

      setState(() {
        markers = loadedMarkers;
      });

      searchController.clear();
    } catch (e) {
      print("ERRORE: $e");
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Errore di connessione")));
    }
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    setState(() {
      isLogged = false;
      isAdmin = false;
      utente = null;
    });
  }

  Widget _infoBox(IconData icon, String label, String value, Color color) {
    return Column(
      children: [
        Icon(icon, color: color, size: 28),
        const SizedBox(height: 5),
        Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        Text(label, style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Smart Parking"),
        actions: [
          PopupMenuButton<String>(
            icon: Icon(Icons.person, color: isLogged ? Colors.green : Colors.grey, size: 28),
            onSelected: (value) async {
              if (value == "login") {
                Navigator.push(context, MaterialPageRoute(builder: (_) => const LoginPage())).then((_) => loadLoginStatus());
              }
              if (value == "admin") {
                Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminPage()));
              }
              if (value == "register") {
                Navigator.push(context, MaterialPageRoute(builder: (_) => const RegisterPage()));
              }
              if (value == "logout") {
                await logout();
              }
              if (value == "preferiti") {
                Navigator.push(context, MaterialPageRoute(builder: (_) => const PreferitiPage()));
              }
              if (value == "profilo") {
                if (utente == null) return;
                Navigator.push(context, MaterialPageRoute(builder: (_) => ProfiloPage(utente: utente!))).then((_) => loadLoginStatus());
              }
            },
            itemBuilder: (context) {
              if (!isLogged) {
                return [
                  const PopupMenuItem(value: "login", child: Text("Login")),
                  const PopupMenuItem(value: "register", child: Text("Registrati")),
                ];
              } else {
                return [
                  if (isAdmin) const PopupMenuItem(value: "admin", child: Text("Admin")),
                  const PopupMenuItem(value: "preferiti", child: Text("Preferiti")),
                  const PopupMenuItem(value: "profilo", child: Text("Profilo")),
                  const PopupMenuItem(value: "logout", child: Text("Logout")),
                ];
              }
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(10),
            child: TextField(
              controller: searchController,
              decoration: InputDecoration(
                hintText: "Cerca città...",
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.send),
                  onPressed: () => loadParcheggi(citta: searchController.text),
                ),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
          Expanded(
            flex: 1,
            child: FlutterMap(
              mapController: mapController,
              options: const MapOptions(
                initialCenter: LatLng(44.4949, 11.3426),
                initialZoom: 14,
              ),
              children: [
                TileLayer(
                  urlTemplate: "https://{s}.basemaps.cartocdn.com/light_all/{z}/{x}/{y}{r}.png",
                  subdomains: const ['a', 'b', 'c'],
                ),
                MarkerLayer(markers: markers),
              ],
            ),
          ),
          // --- CARD DETTAGLI MODIFICATA ---
          Expanded(
            flex: 1,
            child: selectedParcheggio == null
                ? const Center(child: Text("Seleziona un parcheggio sulla mappa", style: TextStyle(fontSize: 16)))
                : Padding(
                    padding: const EdgeInsets.all(12),
                    child: Card(
                      elevation: 6,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    selectedParcheggio!["parcheggio"],
                                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                                  ),
                                ),
                                const Icon(Icons.local_parking_rounded, color: Colors.blueAccent),
                              ],
                            ),
                            const Divider(height: 25),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceAround,
                              children: [
                                _infoBox(
                                  Icons.check_circle_outline,
                                  "Liberi",
                                  "${selectedParcheggio!["posti_liberi"].toInt()}", // ✅ Intero
                                  Colors.green,
                                ),
                                _infoBox(
                                  Icons.cancel_outlined,
                                  "Occupati",
                                  "${selectedParcheggio!["posti_occupati"].toInt()}", // ✅ Intero
                                  Colors.red,
                                ),
                                _infoBox(
                                  Icons.analytics,
                                  "Stato",
                                  "${selectedParcheggio!["percentuale_occupazione"].toStringAsFixed(1)}%",
                                  Colors.blue,
                                ),
                              ],
                            ),
                            const SizedBox(height: 20),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: LinearProgressIndicator(
                                minHeight: 12,
                                value: selectedParcheggio!["percentuale_occupazione"] / 100,
                                backgroundColor: Colors.grey.shade200,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  selectedParcheggio!["percentuale_occupazione"] > 80 ? Colors.red : Colors.green,
                                ),
                              ),
                            ),
                            const Spacer(),
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(vertical: 14),
                                  backgroundColor: Colors.blueAccent,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                ),
                                onPressed: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(builder: (context) => DettaglioParcheggio(parcheggio: selectedParcheggio!)),
                                  );
                                },
                                child: const Text("VAI AL DETTAGLIO", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}