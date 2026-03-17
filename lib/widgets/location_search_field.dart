import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:latlong2/latlong.dart';
import '../models/route_model.dart';
import '../services/route_service.dart';

class LocationSearchField extends StatefulWidget {
  final String hint;
  final Color accentColor;
  final IconData icon;
  final Function(LocationPoint) onLocationSelected;
  final VoidCallback? onLocationCleared;
  final TextEditingController controller;

  const LocationSearchField({
    super.key,
    required this.hint,
    required this.accentColor,
    required this.icon,
    required this.onLocationSelected,
    this.onLocationCleared,
    required this.controller,
  });

  @override
  State<LocationSearchField> createState() => _LocationSearchFieldState();
}

class _LocationSearchFieldState extends State<LocationSearchField> {
  final FocusNode _focus = FocusNode();
  List<Map<String, dynamic>> _suggestions = [];
  Timer? _debounce;
  bool _showSuggestions = false;
  int _activeSearchId = 0;
  bool _isSelectingSuggestion = false;

  @override
  void initState() {
    super.initState();
    _focus.addListener(_handleFocusChange);
    widget.controller.addListener(_handleControllerChange);
  }

  @override
  void didUpdateWidget(covariant LocationSearchField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_handleControllerChange);
      widget.controller.addListener(_handleControllerChange);
    }
  }

  void _handleFocusChange() {
    if (!mounted) return;

    if (_focus.hasFocus) {
      setState(() => _showSuggestions = _suggestions.isNotEmpty);
      return;
    }

    if (_isSelectingSuggestion) {
      return;
    }

    setState(() => _showSuggestions = false);
  }

  void _handleControllerChange() {
    if (!mounted) return;

    final hasText = widget.controller.text.trim().isNotEmpty;
    setState(() {
      if (!hasText) {
        _suggestions = [];
        _showSuggestions = false;
      }
    });
  }

  void _onChanged(String query) {
    _debounce?.cancel();
    _activeSearchId++;
    widget.onLocationCleared?.call();

    final trimmedQuery = query.trim();
    if (trimmedQuery.length < 3) {
      setState(() {
        _suggestions = [];
        _showSuggestions = false;
      });
      return;
    }

    final searchId = _activeSearchId;
    _debounce = Timer(
      const Duration(milliseconds: 350),
      () => _search(trimmedQuery, searchId),
    );
  }

  Future<void> _search(String query, int searchId) async {
    final uri = Uri.parse(
      'https://nominatim.openstreetmap.org/search?q=${Uri.encodeComponent(query)}&format=json&limit=5',
    );
    try {
      final res = await http.get(uri, headers: {
        'User-Agent': 'FlutterRouteFinderApp/1.0',
        'Accept-Language': 'en',
      });
      if (res.statusCode == 200) {
        final List data = jsonDecode(res.body);
        if (!mounted ||
            searchId != _activeSearchId ||
            widget.controller.text.trim() != query) {
          return;
        }

        final suggestions = data
            .map<Map<String, dynamic>>((e) => {
                  'name': e['display_name'],
                  'lat': double.parse(e['lat'].toString()),
                  'lon': double.parse(e['lon'].toString()),
                })
            .toList();

        if (mounted) {
          setState(() {
            _suggestions = suggestions;
            _showSuggestions = _focus.hasFocus && _suggestions.isNotEmpty;
          });
        }
      }
    } catch (_) {}
  }

  Future<void> _submitSearch(String query) async {
    final trimmedQuery = query.trim();
    _debounce?.cancel();
    _activeSearchId++;

    if (trimmedQuery.isEmpty) {
      _clearField();
      return;
    }

    final location = await RoutingService.geocodeAddress(trimmedQuery);
    if (!mounted || widget.controller.text.trim() != trimmedQuery) {
      return;
    }

    if (location == null) {
      setState(() => _showSuggestions = false);
      return;
    }

    _applySelection(location.name, location.coordinates);
  }

  void _select(Map<String, dynamic> item) {
    _applySelection(
      item['name'].toString(),
      LatLng(
        (item['lat'] as num).toDouble(),
        (item['lon'] as num).toDouble(),
      ),
    );
  }

  void _applySelection(String name, LatLng coordinates) {
    final shortName = name.split(',').take(2).join(',').trim();
    _isSelectingSuggestion = true;
    _debounce?.cancel();
    _activeSearchId++;

    widget.controller.value = TextEditingValue(
      text: shortName,
      selection: TextSelection.collapsed(offset: shortName.length),
    );

    setState(() {
      _showSuggestions = false;
      _suggestions = [];
    });

    _focus.unfocus();
    widget.onLocationSelected(
      LocationPoint(name: name, coordinates: coordinates),
    );
    _isSelectingSuggestion = false;
  }

  void _clearField() {
    _debounce?.cancel();
    _activeSearchId++;
    widget.controller.clear();
    setState(() {
      _suggestions = [];
      _showSuggestions = false;
    });
    widget.onLocationCleared?.call();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    widget.controller.removeListener(_handleControllerChange);
    _focus.removeListener(_handleFocusChange);
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          decoration: BoxDecoration(
            color: const Color(0xFF111827),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: _focus.hasFocus
                  ? widget.accentColor
                  : const Color(0xFF1F2937),
              width: 1.5,
            ),
            boxShadow: _focus.hasFocus
                ? [
                    BoxShadow(
                      color: widget.accentColor.withOpacity(0.15),
                      blurRadius: 12,
                      spreadRadius: 0,
                    )
                  ]
                : [],
          ),
          child: TextField(
            controller: widget.controller,
            focusNode: _focus,
            onChanged: _onChanged,
            onSubmitted: _submitSearch,
            onTap: () {
              if (_suggestions.isNotEmpty && !_showSuggestions) {
                setState(() => _showSuggestions = true);
              }
            },
            onTapOutside: (_) => _focus.unfocus(),
            textInputAction: TextInputAction.search,
            style: GoogleFonts.spaceGrotesk(
              color: Colors.white,
              fontSize: 14,
            ),
            decoration: InputDecoration(
              hintText: widget.hint,
              hintStyle: GoogleFonts.spaceGrotesk(
                color: const Color(0xFF6B7280),
                fontSize: 14,
              ),
              prefixIcon: Container(
                margin: const EdgeInsets.all(10),
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: widget.accentColor.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(widget.icon, color: widget.accentColor, size: 16),
              ),
              suffixIcon: widget.controller.text.trim().isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.close,
                          color: Color(0xFF6B7280), size: 18),
                      onPressed: _clearField,
                    )
                  : null,
              border: InputBorder.none,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            ),
          ),
        ),
        if (_showSuggestions && _suggestions.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(top: 4),
            decoration: BoxDecoration(
              color: const Color(0xFF111827),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFF1F2937)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.4),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Column(
                children: _suggestions.map((item) {
                  final parts = item['name'].toString().split(',');
                  final title = parts.first.trim();
                  final subtitle = parts.skip(1).take(2).join(',').trim();
                  return GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapDown: (_) => _select(item),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        border: Border(
                          bottom: BorderSide(
                            color: const Color(0xFF1F2937),
                            width: _suggestions.last == item ? 0 : 1,
                          ),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.place_outlined,
                              color: widget.accentColor.withOpacity(0.7),
                              size: 16),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  title,
                                  style: GoogleFonts.spaceGrotesk(
                                    color: Colors.white,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                if (subtitle.isNotEmpty)
                                  Text(
                                    subtitle,
                                    style: GoogleFonts.spaceGrotesk(
                                      color: const Color(0xFF6B7280),
                                      fontSize: 11,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
      ],
    );
  }
}
