import 'package:flutter/material.dart';
// Personale
import 'personal/profile_screen.dart';
import 'personal/records_screen.dart';
import 'personal/goals_screen.dart';

// Allenamento
import 'workout/routine_screen.dart';
import 'workout/workout_prog_screen.dart';
import 'workout/ex_handbook_screen.dart';

// Nutrizione
import 'nutrition/diario_pasti.dart';
import 'nutrition/diet_screen.dart';
import 'nutrition/nut_handbook_screen.dart';

// Statistiche
import 'stats/stats_screen.dart';

class HomeScreen extends StatefulWidget {
  static const routeName = '/home';
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;

  final List<String> _titles = [
    'Personale',
    'Allenamento',
    'Nutrizione',
    'Statistiche',
  ];

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  // ------------------- PERSONAL -------------------
  Widget _buildPersonalSection() {
    return _buildGridSection([
      _buildCard(Icons.person, 'Il mio profilo', () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const ProfileScreen()),
        );
      }),
      _buildCard(Icons.monitor_weight_outlined, 'Le mie misurazioni', () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const RecordsScreen()),
        );
      }),
      _buildCard(Icons.flag_circle, 'I miei obiettivi', () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const GoalsScreen()),
        );
      }),
    ]);
  }

  // ------------------- WORKOUT -------------------
  Widget _buildWorkoutSection() {
    return _buildGridSection([
      _buildCard(Icons.calendar_month_outlined, 'La mia routine', () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const RoutineScreen()),
        );
      }),
      _buildCard(Icons.view_list, 'Programmi di allenamento', () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const WorkoutProgScreen()),
        );
      }),
      _buildCard(Icons.book, 'Manuale degli esercizi', () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const ExHandbookScreen()),
        );
      }),
    ]);
  }

  // ------------------- NUTRITION -------------------
  Widget _buildNutritionSection() {
    return _buildGridSection([
      _buildCard(Icons.food_bank_outlined, 'Registrazione pasti', () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const DiarioPastiScreen()),
        );
      }),
      _buildCard(Icons.table_chart, 'La mia dieta', () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const DietScreen()),
        );
      }),
      _buildCard(Icons.menu_book_outlined, 'Dizionario alimentare', () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const NutHandbookScreen()),
        );
      }),
    ]);
  }

  // ------------------- STATS -------------------
  Widget _buildStatsSection() {
    return const StatsScreen();
  }

  // ------------------- CARD GENERATOR -------------------
  Widget _buildCard(IconData icon, String title, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Card(
        child: Container(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 48, color: Theme.of(context).primaryColor),
              const SizedBox(height: 12),
              Text(
                title,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ------------------- GRID WRAPPER -------------------
  Widget _buildGridSection(List<Widget> cards) {
    return GridView.count(
      crossAxisCount: 1,
      padding: const EdgeInsets.all(16),
      crossAxisSpacing: 16,
      mainAxisSpacing: 16,
      childAspectRatio: 2,
      children: cards,
    );
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> sections = [
      _buildPersonalSection(),
      _buildWorkoutSection(),
      _buildNutritionSection(),
      _buildStatsSection(),
    ];

    final Color selectedColor = Theme.of(context).primaryColor;
    final Color unselectedColor = Colors.grey;

    return Scaffold(
      appBar: AppBar(
        title: Text(_titles[_selectedIndex]),
        centerTitle: true,
      ),
      body: sections[_selectedIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: _onItemTapped,
        type: BottomNavigationBarType.fixed,

        // Colori (unificano icona e label)
        selectedItemColor: selectedColor,
        unselectedItemColor: unselectedColor,

        // ** Mostra la label SOLO quando NON selezionato **
        showSelectedLabels: false,
        showUnselectedLabels: true,

        // L'effetto Splash/Ripple è il comportamento di default qui.

        items: [
          // Item 1: Personale
          BottomNavigationBarItem(
            // Icona Piena se selezionata, Contorno se non selezionata
            icon: Icon(_selectedIndex == 0 ? Icons.person : Icons.person_outline),
            label: 'Personale',
          ),
          // Item 2: Allenamento
          BottomNavigationBarItem(
            icon: Icon(_selectedIndex == 1 ? Icons.fitness_center : Icons.fitness_center_outlined),
            label: 'Allenamento',
          ),
          // Item 3: Nutrizione
          BottomNavigationBarItem(
            icon: Icon(_selectedIndex == 2 ? Icons.restaurant_menu : Icons.restaurant),
            label: 'Nutrizione',
          ),
          // Item 4: Statistiche
          BottomNavigationBarItem(
            icon: Icon(_selectedIndex == 3 ? Icons.bar_chart : Icons.stacked_bar_chart_outlined),
            label: 'Statistiche',
          ),
        ],
      ),
    );
  }
}
