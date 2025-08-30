import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
import 'dart:convert';

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: const FormPage(),
    );
  }
}

class FormPage extends StatefulWidget {
  const FormPage({super.key});
  @override
  _FormPageState createState() => _FormPageState();
}

class _FormPageState extends State<FormPage> {
  final _formKey = GlobalKey<FormState>();
  final _nomController = TextEditingController();
  final _emailController = TextEditingController();
  final _brandController = TextEditingController();
  final _modelController = TextEditingController();
  final _problemController = TextEditingController();

  File? _image;
  final picker = ImagePicker();
  bool _isSending = false;

  final String flaskBaseUrl = 'http://192.168.1.107:5000/upload';

  Future pickImage() async {
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) setState(() => _image = File(pickedFile.path));
  }

  Future takePhoto() async {
    final pickedFile = await picker.pickImage(source: ImageSource.camera);
    if (pickedFile != null) setState(() => _image = File(pickedFile.path));
  }

  void sendWhatsApp() async {
    String msg =
        'Nom: ${_nomController.text}\nEmail: ${_emailController.text}\nMarque: ${_brandController.text}\nModèle: ${_modelController.text}\nProblème: ${_problemController.text}';
    final url = Uri.parse('https://wa.me/781068689?text=${Uri.encodeComponent(msg)}');
    if (await canLaunchUrl(url)) await launchUrl(url);
  }

  Future<void> sendEmail() async {
    if (_isSending) return;
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSending = true);

    // === 1️⃣ Envoi via EmailJS ===
    const serviceId = 'service_2fcmjz5';
    const templateId = 'template_ogd7z39';
    const userId = 'UCDyNvKGT2h78FROq';
    final url = Uri.parse('https://api.emailjs.com/api/v1.0/email/send');

    final response = await http.post(
      url,
      headers: {
        'origin': 'http://localhost',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'service_id': serviceId,
        'template_id': templateId,
        'user_id': userId,
        'template_params': {
          'user_name': _nomController.text,
          'user_email': _emailController.text,
          'user_phone': '', // tu peux mettre un champ si tu veux
          'brand': _brandController.text,
          'model': _modelController.text,
          'problem_desc': _problemController.text,
        }
      }),
    );

    if (response.statusCode == 200) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('✅ Email envoyé avec succès')),
      );
      _nomController.clear();
      _emailController.clear();
      _brandController.clear();
      _modelController.clear();
      _problemController.clear();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur EmailJS: ${response.statusCode}')),
      );
    }

    // === 2️⃣ Envoi au backend uniquement si photo ===
    if (_image != null) {
      var request = http.MultipartRequest('POST', Uri.parse(flaskBaseUrl));
      request.fields['nom'] = _nomController.text;
      request.fields['email'] = _emailController.text;
      request.fields['brand'] = _brandController.text;
      request.fields['model'] = _modelController.text;
      request.fields['problem'] = _problemController.text;
      request.files.add(await http.MultipartFile.fromPath('file', _image!.path));
      try {
        await request.send();
      } catch (e) {
        debugPrint('Erreur upload photo: $e');
      }
      setState(() => _image = null);
    }

    setState(() => _isSending = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Formulaire Support')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              TextFormField(controller: _nomController, decoration: const InputDecoration(labelText: 'Nom'), validator: (v) => v!.isEmpty ? 'Requis' : null),
              TextFormField(controller: _emailController, decoration: const InputDecoration(labelText: 'Email'), validator: (v) => v!.isEmpty ? 'Requis' : null),
              TextFormField(controller: _brandController, decoration: const InputDecoration(labelText: 'Marque')),
              TextFormField(controller: _modelController, decoration: const InputDecoration(labelText: 'Modèle')),
              TextFormField(controller: _problemController, decoration: const InputDecoration(labelText: 'Problème'), maxLines: 3),
              const SizedBox(height: 10),
              Row(
                children: [
                  ElevatedButton(onPressed: takePhoto, child: const Text('Prendre photo')),
                  const SizedBox(width: 10),
                  ElevatedButton(onPressed: pickImage, child: const Text('Galerie')),
                ],
              ),
              if (_image != null) Image.file(_image!, height: 150),
              const SizedBox(height: 20),
              ElevatedButton(onPressed: sendWhatsApp, child: const Text('Envoyer WhatsApp')),
              ElevatedButton(onPressed: sendEmail, child: _isSending ? const CircularProgressIndicator() : const Text('Envoyer Email')),
            ],
          ),
        ),
      ),
    );
  }
}
