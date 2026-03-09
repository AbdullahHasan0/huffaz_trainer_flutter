class SurahSelectionScreen extends ConsumerWidget {
  final QuranLoader loader;

  const SurahSelectionScreen({super.key, required this.loader});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Assuming quran_loader provides a list of surahs
    // In our prototype loader, we can extract this from _simpleData
    final surahs = loader.getAllSurahs();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Select Surah'),
        centerTitle: true,
      ),
      body: ListView.separated(
        itemCount: surahs.length,
        separatorBuilder: (context, index) => const Divider(height: 1),
        itemBuilder: (context, index) {
          final surah = surahs[index];
          return ListTile(
            leading: CircleAvatar(
              backgroundColor: Colors.teal.shade100,
              child: Text(surah['number'].toString()),
            ),
            title: Text(surah['name']),
            subtitle: Text(surah['englishName']),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _showAyahPicker(context, ref, surah),
          );
        },
      ),
    );
  }

  void _showAyahPicker(BuildContext context, WidgetRef ref, Map<String, dynamic> surah) {
    showModalBottomSheet(
      context: context,
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(16),
          height: 400,
          child: Column(
            children: [
              Text(
                'Select Ayah from ${surah['englishName']}',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: GridView.builder(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 5,
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                  ),
                  itemCount: surah['numberOfAyahs'],
                  itemBuilder: (context, index) {
                    final ayahNum = index + 1;
                    return InkWell(
                      onTap: () {
                        final ayahData = loader.getAyah(surah['number'], ayahNum);
                        if (ayahData != null) {
                          ref.read(ayahProvider.notifier).state = ayahData;
                          ref.read(recitationResultProvider.notifier).state = null;
                          Navigator.pop(context); // Close sheet
                          // Navigation to RecitationScreen is handled by main.dart if we use a simple state
                        }
                      },
                      child: Container(
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.teal.shade200),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        alignment: Alignment.center,
                        child: Text(ayahNum.toString()),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
