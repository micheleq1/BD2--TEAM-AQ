import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ProfiloPage extends StatefulWidget {
  final Map<String, dynamic> utente;

  const ProfiloPage({
    super.key,
    required this.utente,
  });

  @override
  State<ProfiloPage> createState() => _ProfiloPageState();
}

class _ProfiloPageState extends State<ProfiloPage> {
  late Map<String, dynamic> utente;

  @override
  void initState() {
    super.initState();
    utente = Map<String, dynamic>.from(widget.utente);
  }

  void mostraErrore() {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text("Errore, controlla di aver inserito i dati correttamente"),
      ),
    );
  }

  void mostraSuccesso() {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text("Profilo aggiornato correttamente"),
      ),
    );
  }

  Future<void> salvaUtenteAggiornato(Map<String, dynamic> nuovoUtente) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString("utente", jsonEncode(nuovoUtente));
    await prefs.setBool("isAdmin", nuovoUtente["ruolo"] == "admin");
  }

  Future<void> aggiornaProfilo() async {
    final nomeController = TextEditingController(text: utente["nome"] ?? "");
    final cognomeController = TextEditingController(text: utente["cognome"] ?? "");
    final emailController = TextEditingController(text: utente["email"] ?? "");
    final passwordController = TextEditingController();

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text("Modifica profilo"),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nomeController,
                decoration: const InputDecoration(
                  labelText: "Nome",
                ),
              ),
              TextField(
                controller: cognomeController,
                decoration: const InputDecoration(
                  labelText: "Cognome",
                ),
              ),
              TextField(
                controller: emailController,
                decoration: const InputDecoration(
                  labelText: "Email",
                ),
              ),
              TextField(
                controller: passwordController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: "Nuova password",
                  hintText: "Lascia vuoto per non modificarla",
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

                if (nomeController.text.trim().isNotEmpty) {
                  datiDaAggiornare["nome"] = nomeController.text.trim();
                }

                if (cognomeController.text.trim().isNotEmpty) {
                  datiDaAggiornare["cognome"] = cognomeController.text.trim();
                }

                if (emailController.text.trim().isNotEmpty) {
                  datiDaAggiornare["email"] = emailController.text.trim();
                }

                if (passwordController.text.trim().isNotEmpty) {
                  datiDaAggiornare["password"] = passwordController.text.trim();
                }

                if (datiDaAggiornare.isEmpty) {
                  Navigator.pop(dialogContext);
                  mostraErrore();
                  return;
                }

                final response = await http.patch(
                  Uri.parse(
                    "http://192.168.1.24:5000/UpdateUtente/${utente["_id"]}",
                  ),
                  headers: {
                    "Content-Type": "application/json",
                  },
                  body: jsonEncode(datiDaAggiornare),
                );

                print("STATUS UPDATE PROFILO: ${response.statusCode}");
                print("BODY UPDATE PROFILO: ${response.body}");

                if (response.statusCode == 200) {
                  final utenteAggiornato = jsonDecode(response.body);

                  await salvaUtenteAggiornato(utenteAggiornato);

                  setState(() {
                    utente = utenteAggiornato;
                  });

                  if (!mounted) return;

                  Navigator.pop(dialogContext);
                  mostraSuccesso();
                } else {
                  print("Errore update profilo: ${response.statusCode}");
                  print("Risposta server: ${response.body}");

                  Navigator.pop(dialogContext);
                  mostraErrore();
                }
              } catch (e) {
                print("Errore in aggiornaProfilo: $e");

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

  Widget infoRow({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            size: 20,
            color: Colors.grey,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              "$label: $value",
              style: const TextStyle(
                fontSize: 15,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final nome = utente["nome"] ?? "N/D";
    final cognome = utente["cognome"] ?? "N/D";
    final email = utente["email"] ?? "N/D";
    final ruolo = utente["ruolo"] ?? "user";

    return Scaffold(
      appBar: AppBar(
        title: const Text("Profilo"),
      ),

      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            elevation: 3,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: CircleAvatar(
                      radius: 42,
                      backgroundColor: Colors.blue.withOpacity(0.1),
                      child: const Icon(
                        Icons.person,
                        size: 48,
                        color: Colors.blue,
                      ),
                    ),
                  ),

                  const SizedBox(height: 18),

                  Center(
                    child: Text(
                      "$nome $cognome",
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  infoRow(
                    icon: Icons.person,
                    label: "Nome",
                    value: nome,
                  ),

                  infoRow(
                    icon: Icons.person_outline,
                    label: "Cognome",
                    value: cognome,
                  ),

                  infoRow(
                    icon: Icons.email,
                    label: "Email",
                    value: email,
                  ),

                  infoRow(
                    icon: Icons.admin_panel_settings,
                    label: "Ruolo",
                    value: ruolo,
                  ),

                  const SizedBox(height: 16),

                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: aggiornaProfilo,
                      icon: const Icon(Icons.edit),
                      label: const Text("Modifica profilo"),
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