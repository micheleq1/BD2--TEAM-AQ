import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class AdminPageRilevazioni extends StatefulWidget {
  const AdminPageRilevazioni({super.key});

  @override
  State<AdminPageRilevazioni> createState() => _AdminPageRilevazioniState();
}

class _AdminPageRilevazioniState extends State<AdminPageRilevazioni> {
  List rilevazioni = [];
  bool isLoading = true;

  void mostraErrore() {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text("Errore, controlla di aver inserito dati corretti"),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    loadRilevazioni();
  }

  Future<void> loadRilevazioni() async {
    try {
      final response = await http.get(
        Uri.parse("http://192.168.1.24:5000/ListaRilevazioni"),
      );

      print("STATUS LOAD RILEVAZIONI: ${response.statusCode}");
      print("BODY LOAD RILEVAZIONI: ${response.body}");

      if (response.statusCode == 200) {
        setState(() {
          rilevazioni = jsonDecode(response.body);
          isLoading = false;
        });
      } else {
        print("Errore loadRilevazioni: ${response.statusCode}");
        print("Risposta server: ${response.body}");

        setState(() {
          isLoading = false;
        });

        mostraErrore();
      }
    } catch (e) {
      print("Errore in loadRilevazioni: $e");

      setState(() {
        isLoading = false;
      });

      mostraErrore();
    }
  }

  Future<void> deleteRilevazione(String id) async {
    try {
      final response = await http.delete(
        Uri.parse("http://192.168.1.24:5000/DeleteRilevazione/$id"),
      );

      print("STATUS DELETE RILEVAZIONE: ${response.statusCode}");
      print("BODY DELETE RILEVAZIONE: ${response.body}");

      if (response.statusCode == 200) {
        loadRilevazioni();
      } else {
        print("Errore deleteRilevazione: ${response.statusCode}");
        print("Risposta server: ${response.body}");
        mostraErrore();
      }
    } catch (e) {
      print("Errore in deleteRilevazione: $e");
      mostraErrore();
    }
  }

  Future<void> confermaEliminazione(String id) async {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text("Conferma eliminazione"),
        content: const Text("Sei sicuro di voler eliminare questa rilevazione?"),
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
              deleteRilevazione(id);
            },
            child: const Text(
              "Elimina",
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> updateRilevazione(String id) async {
    final idParcheggioController = TextEditingController();
    final timestampController = TextEditingController();
    final occupazioneController = TextEditingController();
    final postiLiberiController = TextEditingController();
    final postiOccupatiController = TextEditingController();

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text("Modifica Rilevazione"),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: idParcheggioController,
                decoration: const InputDecoration(
                  labelText: "ID parcheggio",
                  hintText: "Lascia vuoto per non modificare",
                ),
              ),
              TextField(
                controller: timestampController,
                decoration: const InputDecoration(
                  labelText: "Timestamp",
                  hintText: "Es. 2026-05-13T15:30:00",
                ),
              ),
              TextField(
                controller: occupazioneController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: "Occupazione percentuale",
                  hintText: "Es. 75.5",
                ),
              ),
              TextField(
                controller: postiLiberiController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: "Posti liberi",
                  hintText: "Lascia vuoto per non modificare",
                ),
              ),
              TextField(
                controller: postiOccupatiController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: "Posti occupati",
                  hintText: "Lascia vuoto per non modificare",
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext);
            },
            child: const Text("Annulla"),
          ),
          TextButton(
            onPressed: () async {
              try {
                final Map<String, dynamic> datiDaAggiornare = {};

                if (idParcheggioController.text.trim().isNotEmpty) {
                  datiDaAggiornare["id_parcheggio"] =
                      idParcheggioController.text.trim();
                }

                if (timestampController.text.trim().isNotEmpty) {
                  datiDaAggiornare["timestamp"] =
                      timestampController.text.trim();
                }

                if (occupazioneController.text.trim().isNotEmpty) {
                  datiDaAggiornare["occupazione_percentuale"] =
                      double.parse(occupazioneController.text.trim());
                }

                if (postiLiberiController.text.trim().isNotEmpty) {
                  datiDaAggiornare["posti_liberi"] =
                      int.parse(postiLiberiController.text.trim());
                }

                if (postiOccupatiController.text.trim().isNotEmpty) {
                  datiDaAggiornare["posti_occupati"] =
                      int.parse(postiOccupatiController.text.trim());
                }

                if (datiDaAggiornare.isEmpty) {
                  print("Errore updateRilevazione: nessun campo compilato");
                  Navigator.pop(dialogContext);
                  mostraErrore();
                  return;
                }

                final response = await http.patch(
                  Uri.parse("http://192.168.1.24:5000/UpdateRilevazione/$id"),
                  headers: {"Content-Type": "application/json"},
                  body: jsonEncode(datiDaAggiornare),
                );

                print("STATUS UPDATE RILEVAZIONE: ${response.statusCode}");
                print("BODY UPDATE RILEVAZIONE: ${response.body}");

                if (response.statusCode == 200) {
                  Navigator.pop(dialogContext);
                  loadRilevazioni();
                } else {
                  print("Errore updateRilevazione: ${response.statusCode}");
                  print("Risposta server: ${response.body}");

                  Navigator.pop(dialogContext);
                  mostraErrore();
                }
              } catch (e) {
                print("Errore in updateRilevazione: $e");

                Navigator.pop(dialogContext);
                mostraErrore();
              }
            },
            child: const Text("Salva"),
          ),
        ],
      ),
    );
  }

  String formatTimestamp(dynamic timestamp) {
    if (timestamp == null) {
      return "N/D";
    }

    return timestamp.toString().replaceFirst("T", " ");
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Gestisci Rilevazioni"),
      ),

      body: isLoading
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : rilevazioni.isEmpty
              ? const Center(
                  child: Text("Nessuna rilevazione trovata"),
                )
              : ListView.builder(
                  itemCount: rilevazioni.length,
                  itemBuilder: (_, i) {
                    final r = rilevazioni[i];

                    return Card(
                      margin: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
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
                                Icons.analytics,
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
                                    r["parcheggio"] ?? "Parcheggio sconosciuto",
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),

                                  const SizedBox(height: 8),

                                  Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Icon(
                                        Icons.confirmation_number,
                                        size: 18,
                                        color: Colors.grey,
                                      ),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          "ID parcheggio: ${r["id_parcheggio"] ?? "N/D"}",
                                          style: const TextStyle(fontSize: 14),
                                        ),
                                      ),
                                    ],
                                  ),

                                  const SizedBox(height: 5),

                                  Row(
                                    children: [
                                      const Icon(
                                        Icons.access_time,
                                        size: 18,
                                        color: Colors.grey,
                                      ),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          "Data: ${formatTimestamp(r["timestamp"])}",
                                          style: const TextStyle(fontSize: 14),
                                        ),
                                      ),
                                    ],
                                  ),

                                  const SizedBox(height: 5),

                                  Row(
                                    children: [
                                      const Icon(
                                        Icons.percent,
                                        size: 18,
                                        color: Colors.grey,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        "Occupazione: ${r["occupazione_percentuale"] ?? "N/D"}%",
                                        style: const TextStyle(fontSize: 14),
                                      ),
                                    ],
                                  ),

                                  const SizedBox(height: 5),

                                  Row(
                                    children: [
                                      const Icon(
                                        Icons.event_available,
                                        size: 18,
                                        color: Colors.grey,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        "Posti liberi: ${r["posti_liberi"] ?? "N/D"}",
                                        style: const TextStyle(fontSize: 14),
                                      ),
                                    ],
                                  ),

                                  const SizedBox(height: 5),

                                  Row(
                                    children: [
                                      const Icon(
                                        Icons.event_busy,
                                        size: 18,
                                        color: Colors.grey,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        "Posti occupati: ${r["posti_occupati"] ?? "N/D"}",
                                        style: const TextStyle(fontSize: 14),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),

                            Column(
                              children: [
                                IconButton(
                                  icon: const Icon(
                                    Icons.edit,
                                    color: Colors.blue,
                                  ),
                                  tooltip: "Modifica",
                                  onPressed: () => updateRilevazione(r["_id"]),
                                ),
                                IconButton(
                                  icon: const Icon(
                                    Icons.delete,
                                    color: Colors.red,
                                  ),
                                  tooltip: "Elimina",
                                  onPressed: () =>
                                      confermaEliminazione(r["_id"]),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}