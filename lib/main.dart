import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

void main() {
  runApp(const IsimsStudentApp());
}

class IsimsStudentApp extends StatefulWidget {
  const IsimsStudentApp({super.key});
  @override
  State<IsimsStudentApp> createState() => _IsimsStudentAppState();
}

class _IsimsStudentAppState extends State<IsimsStudentApp> {
  bool _isDark = false;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
            seedColor: Colors.blue,
            brightness: _isDark ? Brightness.dark : Brightness.light
        ),
        useMaterial3: true,
      ),
      home: LoginScreen(
          onThemeChanged: () => setState(() => _isDark = !_isDark),
          isDark: _isDark
      ),
    );
  }
}

// --- MODÈLE ---
class Module {
  String nom;
  double note;
  double coefficient;
  int absences;
  Module({required this.nom, required this.note, required this.coefficient, this.absences = 0});

  Map<String, dynamic> toJson() => {'n': nom, 'v': note, 'c': coefficient, 'a': absences};
  factory Module.fromJson(Map<String, dynamic> j) => Module(nom: j['n'], note: j['v'], coefficient: j['c'], absences: j['a'] ?? 0);
}

// --- LOGIN ---
class LoginScreen extends StatefulWidget {
  final VoidCallback onThemeChanged;
  final bool isDark;
  const LoginScreen({super.key, required this.onThemeChanged, required this.isDark});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _u = TextEditingController();
  final TextEditingController _p = TextEditingController();

  Future<void> _login() async {
    try {
      final data = await rootBundle.loadString('assets/mobile.txt');
      if (data.contains(_u.text) && data.contains(_p.text) && _u.text.isNotEmpty) {
        if (!mounted) return;
        Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (c) => MainNavigation(
                user: _u.text,
                onThemeChanged: widget.onThemeChanged,
                isDark: widget.isDark
            ))
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Identifiants incorrects")));
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Erreur de chargement des comptes")));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        actions: [
          IconButton(
              icon: Icon(widget.isDark ? Icons.light_mode : Icons.dark_mode),
              onPressed: widget.onThemeChanged
          )
        ],
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(30),
          child: Column(children: [
            Image.asset('assets/isims_logo.png', height: 120, errorBuilder: (c, e, s) => const Icon(Icons.school, size: 100)),
            const SizedBox(height: 10),
            const Text("ISIMS Student Portal", style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 30),
            TextField(controller: _u, decoration: const InputDecoration(labelText: "Utilisateur", border: OutlineInputBorder())),
            const SizedBox(height: 15),
            TextField(controller: _p, decoration: const InputDecoration(labelText: "Mot de passe", border: OutlineInputBorder()), obscureText: true),
            const SizedBox(height: 25),
            ElevatedButton(onPressed: _login, child: const Text("Se connecter")),
          ]),
        ),
      ),
    );
  }
}

// --- NAVIGATION PRINCIPALE ---
class MainNavigation extends StatefulWidget {
  final String user;
  final VoidCallback onThemeChanged;
  final bool isDark;
  const MainNavigation({super.key, required this.user, required this.onThemeChanged, required this.isDark});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _currentIndex = 0;
  List<Module> modules = [];

  @override
  void initState() {
    super.initState();
    _initData();
  }

  _initData() async {
    final p = await SharedPreferences.getInstance();
    final d = p.getStringList('data_${widget.user}');
    if (d == null) {
      modules = [
        Module(nom: "Développement Mobile", note: 0, coefficient: 3),
        Module(nom: "IA", note: 0, coefficient: 2),
        Module(nom: "Traitement d'Image", note: 0, coefficient: 2),
        Module(nom: "Réseaux", note: 0, coefficient: 2),
        Module(nom: "NoSQL", note: 0, coefficient: 2),
        Module(nom: "Web", note: 0, coefficient: 3),
        Module(nom: "Sécurité", note: 0, coefficient: 2),
        Module(nom: "Anglais", note: 0, coefficient: 1),
        Module(nom: "Gestion Projets", note: 0, coefficient: 1.5),
        Module(nom: "Culture Ent.", note: 0, coefficient: 1),
      ];
    } else {
      modules = d.map((e) => Module.fromJson(jsonDecode(e))).toList();
    }
    setState(() {});
  }

  _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setStringList('data_${widget.user}', modules.map((e) => jsonEncode(e.toJson())).toList());
  }

  Future<void> _launchURL() async {
    final Uri url = Uri.parse('https://isimsf.rnu.tn');
    if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
      throw Exception('Erreur URL');
    }
  }

  @override
  Widget build(BuildContext context) {
    final pages = [_buildGradePage(), _buildSchedulePage(), _buildContactPage()];
    return Scaffold(
      appBar: AppBar(
        title: Text("Espace : ${widget.user}"),
        actions: [
          IconButton(icon: const Icon(Icons.language), onPressed: _launchURL),
          IconButton(icon: Icon(widget.isDark ? Icons.light_mode : Icons.dark_mode), onPressed: widget.onThemeChanged),
          // BOUTON DE DÉCONNEXION
          IconButton(
              icon: const Icon(Icons.logout),
              onPressed: () {
                Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(builder: (c) => LoginScreen(
                        onThemeChanged: widget.onThemeChanged,
                        isDark: widget.isDark
                    ))
                );
              }
          ),
        ],
      ),
      body: pages[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (i) => setState(() => _currentIndex = i),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.grade), label: "Notes"),
          BottomNavigationBarItem(icon: Icon(Icons.event), label: "Emploi & Abs"),
          BottomNavigationBarItem(icon: Icon(Icons.people), label: "Profs"),
        ],
      ),
    );
  }

  Widget _buildGradePage() {
    double totalP = 0; double totalC = 0;
    for (var m in modules) { totalP += (m.note * m.coefficient); totalC += m.coefficient; }
    double moy = totalC == 0 ? 0 : totalP / totalC;

    return Column(children: [
      Card(
        margin: const EdgeInsets.all(15),
        color: moy >= 10 ? Colors.green.shade50 : Colors.red.shade50,
        child: ListTile(
          title: const Text("Moyenne Générale", style: TextStyle(fontWeight: FontWeight.bold)),
          trailing: Text("${moy.toStringAsFixed(2)}", style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
        ),
      ),
      Expanded(
        child: ListView.builder(
          itemCount: modules.length,
          itemBuilder: (c, i) {
            bool elim = modules[i].absences > 3 || (modules[i].note < 8 && modules[i].note > 0);
            return ListTile(
              tileColor: elim ? Colors.red.shade50 : null,
              title: Text(modules[i].nom),
              subtitle: Text("Note: ${modules[i].note} | Abs: ${modules[i].absences}"),
              trailing: IconButton(icon: const Icon(Icons.edit), onPressed: () => _editNote(i)),
            );
          },
        ),
      ),
    ]);
  }

  Widget _buildSchedulePage() {
    return ListView(padding: const EdgeInsets.all(15), children: [
      const Text("Suivi des Absences (> 3 = Éliminé)", style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
      ...modules.map((m) => ListTile(
        title: Text(m.nom, style: const TextStyle(fontSize: 13)),
        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
          IconButton(icon: const Icon(Icons.remove), onPressed: () { setState(() => m.absences > 0 ? m.absences-- : null); _save(); }),
          Text("${m.absences}", style: TextStyle(fontWeight: FontWeight.bold, color: m.absences > 3 ? Colors.red : null)),
          IconButton(icon: const Icon(Icons.add), onPressed: () { setState(() => m.absences++); _save(); }),
        ]),
      )),
    ]);
  }

  Widget _buildContactPage() {
    final List<Map<String, String>> profs = [
      {"n": "Mme. Mouna Rkik", "m": "Développement Mobile", "e": "mouna.rkik@isims.tn"},
      {"n": "M. Ben Ali", "m": "Frameworks Web", "e": "benali@isims.tn"},
      {"n": "Mme. Trabelsi", "m": "IA", "e": "trabelsi@isims.tn"},
      {"n": "M. Sellami", "m": "Réseaux", "e": "sellami@isims.tn"},
    ];

    return ListView.builder(
      itemCount: profs.length,
      itemBuilder: (c, i) => Card(
        margin: const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
        child: ListTile(
          leading: CircleAvatar(child: Text(profs[i]['n']![0])),
          title: Text(profs[i]['n']!, style: const TextStyle(fontWeight: FontWeight.bold)),
          subtitle: Text("${profs[i]['m']} - ${profs[i]['e']}"),
          trailing: const Icon(Icons.email_outlined, color: Colors.blue),
        ),
      ),
    );
  }

  void _editNote(int i) {
    final c = TextEditingController(text: modules[i].note.toString());
    showDialog(context: context, builder: (ctx) => AlertDialog(
      title: Text(modules[i].nom),
      content: TextField(controller: c, keyboardType: TextInputType.number),
      actions: [ElevatedButton(onPressed: () {
        setState(() => modules[i].note = double.tryParse(c.text) ?? 0);
        _save();
        Navigator.pop(context);
      }, child: const Text("OK"))],
    ));
  }
}