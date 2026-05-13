import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'home_page.dart';
import 'registrazione.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {

  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  Future<void> _login() async {
  try {
    final response = await http.post(
      Uri.parse("http://10.0.2.2:8000/login"),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({
        "email": emailController.text,
        "password": passwordController.text,
      }),
    );

    final data = json.decode(response.body);

if (response.statusCode == 200) {
  final prefs = await SharedPreferences.getInstance();

  await prefs.setBool("isLogged", true);
  await prefs.setBool("isAdmin", data["admin"] ?? false);

  Navigator.pushReplacement(
    context,
    MaterialPageRoute(builder: (_) => const HomePage()),
  );
} else {
      // 🔥 PRENDE ERRORE DAL SERVER
      final errorMessage = data["detail"] ?? "Errore sconosciuto";

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(errorMessage)),
      );
    }

  } catch (e) {
    print("ERRORE REALE: $e");

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Errore di connessione")),
    );
  }
}

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Login")),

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

                const Icon(Icons.lock, size: 50, color: Colors.green),

                TextField(controller: emailController,
                    decoration: const InputDecoration(labelText: "Email")),

                TextField(controller: passwordController,
                    decoration: const InputDecoration(labelText: "Password"),
                    obscureText: true),

                const SizedBox(height: 20),

                ElevatedButton(
                  onPressed: _login,
                  child: const Text("Accedi"),
                ),

                TextButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const RegisterPage()),
                    );
                  },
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