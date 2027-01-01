import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

class LocationPicker extends StatefulWidget {
  const LocationPicker({super.key, this.initial});
  final LatLng? initial;
  @override
  State<LocationPicker> createState() => _State();
}

class _State extends State<LocationPicker> {
  late LatLng? point = widget.initial;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Tap the map to place the pin')),
        body: FlutterMap(
          options: MapOptions(
            initialCenter: widget.initial ?? const LatLng(20, 0),
            initialZoom: widget.initial == null ? 2 : 15,
            onTap: (_, p) => setState(() => point = p),
          ),
          children: [
            TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.trace'),
            if (point != null)
              MarkerLayer(markers: [
                Marker(
                    point: point!,
                    width: 40,
                    height: 40,
                    alignment: Alignment.topCenter,
                    child: const Icon(Icons.place, size: 40)),
              ]),
            SimpleAttributionLayer.singleLink(
                text: '© OpenStreetMap contributors'),
          ],
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: FilledButton(
                onPressed: point == null
                    ? null
                    : () => Navigator.pop(context, point),
                child: const Text('Use this spot')),
          ),
        ),
      );
}
