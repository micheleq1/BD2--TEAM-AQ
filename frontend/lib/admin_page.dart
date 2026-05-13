import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:smartparkingbologna/admin_page_parcheggi.dart';
import 'package:smartparkingbologna/admin_page_rilevazioni.dart';
import 'package:smartparkingbologna/admin_page_utenti.dart';

class AdminPage extends StatefulWidget {
  const AdminPage({super.key});

  @override
  State<AdminPage> createState() => _AdminPageState();
}

class _AdminPageState extends State<AdminPage> {

  List parcheggi = [];

  @override
  void initState() {
    super.initState();
    
  }

  

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Admin Panel")),

      body: ListView(
  children: [

    // 🔹 GESTISCI UTENTI
    Card(
      margin: const EdgeInsets.all(10),
      child: ListTile(
        leading: const Icon(Icons.people),
        title: const Text("Gestisci utenti"),
        trailing: const Icon(Icons.arrow_forward_ios),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AdminPageUtenti()),
          );
        },
      ),
    ),

    // 🔹 GESTISCI PARCHEGGI
        Card(
        margin: const EdgeInsets.all(10),
        child: ListTile(
          leading: const Icon(Icons.local_parking),
          title: const Text("Gestisci parcheggi"),
          trailing: const Icon(Icons.arrow_forward_ios),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const AdminPageParcheggi(),
              ),
            );
          },
        ),
      ),

    // 🔹 GESTISCI RILEVAZIONI
    Card(
      margin: const EdgeInsets.all(10),
      child: ListTile(
        leading: const Icon(Icons.analytics),
        title: const Text("Gestisci rilevazioni"),
        trailing: const Icon(Icons.arrow_forward_ios),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AdminPageRilevazioni()),
          );
        },
      ),
    ),

  ],
),
    );
  }
}