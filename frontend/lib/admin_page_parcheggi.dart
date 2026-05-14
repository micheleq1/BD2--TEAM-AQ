import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class AdminPageParcheggi extends StatefulWidget {
  const AdminPageParcheggi({super.key});

  @override
  State<AdminPageParcheggi> createState() => _AdminPageParcheggiState();
}

class _AdminPageParcheggiState extends State<AdminPageParcheggi> {

  List parcheggi = [];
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
    loadParcheggi();
  }

  Future<void> loadParcheggi() async {
  try {
    final response = await http.get(
      Uri.parse("http://192.168.1.24:5000/ListaParcheggi"),
    );

    print("STATUS LOAD: ${response.statusCode}");
    print("BODY LOAD: ${response.body}");

    if (response.statusCode == 200) {
      setState(() {
        parcheggi = json.decode(response.body);
      });
    } else {
      print("Errore loadParcheggi: ${response.statusCode}");
      print("Risposta server: ${response.body}");
    }
  } catch (e) {
  print("Errore in loadParcheggi: $e");
  mostraErroreConnessione();
}
}

Future<void> deleteParcheggio(String id) async {
  try {
    final response = await http.delete(
      Uri.parse("http://192.168.1.24:5000/DeleteParcheggio/$id"),
    );

    print("STATUS DELETE: ${response.statusCode}");
    print("BODY DELETE: ${response.body}");

    if (response.statusCode == 200) {
      loadParcheggi();
    } else {
      print("Errore deleteParcheggio: ${response.statusCode}");
      print("Risposta server: ${response.body}");
    }
  } catch (e) {
    print("Errore in deleteParcheggio: $e");
  }
}

  Future<void> confermaEliminazione(String id) async {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text("Conferma eliminazione"),
        content: const Text("Sei sicuro di voler eliminare questo parcheggio?"),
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
              deleteParcheggio(id);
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

Future<void> updateParcheggio(String id) async {
  final nomeController = TextEditingController();
  final postiController = TextEditingController();
  final cittaController = TextEditingController();
  final latController = TextEditingController();
  final lonController = TextEditingController();

  showDialog(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text("Modifica Parcheggio"),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nomeController,
              decoration: const InputDecoration(
                labelText: "Nome",
                hintText: "Lascia vuoto per non modificare",
              ),
            ),
            TextField(
              controller: postiController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: "Posti totali",
                hintText: "Lascia vuoto per non modificare",
              ),
            ),
            TextField(
              controller: cittaController,
              decoration: const InputDecoration(
                labelText: "Città",
                hintText: "Lascia vuoto per non modificare",
              ),
            ),
            TextField(
              controller: latController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: "Latitudine",
                hintText: "Lascia vuoto per non modificare",
              ),
            ),
            TextField(
              controller: lonController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: "Longitudine",
                hintText: "Lascia vuoto per non modificare",
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () async {
            try {
              final Map<String, dynamic> datiDaAggiornare = {};

              if (nomeController.text.trim().isNotEmpty) {
                datiDaAggiornare["nome"] = nomeController.text.trim();
              }

              if (postiController.text.trim().isNotEmpty) {
                datiDaAggiornare["posti_totali"] =
                    int.parse(postiController.text.trim());
              }

              if (cittaController.text.trim().isNotEmpty) {
                datiDaAggiornare["città"] = cittaController.text.trim();
              }

              if (latController.text.trim().isNotEmpty &&
                  lonController.text.trim().isNotEmpty) {
                datiDaAggiornare["coordinate"] = [
                  double.parse(latController.text.trim()),
                  double.parse(lonController.text.trim()),
                ];
              }

              if (datiDaAggiornare.isEmpty) {
                print("Errore updateParcheggio: nessun campo compilato");

                Navigator.pop(dialogContext);

                mostraErroreConnessione();
                return;
              }

              final response = await http.patch(
                Uri.parse("http://192.168.1.24:5000/UpdateParcheggio/$id"),
                headers: {"Content-Type": "application/json"},
                body: jsonEncode(datiDaAggiornare),
              );

              print("STATUS UPDATE: ${response.statusCode}");
              print("BODY UPDATE: ${response.body}");

              if (response.statusCode == 200) {
                Navigator.pop(dialogContext);
                loadParcheggi();
              } else {
                print("Errore updateParcheggio: ${response.statusCode}");
                print("Risposta server: ${response.body}");

                Navigator.pop(dialogContext);

                mostraErroreConnessione();
              }
            } catch (e) {
              print("Errore in updateParcheggio: $e");

              Navigator.pop(dialogContext);

              mostraErroreConnessione();
            }
          },
          child: const Text("Salva"),
        ),
      ],
    ),
  );
}

Future<void> createParcheggio() async {
  final nomeController = TextEditingController();
  final postiController = TextEditingController();
  final cittaController = TextEditingController();
  final latController = TextEditingController();
  final lonController = TextEditingController();

  showDialog(
    context: context,
    builder: (_) => AlertDialog(
      title: const Text("Nuovo Parcheggio"),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nomeController,
              decoration: const InputDecoration(labelText: "Nome"),
            ),
            TextField(
              controller: postiController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: "Posti totali"),
            ),
            TextField(
              controller: cittaController,
              decoration: const InputDecoration(labelText: "Città"),
            ),
            TextField(
              controller: latController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: "Latitudine"),
            ),
            TextField(
              controller: lonController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: "Longitudine"),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () async {
            try {
              final response = await http.post(
                Uri.parse("http://192.168.1.24:5000/CreaParcheggio"),
                headers: {"Content-Type": "application/json"},
                body: jsonEncode({
                  "nome": nomeController.text.trim(),
                  "posti_totali": int.parse(postiController.text.trim()),
                  "coordinate": [
                    double.parse(latController.text.trim()),
                    double.parse(lonController.text.trim()),
                  ],
                  "recensioni": [],
                  "città": cittaController.text.trim(),
                }),
              );

              print("STATUS CREATE: ${response.statusCode}");
              print("BODY CREATE: ${response.body}");

              if (response.statusCode == 201 || response.statusCode == 200) {
                if (!mounted) return;
                Navigator.pop(context);
                loadParcheggi();
              } else {
                print("Errore createParcheggio: ${response.statusCode}");
                print("Risposta server: ${response.body}");
              }
            } catch (e) {
  print("Errore in loadParcheggi: $e");
  mostraErroreConnessione();
}
          },
          child: const Text("Salva"),
        ),
      ],
    ),
  );
}

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Gestisci Parcheggi")),

      floatingActionButton: FloatingActionButton(
        onPressed: createParcheggio,
        child: const Icon(Icons.add),
      ),

      body: ListView.builder(
        itemCount: parcheggi.length,
        itemBuilder: (_, i) {
          final p = parcheggi[i];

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
            color: Colors.blue.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(
            Icons.local_parking,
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
                p["nome"] ?? "Senza nome",
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 8),

              Row(
                children: [
                  const Icon(Icons.location_city, size: 18, color: Colors.grey),
                  const SizedBox(width: 6),
                  Text(
                    "Città: ${p["città"] ?? "N/D"}",
                    style: const TextStyle(fontSize: 14),
                  ),
                ],
              ),

              const SizedBox(height: 5),

              Row(
                children: [
                  const Icon(Icons.event_seat, size: 18, color: Colors.grey),
                  const SizedBox(width: 6),
                  Text(
                    "Posti totali: ${p["posti_totali"] ?? "N/D"}",
                    style: const TextStyle(fontSize: 14),
                  ),
                ],
              ),

              const SizedBox(height: 5),

              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.map, size: 18, color: Colors.grey),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      "Coordinate: ${p["coordinate"] ?? "N/D"}",
                      style: const TextStyle(fontSize: 14),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        Column(
          children: [
            IconButton(
              icon: const Icon(Icons.edit, color: Colors.blue),
              tooltip: "Modifica",
              onPressed: () => updateParcheggio(p["_id"]),
            ),
            IconButton(
              icon: const Icon(Icons.delete, color: Colors.red),
              tooltip: "Elimina",
              onPressed: () => confermaEliminazione(p["_id"]),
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