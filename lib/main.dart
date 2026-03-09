import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'data/quran_loader.dart';
import 'data/weakness_repository.dart';
import 'presentation/recitation_screen.dart';
import 'presentation/surah_selection_screen.dart';
import 'presentation/weaknesses_dashboard.dart';

// Provide the WeaknessRepository
final weaknessRepositoryProvider = Provider<WeaknessRepository>((ref) => WeaknessRepository());

// Navigation State
final selectedTabProvider = StateProvider<int>((ref) => 0);

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // 1. Initialize Quran Dataset
  final loader = QuranLoader();
  await loader.load();

  // 2. Initialize Hive and Weakness Repository
  final weaknessRepo = WeaknessRepository();
  await weaknessRepo.init();
  
  // 3. Wrap app with ProviderScope for Riverpod
  runApp(ProviderScope(
    overrides: [
      weaknessRepositoryProvider.overrideWithValue(weaknessRepo),
      // Default to null so user starts at selection
      ayahProvider.overrideWith((ref) => null), 
    ],
    child: HuffazTrainerApp(loader: loader),
  ));
}

class HuffazTrainerApp extends ConsumerWidget {
  final QuranLoader loader;

  const HuffazTrainerApp({super.key, required this.loader});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedIndex = ref.watch(selectedTabProvider);
    final selectedAyah = ref.watch(ayahProvider);

    return MaterialApp(
      title: 'Huffaz Trainer',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
        fontFamily: 'Roboto',
      ),
      home: Scaffold(
        body: IndexedStack(
          index: selectedIndex,
          children: [
            SurahSelectionScreen(loader: loader),
            selectedAyah != null 
              ? RecitationScreen(loader: loader)
              : const Center(child: Text('Select an Ayah to start practicing!')),
            const WeaknessesDashboard(),
          ],
        ),
        bottomNavigationBar: BottomNavigationBar(
          currentIndex: selectedIndex,
          onTap: (index) {
            ref.read(selectedTabProvider.notifier).state = index;
            if (index == 0) {
              ref.read(ayahProvider.notifier).state = null;
            }
          },
          items: const [
            BottomNavigationBarItem(icon: Icon(Icons.book), label: 'Selection'),
            BottomNavigationBarItem(icon: Icon(Icons.mic), label: 'Practice'),
            BottomNavigationBarItem(icon: Icon(Icons.trending_up), label: 'Weaknesses'),
          ],
        ),
      ),
    );
  }
}
