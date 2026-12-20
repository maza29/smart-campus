import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/api_session.dart';

class VyatsuSchedulePage extends StatefulWidget {
  final String initialGroup;
  const VyatsuSchedulePage({super.key, required this.initialGroup});

  @override
  State<VyatsuSchedulePage> createState() => _VyatsuSchedulePageState();
}

class _VyatsuSchedulePageState extends State<VyatsuSchedulePage> {
  static const _platform = MethodChannel('smart_campus/reminders');
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _groups = const [];
  List<Map<String, dynamic>> _weeks = const [];
  String? _selectedGroup;

  @override
  void initState() {
    super.initState();
    _loadGroups();
  }

  Future<void> _loadGroups() async {
    if (ApiSession.baseUrl.isEmpty) {
      setState(() {
        _loading = false;
        _error =
            'Для загрузки расписания запустите backend и задайте SMARTCAMPUS_API.';
      });
      return;
    }
    try {
      final response = await ApiSession.request('GET', '/api/schedule/groups');
      final groups =
          (response['groups'] as List<dynamic>).cast<Map<String, dynamic>>();
      if (!mounted) return;
      setState(() {
        _groups = groups;
        _selectedGroup =
            groups.any((item) => item['name'] == widget.initialGroup)
                ? widget.initialGroup
                : (groups.isEmpty ? null : groups.first['name'] as String);
        _loading = false;
      });
      if (_selectedGroup != null) await _loadWeeks(_selectedGroup!);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Не удалось получить группы с сайта ВятГУ: $error';
      });
    }
  }

  Future<void> _loadWeeks(String group) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final path = '/api/schedule?group=${Uri.encodeQueryComponent(group)}';
      final response = await ApiSession.request('GET', path);
      if (!mounted) return;
      setState(() {
        _weeks =
            (response['weeks'] as List<dynamic>).cast<Map<String, dynamic>>();
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _weeks = const [];
        _loading = false;
        _error = 'Не удалось загрузить ссылки: $error';
      });
    }
  }

  Future<void> _openWeek(String url) async {
    try {
      await _platform.invokeMethod<bool>('openUrl', {'url': url});
    } on PlatformException {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Не удалось открыть PDF расписания')),
        );
      }
    } on MissingPluginException {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: SelectableText(url)));
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Расписание ВятГУ')),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(padding: const EdgeInsets.all(16), children: [
                if (_groups.isNotEmpty)
                  DropdownButtonFormField<String>(
                    value: _selectedGroup,
                    decoration: const InputDecoration(
                        labelText: 'Учебная группа',
                        border: OutlineInputBorder()),
                    items: _groups
                        .map((item) => DropdownMenuItem<String>(
                            value: item['name'] as String,
                            child: Text(item['name'] as String)))
                        .toList(),
                    onChanged: (group) {
                      if (group == null) return;
                      setState(() => _selectedGroup = group);
                      _loadWeeks(group);
                    },
                  ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(_error!,
                      style: TextStyle(
                          color: Theme.of(context).colorScheme.error)),
                ],
                if (_groups.isEmpty && _error == null)
                  const Padding(
                      padding: EdgeInsets.only(top: 16),
                      child: Text('На странице ВятГУ группы не найдены.')),
                const SizedBox(height: 12),
                ..._weeks.map((week) => Card(
                      child: ListTile(
                        leading: const Icon(Icons.picture_as_pdf_outlined),
                        title: Text(
                            week['week'] as String? ?? 'Расписание на неделю'),
                        subtitle: Text(
                            week['group'] as String? ?? _selectedGroup ?? ''),
                        trailing: const Icon(Icons.open_in_new),
                        onTap: () => _openWeek(week['url'] as String),
                      ),
                    )),
                const Padding(
                  padding: EdgeInsets.only(top: 12),
                  child: Text(
                      'Данные и PDF публикует официальный сайт ВятГУ. Для просмотра нужен интернет.'),
                ),
              ]),
      );
}
