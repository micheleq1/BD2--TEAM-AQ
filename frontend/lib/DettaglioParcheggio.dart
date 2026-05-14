import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

class DettaglioParcheggio extends StatefulWidget {
  final Map<String, dynamic> parcheggio;

  const DettaglioParcheggio({super.key, required this.parcheggio});

  @override
  State<DettaglioParcheggio> createState() => _DettaglioParcheggioState();
}

class _DettaglioParcheggioState extends State<DettaglioParcheggio> {
  Map<String, dynamic>? dettagliParcheggio;
  Map<String, dynamic>? ultimaRilevazione;
  bool isLoading = true;
  String? error;

  // Gestione Preferiti e Recensioni
  bool isFavorite = false;
  final TextEditingController _recensioneController = TextEditingController();
  bool isSending = false;
  Map<String, dynamic>? utenteLoggato;

  @override
  void initState() {
    super.initState();
    _caricaDatiIniziali();
  }

  Future<void> _caricaDatiIniziali() async {
    await _caricaUtente();
    await _caricaTutto();
    _controllaSePreferito();
  }

  Future<void> _caricaUtente() async {
    final prefs = await SharedPreferences.getInstance();
    final utenteJson = prefs.getString("utente");
    if (utenteJson != null) {
      setState(() {
        utenteLoggato = jsonDecode(utenteJson);
      });
    }
  }

  void _controllaSePreferito() {
    if (utenteLoggato != null && utenteLoggato!['preferiti'] != null) {
      final idParcheggio = widget.parcheggio['_id']?.toString() ?? widget.parcheggio['id']?.toString();
      List preferiti = utenteLoggato!['preferiti'];
      setState(() {
        isFavorite = preferiti.contains(idParcheggio);
      });
    }
  }

  Future<void> _caricaTutto() async {
    if (!mounted) return;
    setState(() {
      isLoading = true;
      error = null;
    });

    final id = widget.parcheggio['_id']?.toString() ?? widget.parcheggio['id']?.toString();

    try {
      final urlDettagli = "http://192.168.1.24:5000/parcheggio/$id";
      final urlRilevazione = "http://192.168.1.24:5000/LatestRilevazione/$id";

      final responses = await Future.wait([
        http.get(Uri.parse(urlDettagli)),
        http.get(Uri.parse(urlRilevazione)),
      ]).timeout(const Duration(seconds: 10));

      if (mounted) {
        setState(() {
          if (responses[0].statusCode == 200) {
            dettagliParcheggio = jsonDecode(responses[0].body);
          }
          if (responses[1].statusCode == 200) {
            ultimaRilevazione = jsonDecode(responses[1].body);
          }
          isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          error = "Errore di connessione al server";
          isLoading = false;
        });
      }
    }
  }

  Future<void> _toggleFavorite() async {
    if (utenteLoggato == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Effettua il login per i preferiti")));
      return;
    }

    final idUtente = utenteLoggato!['_id'];
    final idParcheggio = widget.parcheggio['_id']?.toString() ?? widget.parcheggio['id']?.toString();
    final url = "http://192.168.1.24:5000/Utente/$idUtente/Preferiti/$idParcheggio";

    try {
      final response = isFavorite ? await http.delete(Uri.parse(url)) : await http.post(Uri.parse(url));
      if (response.statusCode == 200) {
        final nuovoUtente = jsonDecode(response.body)['utente'];
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString("utente", jsonEncode(nuovoUtente));
        setState(() {
          utenteLoggato = nuovoUtente;
          isFavorite = !isFavorite;
        });
      }
    } catch (e) {
      print("Errore preferiti: $e");
    }
  }

  Future<void> _apriMappe(double lat, double lng) async {
    final Uri googleUrl = Uri.parse("google.navigation:q=$lat,$lng&mode=d");
    final Uri appleUrl = Uri.parse("https://maps.apple.com/?q=$lat,$lng");

    if (Platform.isIOS) {
      if (await canLaunchUrl(appleUrl)) {
        await launchUrl(appleUrl);
      }
    } else {
      if (await canLaunchUrl(googleUrl)) {
        await launchUrl(googleUrl);
      } else {
        // Fallback browser se l'app non è installata
        await launchUrl(Uri.parse("https://www.google.com/maps/search/?api=1&query=$lat,$lng"));
      }
    }
  }

  Future<void> _aggiungiRecensione() async {
    if (_recensioneController.text.trim().isEmpty || utenteLoggato == null) return;
    setState(() => isSending = true);

    try {
      final nomeCompleto = "${utenteLoggato!['nome']} ${utenteLoggato!['cognome']}";
      final testoRecensione = "$nomeCompleto: ${_recensioneController.text.trim()}";
      final id = widget.parcheggio['_id']?.toString() ?? widget.parcheggio['id']?.toString();

      final response = await http.post(
        Uri.parse("http://192.168.1.24:5000/parcheggio/$id/recensione?recensione=${Uri.encodeComponent(testoRecensione)}"),
      );

      if (response.statusCode == 200) {
        _recensioneController.clear();
        _caricaTutto();
      }
    } finally {
      if (mounted) setState(() => isSending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) return const Scaffold(body: Center(child: CircularProgressIndicator()));

    if (error != null) {
      return Scaffold(
        appBar: AppBar(title: const Text("Errore")),
        body: Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Text(error!, style: const TextStyle(color: Colors.red)),
          ElevatedButton(onPressed: _caricaTutto, child: const Text("Riprova"))
        ])),
      );
    }

    final occupazione = (ultimaRilevazione?['occupazione_percentuale'] ?? 0).toDouble();
    final liberi = ultimaRilevazione?['posti_liberi'] ?? "--";
    final occupati = ultimaRilevazione?['posti_occupati'] ?? "--";
    final nome = dettagliParcheggio?['nome'] ?? "Parcheggio";
    final totali = dettagliParcheggio?['posti_totali'] ?? "--";
    final citta = dettagliParcheggio?['città'] ?? "N/D";
    final coords = dettagliParcheggio?['coordinate'] as List?;
    final lat = coords != null ? coords[0].toDouble() : 0.0;
    final lng = coords != null ? coords[1].toDouble() : 0.0;
    final recensioni = dettagliParcheggio?['recensioni'] as List? ?? [];

    Color colorStato = occupazione > 80 ? Colors.red : (occupazione > 50 ? Colors.orange : Colors.green);

    return Scaffold(
      appBar: AppBar(
        title: Text(nome),
        actions: [
          IconButton(
            icon: Icon(isFavorite ? Icons.star : Icons.star_border, size: 32),
            color: isFavorite ? Colors.amber : Colors.grey.shade400,
            onPressed: _toggleFavorite,
          )
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _caricaTutto,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // --- CARD COORDINATE E NAVIGAZIONE ---
              Card(
                elevation: 2,
                color: Colors.blue.shade50,
                child: Padding(
                  padding: const EdgeInsets.all(15),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.location_on, color: Colors.blue),
                          const SizedBox(width: 10),
                          Text("Coordinate: ${lat.toStringAsFixed(5)}, ${lng.toStringAsFixed(5)}",
                              style: const TextStyle(fontWeight: FontWeight.bold)),
                        ],
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () => _apriMappe(lat, lng),
                          icon: const Icon(Icons.directions),
                          label: const Text("AVVIA NAVIGATORE"),
                          style: ElevatedButton.styleFrom(backgroundColor: Colors.blue, foregroundColor: Colors.white),
                        ),
                      )
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // --- CARD STATISTICHE ---
              Card(
                elevation: 4,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text("Occupazione attuale", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                          Text("${occupazione.toStringAsFixed(1)}%", 
                            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: colorStato)),
                        ],
                      ),
                      const SizedBox(height: 15),
                      LinearProgressIndicator(
                        value: occupazione / 100,
                        minHeight: 12,
                        borderRadius: BorderRadius.circular(10),
                        backgroundColor: Colors.grey.shade200,
                        valueColor: AlwaysStoppedAnimation<Color>(colorStato),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _datoMini("Liberi", "$liberi", Colors.green),
                          _datoMini("Occupati", "$occupati", Colors.red),
                          _datoMini("Totali", "$totali", Colors.blue),
                        ],
                      )
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 20),
              ListTile(
                leading: const Icon(Icons.location_city),
                title: const Text("Città"),
                subtitle: Text(citta),
              ),
              const Divider(),

              // --- SEZIONE RECENSIONI ---
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 10),
                child: Text("Lascia una recensione", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
              TextField(
                controller: _recensioneController,
                decoration: InputDecoration(
                  hintText: utenteLoggato == null ? "Accedi per commentare" : "Scrivi cosa ne pensi...",
                  enabled: utenteLoggato != null,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  suffixIcon: isSending 
                    ? const Padding(padding: EdgeInsets.all(12), child: CircularProgressIndicator(strokeWidth: 2))
                    : IconButton(icon: const Icon(Icons.send, color: Colors.blue), onPressed: _aggiungiRecensione),
                ),
              ),
              
              const SizedBox(height: 20),
              const Text("Recensioni degli utenti", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),
              if (recensioni.isEmpty)
                const Center(child: Text("Nessuna recensione disponibile"))
              else
                ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: recensioni.length,
                  itemBuilder: (context, index) {
                    final r = recensioni[index].toString();
                    final parti = r.split(": ");
                    final autore = parti.length > 1 ? parti[0] : "Utente";
                    final testo = parti.length > 1 ? parti[1] : r;
                    return Card(
                      child: ListTile(
                        leading: CircleAvatar(child: Text(autore[0])),
                        title: Text(autore, style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text(testo),
                      ),
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _datoMini(String label, String value, Color color) {
    return Column(
      children: [
        Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: color)),
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
      ],
    );
  }
}