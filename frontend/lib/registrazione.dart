import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'home_page.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();

  final nome = TextEditingController();
  final cognome = TextEditingController();
  final email = TextEditingController();
  final password = TextEditingController();
  final confermaPassword = TextEditingController();

  bool _isLoading = false;
  bool _passwordVisible = false;
  bool _confermaPasswordVisible = false;

  // --- Validatori client-side ---

  String? _validaNome(String? value) {
    if (value == null || value.trim().isEmpty) {
      return "Il nome è obbligatorio";
    }
    return null;
  }

  String? _validaCognome(String? value) {
    if (value == null || value.trim().isEmpty) {
      return "Il cognome è obbligatorio";
    }
    return null;
  }

  String? _validaEmail(String? value) {
    if (value == null || value.trim().isEmpty) {
      return "L'email è obbligatoria";
    }
    final pattern = RegExp(r"^[^\s@]+@[^\s@]+\.[^\s@]+$");
    if (!pattern.hasMatch(value.trim())) {
      return "Formato email non valido";
    }
    return null;
  }

  String? _validaPassword(String? value) {
    if (value == null || value.trim().isEmpty) {
      return "La password è obbligatoria";
    }
    if (value.trim().length < 8) {
      return "La password deve contenere almeno 8 caratteri";
    }
    final contieneLettera = value.trim().split('').any((c) => RegExp(r'[a-zA-Z]').hasMatch(c));
    final contieneNumero = value.trim().split('').any((c) => RegExp(r'[0-9]').hasMatch(c));
    if (!contieneLettera || !contieneNumero) {
      return "La password deve contenere almeno una lettera e un numero";
    }
    return null;
  }

  String? _validaConfermaPassword(String? value) {
    if (value == null || value.trim().isEmpty) {
      return "Conferma la password";
    }
    if (value.trim() != password.text.trim()) {
      return "Le password non coincidono";
    }
    return null;
  }

  // --- Registrazione ---

  Future<void> register() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final response = await http.post(
        Uri.parse("http://10.0.2.2:8000/CreaUtente"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "nome": nome.text.trim(),
          "cognome": cognome.text.trim(),
          "email": email.text.trim().toLowerCase(),
          "password": password.text.trim(),
          "ruolo": "user",
          "preferiti": [],
        }),
      );

      print("STATUS REGISTRAZIONE: ${response.statusCode}");
      print("BODY REGISTRAZIONE: ${response.body}");

      if (!mounted) return;

      if (response.statusCode == 201 || response.statusCode == 200) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Registrazione completata! Accedi ora."),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const HomePage()),
        );
      } else {
        // Legge il messaggio di errore restituito dall'API
        String messaggio = "Errore durante la registrazione";
        try {
          final data = jsonDecode(response.body);
          if (data["detail"] != null) {
            messaggio = data["detail"];
          }
        } catch (_) {}

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(messaggio),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      print("ERRORE REGISTRAZIONE: $e");
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Errore di connessione al server"),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    nome.dispose();
    cognome.dispose();
    email.dispose();
    password.dispose();
    confermaPassword.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Registrazione")),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.person_add, size: 50, color: Colors.green),
                    const SizedBox(height: 16),
                    const Text(
                      "Crea il tuo account",
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Nome
                    TextFormField(
                      controller: nome,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: "Nome",
                        prefixIcon: Icon(Icons.person_outline),
                        border: OutlineInputBorder(),
                      ),
                      validator: _validaNome,
                    ),
                    const SizedBox(height: 14),

                    // Cognome
                    TextFormField(
                      controller: cognome,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: "Cognome",
                        prefixIcon: Icon(Icons.person_outline),
                        border: OutlineInputBorder(),
                      ),
                      validator: _validaCognome,
                    ),
                    const SizedBox(height: 14),

                    // Email
                    TextFormField(
                      controller: email,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        labelText: "Email",
                        prefixIcon: Icon(Icons.email_outlined),
                        border: OutlineInputBorder(),
                      ),
                      validator: _validaEmail,
                    ),
                    const SizedBox(height: 14),

                    // Password
                    TextFormField(
                      controller: password,
                      obscureText: !_passwordVisible,
                      decoration: InputDecoration(
                        labelText: "Password",
                        prefixIcon: const Icon(Icons.lock_outline),
                        border: const OutlineInputBorder(),
                        helperText: "Minimo 8 caratteri, con almeno una lettera e un numero",
                        helperMaxLines: 2,
                        suffixIcon: IconButton(
                          icon: Icon(
                            _passwordVisible
                                ? Icons.visibility_off
                                : Icons.visibility,
                          ),
                          onPressed: () {
                            setState(() => _passwordVisible = !_passwordVisible);
                          },
                        ),
                      ),
                      validator: _validaPassword,
                    ),
                    const SizedBox(height: 14),

                    // Conferma password
                    TextFormField(
                      controller: confermaPassword,
                      obscureText: !_confermaPasswordVisible,
                      decoration: InputDecoration(
                        labelText: "Conferma password",
                        prefixIcon: const Icon(Icons.lock_outline),
                        border: const OutlineInputBorder(),
                        suffixIcon: IconButton(
                          icon: Icon(
                            _confermaPasswordVisible
                                ? Icons.visibility_off
                                : Icons.visibility,
                          ),
                          onPressed: () {
                            setState(() =>
                                _confermaPasswordVisible = !_confermaPasswordVisible);
                          },
                        ),
                      ),
                      validator: _validaConfermaPassword,
                    ),
                    const SizedBox(height: 24),

                    // Bottone registrazione
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : register,
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: _isLoading
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Text(
                                "Registrati",
                                style: TextStyle(fontSize: 16),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}