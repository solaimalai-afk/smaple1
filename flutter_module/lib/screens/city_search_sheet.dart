import 'dart:async';
import 'package:material_ui/material_ui.dart';
import '../models/weather_models.dart';
import '../services/weather_service.dart';

class CitySearchSheet extends StatefulWidget {
  final WeatherService service;
  final List<CityLocation> recentCities;
  final CityLocation activeCity;
  final VoidCallback onDetectMyRegion;

  const CitySearchSheet({
    super.key,
    required this.service,
    required this.recentCities,
    required this.activeCity,
    required this.onDetectMyRegion,
  });

  @override
  State<CitySearchSheet> createState() => _CitySearchSheetState();
}

class _CitySearchSheetState extends State<CitySearchSheet> {
  final TextEditingController _controller = TextEditingController();
  Timer? _debounce;
  List<CityLocation> _results = [];
  bool _searching = false;
  String? _error;

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onQueryChanged(String value) {
    _debounce?.cancel();
    if (value.trim().length < 2) {
      setState(() {
        _results = [];
        _searching = false;
        _error = null;
      });
      return;
    }

    setState(() {
      _searching = true;
      _error = null;
    });
    _debounce = Timer(const Duration(milliseconds: 360), () async {
      try {
        final list = await widget.service.searchCities(value);
        if (!mounted) return;
        setState(() {
          _results = list;
          _searching = false;
        });
      } catch (e) {
        if (!mounted) return;
        setState(() {
          _error = 'Could not search cities. Check your connection.';
          _searching = false;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final query = _controller.text.trim();
    final showSearchResults = query.length >= 2;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.80,
        ),
        decoration: const BoxDecoration(
          color: Color(0xFF0F172A),
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),
            Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white24,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
            const SizedBox(height: 14),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                controller: _controller,
                autofocus: true,
                onChanged: _onQueryChanged,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: 'Search city or region worldwide…',
                  hintStyle: const TextStyle(color: Colors.white54),
                  prefixIcon:
                      const Icon(Icons.search_rounded, color: Colors.white70),
                  suffixIcon: query.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear_rounded,
                              color: Colors.white60),
                          onPressed: () {
                            _controller.clear();
                            _onQueryChanged('');
                          },
                        )
                      : null,
                  filled: true,
                  fillColor: Colors.white.withValues(alpha: 0.10),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            ListTile(
              leading: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: const Color(0xFF0284C7).withValues(alpha: 0.28),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.my_location_rounded,
                  color: Color(0xFF7DD3FC),
                  size: 19,
                ),
              ),
              title: const Text(
                'Detect My Current Region',
                style: TextStyle(
                  color: Color(0xFF7DD3FC),
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
              subtitle: const Text(
                'Auto-locate using network region',
                style: TextStyle(color: Colors.white54, fontSize: 12),
              ),
              onTap: () {
                Navigator.of(context).pop();
                widget.onDetectMyRegion();
              },
            ),
            const Divider(color: Colors.white12, height: 1),
            Flexible(
              child: showSearchResults
                  ? _buildResultsList()
                  : _buildSuggestionsList(),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  Widget _buildResultsList() {
    if (_searching) {
      return const Padding(
        padding: EdgeInsets.all(28),
        child: Center(
          child: CircularProgressIndicator(color: Color(0xFF38BDF8)),
        ),
      );
    }
    if (_error != null) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          _error!,
          style: const TextStyle(color: Colors.white70),
        ),
      );
    }
    if (_results.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Text(
          'No matching cities found.',
          style: TextStyle(color: Colors.white60),
        ),
      );
    }
    return ListView.builder(
      shrinkWrap: true,
      itemCount: _results.length,
      itemBuilder: (_, i) {
        final city = _results[i];
        return _CityTile(
          city: city,
          selected: city == widget.activeCity,
          onTap: () => Navigator.of(context).pop(city),
        );
      },
    );
  }

  Widget _buildSuggestionsList() {
    final items = <CityLocation>[
      ...widget.recentCities,
      ...kPresetCities.where((p) => !widget.recentCities.contains(p)),
    ];

    return ListView(
      shrinkWrap: true,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Text(
            'QUICK CITIES',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.1,
              color: Colors.white54,
            ),
          ),
        ),
        ...items.map(
          (city) => _CityTile(
            city: city,
            selected: city == widget.activeCity,
            onTap: () => Navigator.of(context).pop(city),
          ),
        ),
      ],
    );
  }
}

class _CityTile extends StatelessWidget {
  final CityLocation city;
  final bool selected;
  final VoidCallback onTap;

  const _CityTile({
    required this.city,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(
        selected ? Icons.check_circle_rounded : Icons.location_on_outlined,
        color: selected ? const Color(0xFF4ADE80) : Colors.white54,
        size: 20,
      ),
      title: Text(
        city.name,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: city.subtitle.isNotEmpty
          ? Text(
              city.subtitle,
              style: const TextStyle(color: Colors.white54, fontSize: 12),
            )
          : null,
      trailing: Text(
        '${city.latitude.toStringAsFixed(1)}°, ${city.longitude.toStringAsFixed(1)}°',
        style: const TextStyle(color: Colors.white38, fontSize: 11),
      ),
      onTap: onTap,
    );
  }
}
