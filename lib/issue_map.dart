import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import 'ui.dart';
import 'presentation.dart';

const _worldCenter = LatLng(20, 0);

class IssueLocationView extends StatefulWidget {
  const IssueLocationView(
      {required this.location, this.tileProvider, super.key});
  final GeoPoint location;
  final TileProvider? tileProvider;
  @override
  State<IssueLocationView> createState() => _IssueLocationViewState();
}

class _IssueLocationViewState extends State<IssueLocationView> {
  bool _open = false;
  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          OutlinedButton.icon(
            onPressed: () => setState(() => _open = !_open),
            icon: const Icon(Icons.map_outlined),
            label: Text(_open ? 'Hide issue map' : 'Show issue map'),
          ),
          if (_open)
            SizedBox(
                height: 300,
                child: IssueMap(
                  location: widget.location,
                  tileProvider: widget.tileProvider,
                )),
          Text(
            '${widget.location.latitude.toStringAsFixed(5)}, ${widget.location.longitude.toStringAsFixed(5)}',
            style: const TextStyle(fontSize: 12, color: Colors.black54),
          ),
        ],
      );
}

/// Public OSM raster tiles are keyless, attributed, and only loaded when opened.
/// No device location is requested and no background tile downloading is used.
class IssueMap extends StatefulWidget {
  const IssueMap({
    this.location,
    this.onSelected,
    this.tileProvider,
    this.controller,
    super.key,
  });
  final GeoPoint? location;
  final ValueChanged<GeoPoint>? onSelected;
  final TileProvider? tileProvider;
  final MapController? controller;

  @override
  State<IssueMap> createState() => _IssueMapState();
}

class _IssueMapState extends State<IssueMap> {
  bool _tileError = false;
  bool _loaded = false;

  void _showTileWarning() {
    if (_tileError) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_tileError) setState(() => _tileError = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final point = widget.location == null
        ? null
        : LatLng(widget.location!.latitude, widget.location!.longitude);
    return Column(children: [
      Expanded(
          child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Stack(children: [
          FlutterMap(
            mapController: widget.controller,
            options: MapOptions(
              initialCenter: point ?? _worldCenter,
              initialZoom: point == null ? 2 : 15,
              minZoom: 2,
              maxZoom: 19,
              interactionOptions: const InteractionOptions(
                flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
              ),
              onTap: widget.onSelected == null
                  ? null
                  : (_, point) => widget.onSelected!(GeoPoint(
                        point.latitude.clamp(-90.0, 90.0),
                        (point.longitude + 180) % 360 - 180,
                      )),
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.fixmyarea.fix_my_area',
                maxNativeZoom: 19,
                tileProvider: widget.tileProvider,
                errorTileCallback: (tile, error, stack) => _showTileWarning(),
                errorImage: null,
                tileBuilder: (context, tileWidget, tile) {
                  if (tile.readyToDisplay && !_loaded) {
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (mounted && !_loaded) setState(() => _loaded = true);
                    });
                  }
                  return tileWidget;
                },
              ),
              if (point != null)
                MarkerLayer(markers: [
                  Marker(
                    point: point,
                    width: 48,
                    height: 48,
                    alignment: Alignment.topCenter,
                    child: const Icon(Icons.location_pin,
                        size: 48, color: Color(0xFFE45156)),
                  ),
                ]),
            ],
          ),
          if (!_loaded && !_tileError)
            const Positioned.fill(
              child: IgnorePointer(
                  child: ColoredBox(
                color: Color(0xDDF1F6FF),
                child: Center(child: CityLoader(size: 54)),
              )),
            ),
        ]),
      )),
      // Attribution stays visible rather than hidden behind a popup.
      Flexible(
          child: SingleChildScrollView(
              child: Column(children: [
        Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () async {
                var opened = false;
                try {
                  opened = await launchUrl(
                      Uri.parse('https://www.openstreetmap.org/copyright'),
                      mode: LaunchMode.externalApplication);
                } catch (_) {
                  // Keep attribution available even on devices without a browser.
                }
                if (!opened && context.mounted) {
                  showAppNotice(context,
                      'Map data: © OpenStreetMap contributors — openstreetmap.org/copyright');
                }
              },
              child: const Text('© OpenStreetMap contributors',
                  style: TextStyle(fontSize: 12)),
            )),
        if (_tileError)
          const Padding(
            padding: EdgeInsets.only(bottom: 8),
            child: NoticePanel(
                tone: NoticeTone.warning,
                message:
                    'Map tiles unavailable. Check your connection; coordinates still work.'),
          ),
      ]))),
    ]);
  }
}

class IssueLocationPicker extends StatefulWidget {
  const IssueLocationPicker(
      {this.initialLocation, this.tileProvider, super.key});
  final GeoPoint? initialLocation;
  final TileProvider? tileProvider;

  @override
  State<IssueLocationPicker> createState() => _IssueLocationPickerState();
}

class _IssueLocationPickerState extends State<IssueLocationPicker> {
  final _controller = MapController();
  final _lat = TextEditingController(), _lng = TextEditingController();
  GeoPoint? _selected;
  String? _error;

  @override
  void initState() {
    super.initState();
    _selected = widget.initialLocation;
    if (_selected != null) _writeCoordinates(_selected!);
  }

  void _writeCoordinates(GeoPoint point) {
    _lat.text = point.latitude.toStringAsFixed(6);
    _lng.text = point.longitude.toStringAsFixed(6);
  }

  void _select(GeoPoint point) => setState(() {
        _selected = point;
        _error = null;
        _writeCoordinates(point);
      });

  void _applyCoordinates() {
    final lat = double.tryParse(_lat.text.trim());
    final lng = double.tryParse(_lng.text.trim());
    if (lat == null ||
        lng == null ||
        !lat.isFinite ||
        !lng.isFinite ||
        lat < -90 ||
        lat > 90 ||
        lng < -180 ||
        lng > 180) {
      setState(
          () => _error = 'Latitude must be −90 to 90; longitude −180 to 180.');
      return;
    }
    final point = GeoPoint(lat, lng);
    _select(point);
    _controller.move(LatLng(lat, lng), 16);
    FocusScope.of(context).unfocus();
  }

  @override
  void dispose() {
    _controller.dispose();
    _lat.dispose();
    _lng.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar:
            AppBar(title: const ClashLabel('Pin issue location', fontSize: 23)),
        body: SafeArea(
            child: LayoutBuilder(
                builder: (context, constraints) => Column(children: [
                      // This panel scrolls on small landscape screens and when the keyboard opens.
                      ConstrainedBox(
                        constraints: BoxConstraints(
                            maxHeight: constraints.maxHeight * .42),
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                const Text(
                                    'Pan and zoom, then tap to drop a pin. Or enter coordinates.'),
                                const SizedBox(height: 8),
                                Row(children: [
                                  Expanded(
                                      child: TextField(
                                          controller: _lat,
                                          keyboardType: const TextInputType
                                              .numberWithOptions(
                                              decimal: true, signed: true),
                                          decoration: const InputDecoration(
                                              labelText: 'Latitude'))),
                                  const SizedBox(width: 8),
                                  Expanded(
                                      child: TextField(
                                          controller: _lng,
                                          keyboardType: const TextInputType
                                              .numberWithOptions(
                                              decimal: true, signed: true),
                                          decoration: const InputDecoration(
                                              labelText: 'Longitude'))),
                                ]),
                                TextButton(
                                    onPressed: _applyCoordinates,
                                    child: const Text('Apply coordinates')),
                                if (_error != null)
                                  NoticePanel(
                                      message: _error!,
                                      tone: NoticeTone.warning,
                                      title: 'Check those coordinates'),
                              ]),
                        ),
                      ),
                      Expanded(
                          child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: IssueMap(
                          location: _selected,
                          onSelected: _select,
                          tileProvider: widget.tileProvider,
                          controller: _controller,
                        ),
                      )),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                        child: SizedBox(
                            width: double.infinity,
                            child: AppActionButton(
                              label: 'Use this location',
                              icon: Icons.place_rounded,
                              onPressed: _selected == null
                                  ? null
                                  : () async {
                                      // Unapplied text must never silently save a different, older pin.
                                      final lat =
                                          double.tryParse(_lat.text.trim());
                                      final lng =
                                          double.tryParse(_lng.text.trim());
                                      if (lat == null ||
                                          lng == null ||
                                          !lat.isFinite ||
                                          !lng.isFinite ||
                                          (lat - _selected!.latitude).abs() >
                                              .000001 ||
                                          (lng - _selected!.longitude).abs() >
                                              .000001) {
                                        setState(() => _error =
                                            'Tap Apply coordinates before saving your edits.');
                                        return;
                                      }
                                      Navigator.pop(context, _selected);
                                    },
                            )),
                      ),
                    ]))),
      );
}
