import 'package:flutter/material.dart';

class CampusBuilding {
  final String id;
  final String name;
  final String address;
  final String? photoUrl;

  const CampusBuilding(this.id, this.name, this.address, {this.photoUrl});
}

class CampusMapPage extends StatefulWidget {
  final String? initialBuilding;
  const CampusMapPage({super.key, this.initialBuilding});

  @override
  State<CampusMapPage> createState() => _CampusMapPageState();
}

class _CampusMapPageState extends State<CampusMapPage> {
  // The main building photo is CC BY-SA 3.0; attribution is shown below it.
  // Add verified photos for other buildings when the team has them.
  static const _buildings = [
    CampusBuilding('main', 'Главный корпус', 'г. Киров, ул. Московская, 36',
        photoUrl:
            'https://upload.wikimedia.org/wikipedia/commons/thumb/2/24/Вятский_государственный_университет.JPG/960px-Вятский_государственный_университет.JPG'),
    CampusBuilding('2', 'Корпус 2', 'Адрес уточняется'),
    CampusBuilding('3', 'Корпус 3', 'Адрес уточняется'),
    CampusBuilding('1', 'Корпус 1', 'Адрес уточняется'),
  ];

  late CampusBuilding _selected;

  @override
  void initState() {
    super.initState();
    _selected = _buildings.firstWhere(
      (item) =>
          item.id == widget.initialBuilding ||
          item.name == widget.initialBuilding,
      orElse: () => _buildings.first,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Карта кампуса')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          DropdownButtonFormField<CampusBuilding>(
            value: _selected,
            decoration: const InputDecoration(
              labelText: 'Выберите корпус',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.account_balance_outlined),
            ),
            items: _buildings
                .map((building) => DropdownMenuItem(
                      value: building,
                      child: Text(building.name),
                    ))
                .toList(),
            onChanged: (building) {
              if (building != null) setState(() => _selected = building);
            },
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: AspectRatio(
              aspectRatio: 4 / 3,
              child: _selected.photoUrl == null
                  ? _photoPlaceholder()
                  : Image.network(
                      _selected.photoUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => _photoPlaceholder(),
                      loadingBuilder: (context, child, progress) => progress ==
                              null
                          ? child
                          : const Center(child: CircularProgressIndicator()),
                    ),
            ),
          ),
          const SizedBox(height: 14),
          Text(_selected.name, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 4),
          Text(_selected.address,
              style: Theme.of(context).textTheme.bodyMedium),
          if (_selected.photoUrl != null) ...[
            const SizedBox(height: 8),
            const Text('Фото: Cthuttdbx / Wikimedia Commons, CC BY-SA 3.0'),
          ] else ...[
            const SizedBox(height: 8),
            Text('Добавьте фотографию этого корпуса в список _buildings.',
                style: TextStyle(color: Colors.grey[700])),
          ],
        ],
      ),
    );
  }

  Widget _photoPlaceholder() => Container(
        color: const Color(0xFFE0F2FE),
        child: const Center(
          child:
              Icon(Icons.apartment_rounded, size: 96, color: Color(0xFF0284C7)),
        ),
      );
}
