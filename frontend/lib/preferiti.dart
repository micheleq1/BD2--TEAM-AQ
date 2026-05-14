import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class PreferitiPage extends StatefulWidget {
  const PreferitiPage({super.key});

  @override
  State<PreferitiPage> createState() => _PreferitiPageState();
}

class _PreferitiPageState extends State<PreferitiPage> {
  Map<String, dynamic>? utente;
  List parcheggiPreferiti = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    loadPreferiti();
  }

  void mostraMessaggio(String messaggio) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(messaggio),
      ),
    );
  }

  Future<void> loadPreferiti() async {
    try {
      setState(() {
        isLoading = true;
      });

      final prefs = await SharedPreferences.getInstance();
      final utenteJson = prefs.getString("utente");

      if (utenteJson == null) {
        setState(() {
          isLoading = false;
        });

        mostraMessaggio("Devi effettuare il login per vedere i preferiti");
        return;
      }

      final utenteData = jsonDecode(utenteJson);
      final idUtente = utenteData["_id"];

      final response = await http.get(
        Uri.parse("http://192.168.1.24:5000/Utente/$idUtente/Preferiti"),
      );

      print("STATUS PREFERITI: ${response.statusCode}");
      print("BODY PREFERITI: ${response.body}");

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        setState(() {
          utente = utenteData;
          parcheggiPreferiti = data;
          isLoading = false;
        });
      } else {
        setState(() {
          isLoading = false;
        });

        mostraMessaggio("Errore nel caricamento dei preferiti");
      }
    } catch (e) {
      print("Errore in loadPreferiti: $e");

      setState(() {
        isLoading = false;
      });

      mostraMessaggio("Errore di connessione");
    }
  }

  Future<void> aggiungiPreferito(String idParcheggio) async {
    try {
      if (utente == null) {
        mostraMessaggio("Utente non disponibile");
        return;
      }

      final idUtente = utente!["_id"];

      final response = await http.post(
        Uri.parse(
          "http://192.168.1.24:5000/Utente/$idUtente/Preferiti/$idParcheggio",
        ),
      );

      print("STATUS AGGIUNGI PREFERITO: ${response.statusCode}");
      print("BODY AGGIUNGI PREFERITO: ${response.body}");

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        if (data["utente"] != null) {
          final prefs = await SharedPreferences.getInstance();

          await prefs.setString(
            "utente",
            jsonEncode(data["utente"]),
          );

          await prefs.setBool(
            "isAdmin",
            data["utente"]["ruolo"] == "admin",
          );

          setState(() {
            utente = data["utente"];
          });
        }

        mostraMessaggio("Parcheggio aggiunto ai preferiti");

        loadPreferiti();
      } else {
        mostraMessaggio("Errore durante l'aggiunta ai preferiti");
      }
    } catch (e) {
      print("Errore in aggiungiPreferito: $e");
      mostraMessaggio("Errore di connessione");
    }
  }

  Future<void> rimuoviPreferito(String idParcheggio) async {
    try {
      if (utente == null) {
        mostraMessaggio("Utente non disponibile");
        return;
      }

      final idUtente = utente!["_id"];

      final response = await http.delete(
        Uri.parse(
          "http://192.168.1.24:5000/Utente/$idUtente/Preferiti/$idParcheggio",
        ),
      );

      print("STATUS RIMUOVI PREFERITO: ${response.statusCode}");
      print("BODY RIMUOVI PREFERITO: ${response.body}");

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        if (data["utente"] != null) {
          final prefs = await SharedPreferences.getInstance();

          await prefs.setString(
            "utente",
            jsonEncode(data["utente"]),
          );

          await prefs.setBool(
            "isAdmin",
            data["utente"]["ruolo"] == "admin",
          );

          setState(() {
            utente = data["utente"];
          });
        }

        setState(() {
          parcheggiPreferiti.removeWhere(
            (p) => p["_id"] == idParcheggio,
          );
        });

        mostraMessaggio("Parcheggio rimosso dai preferiti");
      } else {
        mostraMessaggio("Errore durante la rimozione del preferito");
      }
    } catch (e) {
      print("Errore in rimuoviPreferito: $e");
      mostraMessaggio("Errore di connessione");
    }
  }

  Future<void> confermaRimozione(String idParcheggio, String nome) async {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text("Rimuovi preferito"),
        content: Text(
          "Vuoi rimuovere $nome dai preferiti?",
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext);
            },
            child: const Text("Annulla"),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              rimuoviPreferito(idParcheggio);
            },
            child: const Text(
              "Rimuovi",
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
  }

  Widget parcheggioCard(Map<String, dynamic> p) {
    final id = p["_id"];
    final nome = p["nome"] ?? "Senza nome";
    final citta = p["città"] ?? p["citta"] ?? "N/D";
    final postiTotali = p["posti_totali"] ?? "N/D";
    final coordinate = p["coordinate"] ?? "N/D";

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      elevation: 3,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.orange.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.star,
                color: Colors.orange,
                size: 30,
              ),
            ),

            const SizedBox(width: 12),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    nome,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 8),

                  Row(
                    children: [
                      const Icon(
                        Icons.location_city,
                        size: 18,
                        color: Colors.grey,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        "Città: $citta",
                        style: const TextStyle(fontSize: 14),
                      ),
                    ],
                  ),

                  const SizedBox(height: 5),

                  Row(
                    children: [
                      const Icon(
                        Icons.local_parking,
                        size: 18,
                        color: Colors.grey,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        "Posti totali: $postiTotali",
                        style: const TextStyle(fontSize: 14),
                      ),
                    ],
                  ),

                  const SizedBox(height: 5),

                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.map,
                        size: 18,
                        color: Colors.grey,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          "Coordinate: $coordinate",
                          style: const TextStyle(fontSize: 14),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            IconButton(
              icon: const Icon(
                Icons.delete,
                color: Colors.red,
              ),
              tooltip: "Rimuovi dai preferiti",
              onPressed: () {
                confermaRimozione(id, nome);
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Preferiti"),
      ),

      body: isLoading
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : parcheggiPreferiti.isEmpty
              ? RefreshIndicator(
                  onRefresh: loadPreferiti,
                  child: ListView(
                    children: const [
                      SizedBox(height: 250),
                      Center(
                        child: Text(
                          "Non hai ancora parcheggi preferiti",
                          style: TextStyle(fontSize: 16),
                        ),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: loadPreferiti,
                  child: ListView.builder(
                    itemCount: parcheggiPreferiti.length,
                    itemBuilder: (_, i) {
                      final p = parcheggiPreferiti[i];

                      return parcheggioCard(
                        Map<String, dynamic>.from(p),
                      );
                    },
                  ),
                ),
    );
  }
}