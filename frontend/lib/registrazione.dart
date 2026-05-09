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

  final nome = TextEditingController();
  final cognome = TextEditingController();
  final email = TextEditingController();
  final password = TextEditingController();

  Future<void> register() async {

    final response = await http.post(
      Uri.parse("http://192.168.1.47:5000/CreaUtente"),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({
        "nome": nome.text,
        "cognome": cognome.text,
        "email": email.text,
        "password": password.text,
        "ruolo": "user",
        "preferiti": []
      }),
    );

    if (response.statusCode == 201) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const HomePage()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Registrazione")),

      body: Center(
        child: Card(
          margin: const EdgeInsets.all(20),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20)),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [

                TextField(controller: nome,
                    decoration: const InputDecoration(labelText: "Nome")),

                TextField(controller: cognome,
                    decoration: const InputDecoration(labelText: "Cognome")),

                TextField(controller: email,
                    decoration: const InputDecoration(labelText: "Email")),

                TextField(controller: password,
                    decoration: const InputDecoration(labelText: "Password"),
                    obscureText: true),

                const SizedBox(height: 20),

                ElevatedButton(
                  onPressed: register,
                  child: const Text("Registrati"),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}