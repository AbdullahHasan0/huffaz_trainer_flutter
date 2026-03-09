import '../data/models/mistake_record.dart';
import '../main.dart';

class WeaknessesDashboard extends ConsumerWidget {
  const WeaknessesDashboard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.watch(weaknessRepositoryProvider);
    final mistakes = repo.getAllMistakes();

    if (mistakes.isEmpty) {
      return const Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.insights, size: 64, color: Colors.grey),
              SizedBox(height: 16),
              Text('No practice history yet.', style: TextStyle(fontSize: 18, color: Colors.grey)),
              Text('Start reciting to track your progress!', style: TextStyle(color: Colors.grey)),
            ],
          ),
        ),
      );
    }

    // Group mistakes by Ayah to show a "Top Weaknesses" list
    final Map<String, List<MistakeRecord>> grouped = {};
    for (var m in mistakes) {
      final key = 'Surah ${m.surahNumber}, Ayah ${m.ayahNumber}';
      grouped.putIfAbsent(key, () => []).add(m);
    }

    final sortedEntries = grouped.entries.toList()
      ..sort((a, b) => b.value.length.compareTo(a.value.length));

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Weaknesses'),
        centerTitle: true,
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: sortedEntries.length,
        itemBuilder: (context, index) {
          final entry = sortedEntries[index];
          final ayahKey = entry.key;
          final errorCount = entry.value.length;
          
          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: ListTile(
              leading: Icon(
                Icons.warning_amber_rounded, 
                color: errorCount > 5 ? Colors.red : Colors.orange,
              ),
              title: Text(ayahKey, style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text('$errorCount mistakes found in this Ayah'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                // In a real app, navigate to a detail view of these mistakes
              },
            ),
          );
        },
      ),
    );
  }
}
