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
      loadParcheggi();   // ✅ ora è sicuro
    });

    loadLoginStatus();
  }

  // 🔐 LOGIN STATUS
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

    // 🔹 CHIAMATA DISPONIBILITÀ (sempre)
    final responseDisponibilita = await http.get(
      Uri.parse("http://10.0.2.2:8000/Disponibilità"),
    );

    if (responseDisponibilita.statusCode != 200) {
      throw Exception("Errore disponibilità");
    }

    final disponibilita = json.decode(responseDisponibilita.body);

    // 🔹 CHIAMATA PARCHEGGI (filtrata o no)
    final url = citta == null || citta.trim().isEmpty
        ? "http://10.0.2.2:8000/ListaParcheggi"
        : "http://10.0.2.2:8000/CercaPerCittà/${Uri.encodeComponent(citta.trim())}";

    final responseParcheggi = await http.get(Uri.parse(url));

    if (responseParcheggi.statusCode == 404) {
      final error = json.decode(responseParcheggi.body);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error["detail"])),
      );
      return;
    }

    if (responseParcheggi.statusCode != 200) {
      throw Exception("Errore parcheggi");
    }

    final parcheggi = json.decode(responseParcheggi.body);

    List<Marker> loadedMarkers = [];

    double parseCoord(dynamic v) =>
        v is double ? v : double.parse(v.toString());

    for (var p in parcheggi) {

      final lat = parseCoord(p["coordinate"][0]);
      final lng = parseCoord(p["coordinate"][1]);

      // 🔥 MATCH con disponibilità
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

    // 🔥 centra mappa
    if (parcheggi.isNotEmpty) {
      final first = parcheggi[0];
      final lat = parseCoord(first["coordinate"][0]);
      final lng = parseCoord(first["coordinate"][1]);

      mapController.move(LatLng(lat, lng), 14);
    }

    setState(() {
      markers = loadedMarkers;
      selectedParcheggio = null;
    });

    searchController.clear();

  } catch (e) {
    print("ERRORE REALE: $e");

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Errore di connessione")),
    );
  }
}

  // 🚪 LOGOUT
Future<void> logout() async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.clear();

  setState(() {
    isLogged = false;
    isAdmin = false;
    utente = null;
  });
}

  // 🎯 INFO BOX
  Widget _infoBox(IconData icon, String label, String value, Color color) {
    return Column(
      children: [
        Icon(icon, color: color, size: 28),
        const SizedBox(height: 5),
        Text(value,
            style: const TextStyle(
                fontWeight: FontWeight.bold, fontSize: 16)),
        Text(label,
            style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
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
icon: Icon(
  Icons.person,
  color: isLogged ? Colors.green : Colors.grey,
  size: 28,
),
      onSelected: (value) async {

        if (value == "login") {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const LoginPage()),
          ).then((_) => loadLoginStatus());
        }
        if (value == "admin") {
  Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => const AdminPage()),
  );
}
        
        

        if (value == "register") {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const RegisterPage()),
          );
        }

        if (value == "logout") {
          await logout();
        }

        if (value == "preferiti") {
         
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const PreferitiPage()),
          );
        }
if (value == "profilo") {
  if (utente == null) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text("Errore: dati utente non disponibili"),
      ),
    );
    return;
  }

  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => ProfiloPage(
        utente: utente!,
      ),
    ),
  ).then((_) => loadLoginStatus());
}
        
      },

itemBuilder: (context) {

  if (!isLogged) {
    return [
      const PopupMenuItem(
        value: "login",
        child: Text("Login"),
      ),
      const PopupMenuItem(
        value: "register",
        child: Text("Registrati"),
      ),
    ];
  } else {
    return [
      // 🔥 ADMIN SOLO SE isAdmin
      if (isAdmin)
        const PopupMenuItem(
          value: "admin",
          child: Text("Admin"),
        ),

      const PopupMenuItem(
        value: "preferiti",
        child: Text("Preferiti"),
      ),
            const PopupMenuItem(
        value: "profilo",
        child: Text("Profilo"),
      ),

      const PopupMenuItem(
        value: "logout",
        child: Text("Logout"),
      ),
    ];
  }

},
    ),

  ],
),

      body: Column(
        children: [

          // 🔍 SEARCH BAR
          Padding(
            padding: const EdgeInsets.all(10),
            child: TextField(
              controller: searchController,
              decoration: InputDecoration(
                hintText: "Cerca città...",
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.send),
                  onPressed: () {
                    loadParcheggi(citta: searchController.text);
                  },
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),

          // 🗺 MAPPA (METÀ SCHERMO)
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
                  urlTemplate:
                  "https://{s}.basemaps.cartocdn.com/light_all/{z}/{x}/{y}{r}.png",
                  subdomains: ['a', 'b', 'c'],
                 
                ),
                MarkerLayer(markers: markers),
              ],
            ),
          ),

          // 📦 DETTAGLI (METÀ SCHERMO)
          Expanded(
            flex: 1,
            child: selectedParcheggio == null
                ? const Center(
              child: Text(
                "Seleziona un parcheggio sulla mappa",
                style: TextStyle(fontSize: 16),
              ),
            )
                : Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [

                  Text(
                    selectedParcheggio!["parcheggio"],
                    style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold),
                  ),

                  const SizedBox(height: 20),

                  Row(
                    mainAxisAlignment:
                    MainAxisAlignment.spaceAround,
                    children: [

                      _infoBox(
                        Icons.local_parking,
                        "Liberi",
                        "${selectedParcheggio!["posti_liberi"]}",
                        Colors.green,
                      ),

                      _infoBox(
                        Icons.directions_car,
                        "Occupati",
                        "${selectedParcheggio!["posti_occupati"]}",
                        Colors.red,
                      ),

                      _infoBox(
                        Icons.percent,
                        "Occupazione",
                        "${selectedParcheggio!["percentuale_occupazione"].toStringAsFixed(2)}%",
                        Colors.blue,
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),

                  LinearProgressIndicator(
                    minHeight: 10,
                    value:
                    selectedParcheggio!["percentuale_occupazione"] / 100,
                    backgroundColor: Colors.grey.shade300,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      selectedParcheggio!["percentuale_occupazione"] > 70
                          ? Colors.red
                          : Colors.green,
                    ),
                  ),
                  const SizedBox(height: 25),

SizedBox(
  width: double.infinity,
  child: ElevatedButton(
    style: ElevatedButton.styleFrom(
      padding: const EdgeInsets.symmetric(vertical: 14),
      backgroundColor: Colors.green,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      elevation: 3,
    ),
    onPressed: () {
      // 🔥 QUI METTERAI LA PAGINA DETTAGLI
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            "Dettagli di ${selectedParcheggio!["parcheggio"]}",
          ),
        ),
      );
    },
    child: const Text(
      "Maggiori dettagli",
      style: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.bold,
        color: Colors.white,
      ),
    ),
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