import 'package:flutter/material.dart';
import '../../core/api_client.dart';
import '../../shared/keyboard_exit.dart';
import '../../shared/widgets.dart';

class MapDistrictPicker extends StatefulWidget {
  final ApiClient api;
  const MapDistrictPicker({super.key, required this.api});

  @override
  State<MapDistrictPicker> createState() => _MapDistrictPickerState();
}

class _MapDistrictPickerState extends State<MapDistrictPicker> {
  late Future<List<Map<String, dynamic>>> districts = load();
  String query = '';

  Future<List<Map<String, dynamic>>> load() async {
    final data = await widget.api.request(
      'GET',
      'geo/catalog',
      authenticated: false,
    );
    return (data['items'] as List).cast<Map<String, dynamic>>();
  }

  String searchable(String value) {
    var result = value.toLowerCase().trim();
    const accents = {
      'á': 'a',
      'é': 'e',
      'í': 'i',
      'ó': 'o',
      'ú': 'u',
      'ü': 'u',
    };
    for (final entry in accents.entries) {
      result = result.replaceAll(entry.key, entry.value);
    }
    return result;
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: SafeArea(
      child: FutureBuilder(
        future: districts,
        builder: (context, snapshot) {
          final filtered = [
            for (final district in snapshot.data ?? <Map<String, dynamic>>[])
              if (searchable(
                '${district['name']} ${district['province']}',
              ).contains(query))
                district,
          ];
          return ListView.builder(
            shrinkWrap: true,
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            itemCount: 1 + filtered.length,
            itemBuilder: (context, index) {
              if (index == 0) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Cambiar distrito',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 12),
                    AppSearchField(
                      hint: 'Buscar un distrito',
                      onChanged: (value) =>
                          setState(() => query = searchable(value)),
                    ),
                    ListTile(
                      leading: const Icon(Icons.my_location_rounded),
                      title: const Text('Usar mi ubicación'),
                      onTap: () => Navigator.pop(context, ''),
                    ),
                    if (snapshot.connectionState == ConnectionState.waiting)
                      const LinearProgressIndicator()
                    else if (snapshot.hasError)
                      MessageCard(
                        'No pudimos cargar los distritos.',
                        error: true,
                        onRetry: () => setState(() => districts = load()),
                      )
                    else if (filtered.isEmpty)
                      const MessageCard('No hay distritos con ese nombre.'),
                  ],
                );
              }
              final district = filtered[index - 1];
              return ListTile(
                leading: const Icon(Icons.place_outlined),
                title: Text(district['name'] as String),
                subtitle: Text(district['province'] as String),
                onTap: () => Navigator.pop(context, district['id'] as String),
              );
            },
          );
        },
      ),
    ),
  );
}
