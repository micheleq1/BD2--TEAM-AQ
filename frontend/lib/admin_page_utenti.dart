import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class AdminPageUtenti extends StatefulWidget {
  const AdminPageUtenti({super.key});

  @override
  State<AdminPageUtenti> createState() => _AdminPageUtentiState();
}

class _AdminPageUtentiState extends State<AdminPageUtenti> {
  List utenti = [];
  bool isLoading = true;

  void mostraErroreConnessione() {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text("Errore, controlla di aver inserito i dati correttamente"),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    loadUtenti();
  }

  Future<void> loadUtenti() async {
    try {
      final response = await http.get(
        Uri.parse("http://192.168.1.24:5000/ListaUtenti"),
      );

      print("STATUS LOAD UTENTI: ${response.statusCode}");
      print("BODY LOAD UTENTI: ${response.body}");

      if (response.statusCode == 200) {
        setState(() {
          utenti = jsonDecode(response.body);
          isLoading = false;
        });
      } else {
        print("Errore loadUtenti: ${response.statusCode}");
        print("Risposta server: ${response.body}");

        setState(() {
          isLoading = false;
        });

        mostraErroreConnessione();
      }
    } catch (e) {
      print("Errore in loadUtenti: $e");

      setState(() {
        isLoading = false;
      });

      mostraErroreConnessione();
    }
  }

  Future<void> deleteUtente(String id) async {
    try {
      final response = await http.delete(
        Uri.parse("http://192.168.1.24:5000/DeleteUtente/$id"),
      );

      print("STATUS DELETE UTENTE: ${response.statusCode}");
      print("BODY DELETE UTENTE: ${response.body}");

      if (response.statusCode == 200) {
        loadUtenti();
      } else {
        print("Errore deleteUtente: ${response.statusCode}");
        print("Risposta server: ${response.body}");

        mostraErroreConnessione();
      }
    } catch (e) {
      print("Errore in deleteUtente: $e");
      mostraErroreConnessione();
    }
  }

  Future<void> confermaEliminazione(String id) async {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text("Conferma eliminazione"),
        content: const Text("Sei sicuro di voler eliminare questo utente?"),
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
              deleteUtente(id);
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Gestisci Utenti"),
      ),

      body: isLoading
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : utenti.isEmpty
              ? const Center(
                  child: Text("Nessun utente trovato"),
                )
              : ListView.builder(
                  itemCount: utenti.length,
                  itemBuilder: (_, i) {
                    final u = utenti[i];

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
                                color: Colors.blue.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(
                                Icons.person,
                                color: Colors.blue,
                                size: 30,
                              ),
                            ),

                            const SizedBox(width: 12),

                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    "${u["nome"] ?? "Senza nome"} ${u["cognome"] ?? ""}",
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
                                        Icons.email,
                                        size: 18,
                                        color: Colors.grey,
                                      ),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          "Email: ${u["email"] ?? "N/D"}",
                                          style: const TextStyle(fontSize: 14),
                                        ),
                                      ),
                                    ],
                                  ),

                                  const SizedBox(height: 5),

                                  Row(
                                    children: [
                                      const Icon(
                                        Icons.admin_panel_settings,
                                        size: 18,
                                        color: Colors.grey,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        "Ruolo: ${u["ruolo"] ?? "N/D"}",
                                        style: const TextStyle(fontSize: 14),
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
                              tooltip: "Elimina",
                              onPressed: () => confermaEliminazione(u["_id"]),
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