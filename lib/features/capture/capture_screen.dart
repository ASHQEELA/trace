import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../services/location/location_service.dart';
import '../memories/memories_screen.dart';
import '../../data/database/app_database.dart';
import '../memory_detail/memory_detail_screen.dart';
import 'location_picker.dart';
import '../../data/repositories/memory_repository.dart';

class CaptureScreen extends ConsumerStatefulWidget {
  const CaptureScreen({super.key, this.existing});
  final Memory? existing;
  @override
  ConsumerState<CaptureScreen> createState() => _State();
}

class _State extends ConsumerState<CaptureScreen> {
  final form = GlobalKey<FormState>();
  final title = TextEditingController();
  final description = TextEditingController();
  final lat = TextEditingController();
  final lon = TextEditingController();
  bool saving = false;
  String? photo;
  String? keptPhoto;
  DateTime? visitDate;
  String category = 'place';
  final tags = TextEditingController();
  final place = TextEditingController();
  late bool tagsReady = widget.existing == null;

  Future<void> loadTags(String id) async {
    try {
      final names = await ref.read(repositoryProvider).watchTags(id).first;
      if (!mounted) return;
      tags.text = names.join(', ');
      setState(() => tagsReady = true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Could not load tags: $e')));
    }
  }

  Future<void> pickOnMap() async {
    final a = double.tryParse(lat.text), b = double.tryParse(lon.text);
    final spot = await Navigator.of(context, rootNavigator: true)
        .push<LatLng>(MaterialPageRoute(
            builder: (_) => LocationPicker(
                initial: a != null && b != null && a.abs() <= 90 && b.abs() <= 180
                    ? LatLng(a, b)
                    : null)));
    if (!mounted || spot == null) return;
    lat.text = spot.latitude.toStringAsFixed(6);
    // The map can be panned past the date line.
    lon.text = ((spot.longitude + 180) % 360 - 180).toStringAsFixed(6);
  }

  Future<void> pickDate() async {
    final d = await showDatePicker(
        context: context,
        initialDate: visitDate ?? DateTime.now(),
        firstDate: DateTime(1900),
        lastDate: DateTime.now());
    if (mounted && d != null) setState(() => visitDate = d);
  }

  @override
  void initState() {
    super.initState();
    final m = widget.existing;
    if (m == null) {
      if (Platform.isAndroid) recoverPhoto();
      return;
    }
    title.text = m.title;
    description.text = m.description;
    lat.text = '${m.latitude}';
    lon.text = '${m.longitude}';
    keptPhoto = m.imagePath;
    visitDate = m.visitDate;
    category = m.categoryId;
    place.text = m.locationName ?? '';
    loadTags(m.id);
  }

  // Android can restart the app while the gallery is open.
  Future<void> recoverPhoto() async {
    final lost = await ImagePicker().retrieveLostData();
    if (mounted && lost.file != null) {
      setState(() => photo = lost.file!.path);
    }
  }

  Future<void> pickPhoto() async {
    try {
      final x = await ImagePicker()
          .pickImage(source: ImageSource.gallery, maxWidth: 2048);
      if (mounted && x != null) setState(() => photo = x.path);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Could not open photo: $e')));
    }
  }

  @override
  void dispose() {
    tags.dispose();
    place.dispose();
    for (final c in [title, description, lat, lon]) {
      c.dispose();
    }
    super.dispose();
  }

  Widget field(String label, TextEditingController c,
          {double? limit, int lines = 1}) =>
      TextFormField(
        controller: c,
        maxLines: lines,
        keyboardType: limit == null
            ? null
            : const TextInputType.numberWithOptions(
                decimal: true, signed: true),
        decoration: InputDecoration(labelText: label),
        validator: (v) {
          if (limit == null) {
            return v!.trim().isEmpty ? 'Enter a $label' : null;
          }
          final n = double.tryParse(v!.trim());
          return n == null || !(n.abs() <= limit)
              ? 'Enter a number from -${limit.toInt()} to ${limit.toInt()}'
              : null;
        },
      );

  Future<void> useLocation() async {
    try {
      final p = await currentPosition();
      if (!mounted) return;
      lat.text = p.latitude.toStringAsFixed(6);
      lon.text = p.longitude.toStringAsFixed(6);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('$e')));
    }
  }

  Future<void> save() async {
    if (saving || !tagsReady || !form.currentState!.validate()) return;
    setState(() => saving = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final repo = ref.read(repositoryProvider);
      final latitude = double.parse(lat.text.trim());
      final longitude = double.parse(lon.text.trim());
      final old = widget.existing;
      final names = {
        for (final t in tags.text.split(','))
          if (t.trim().isNotEmpty) t.trim().toLowerCase()
      };
      if (old == null) {
        await repo.add(
            title: title.text,
            description: description.text,
            latitude: latitude,
            longitude: longitude,
            photoSource: photo,
            visitDate: visitDate,
            locationName: place.text,
            categoryId: category,
            tags: names);
      } else {
        await repo.update(old.id,
            title: title.text,
            description: description.text,
            latitude: latitude,
            longitude: longitude,
            keepPhoto: keptPhoto != null,
            photoSource: photo,
            visitDate: visitDate,
            locationName: place.text,
            categoryId: category,
            tags: names);
      }
      messenger.showSnackBar(const SnackBar(content: Text('Memory saved')));
      if (!mounted) return;
      if (old != null) {
        context.pop();
        return;
      }
      form.currentState!.reset();
      for (final c in [title, description, lat, lon]) {
        c.clear();
      }
      setState(() {
        photo = null;
        visitDate = null;
      });
      tags.clear();
      place.clear();
      setState(() => category = 'place');
      context.go('/memories');
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Could not save: $e')));
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(widget.existing == null ? 'Capture' : 'Edit memory')),
        body: Form(
          key: form,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(spacing: 16, children: [
              if (photo != null)
                Image.file(File(photo!), height: 180, fit: BoxFit.cover)
              else if (keptPhoto != null)
                MemoryPhoto(keptPhoto!),
              Wrap(spacing: 8, children: [
                OutlinedButton.icon(
                    onPressed: saving ? null : pickPhoto,
                    icon: const Icon(Icons.photo_outlined),
                    label: Text(photo == null && keptPhoto == null ? 'Add photo' : 'Change photo')),
                if (photo != null || keptPhoto != null)
                  TextButton(
                      onPressed:
                          saving
                          ? null
                          : () => setState(() => photo = keptPhoto = null),
                      child: const Text('Remove photo')),
              ]),
              field('title', title),
              field('description', description, lines: 4),
              OutlinedButton.icon(
                  onPressed: useLocation,
                  icon: const Icon(Icons.my_location),
                  label: const Text('Use current location')),
              OutlinedButton.icon(
                  onPressed: pickOnMap,
                  icon: const Icon(Icons.map_outlined),
                  label: const Text('Choose on map')),
              ListTile(
                title: Text(visitDate == null
                    ? 'Add visit date'
                    : 'Visited ${DateFormat.yMMMd().format(visitDate!)}'),
                onTap: pickDate,
                trailing: visitDate == null
                    ? const Icon(Icons.calendar_today)
                    : IconButton(
                        tooltip: 'Clear visit date',
                        onPressed: () => setState(() => visitDate = null),
                        icon: const Icon(Icons.close)),
              ),
              Wrap(spacing: 8, children: [
                for (final k in ref.watch(categoriesProvider).value ?? [])
                  ChoiceChip(
                      label: Text(k.name),
                      selected: category == k.id,
                      onSelected: (_) => setState(() => category = k.id)),
              ]),
              TextField(
                  controller: tags,
                  decoration: const InputDecoration(
                      labelText: 'Tags, separated by commas')),
              TextField(
                  controller: place,
                  decoration: const InputDecoration(
                      labelText: 'Location name (optional)')),
              field('latitude', lat, limit: 90),
              field('longitude', lon, limit: 180),
              FilledButton(
                  onPressed: saving || !tagsReady ? null : save,
                  child: const Text('Save memory')),
            ]),
          ),
        ),
      );
}
