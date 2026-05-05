import 'package:flutter/material.dart';

void main() {
  runApp(const SmartParkingBologna());
}

class SmartParkingBologna extends StatelessWidget {
  const SmartParkingBologna({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      theme: 
        ThemeData(
          colorScheme: ColorScheme.fromSeed(
            seedColor: Colors.red,
          )
        ),
      home: SmartParkingBolognaHomePage()
    );
  }
}

class SmartParkingBolognaHomePage extends StatefulWidget {
  const SmartParkingBolognaHomePage({super.key});

  @override
  State<SmartParkingBolognaHomePage> createState() => _SmartParkingBolognaHomePageState();
}

class _SmartParkingBolognaHomePageState extends State<SmartParkingBolognaHomePage> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Smart Parking Bologna'),
        backgroundColor:Theme.of(context).colorScheme.primary,
      ),
    );
  }
}