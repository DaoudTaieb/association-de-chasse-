import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:convert';
import '../../config/theme.dart';
import '../../models/zone_model.dart';
import '../../services/map_storage_service.dart';

import 'package:share_plus/share_plus.dart';
import '../../services/auth_service.dart';
import '../../models/app_user_model.dart';
import '../../services/notification_service.dart';
import '../../models/notification_model.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final MapStorageService _storageService = MapStorageService();
  final AuthService _authService = AuthService();
  final MapController _mapController = MapController();
  
  List<HuntingZone> _savedZones = []; // REFAIT EN HuntingZone
  List<LatLng> _currentDrawingPoints = [];
  List<LatLng> _routePoints = []; 
  LatLng? _currentPosition;
  bool _isDrawingMode = false;
  AppUser? _currentUser;
  final TextEditingController _searchController = TextEditingController();
  bool _isSearching = false;
  LatLng? _searchResultLocation;

  List<AppUser> _groupMembers = [];
  StreamSubscription? _membersSub;

  @override
  void initState() {
    super.initState();
    _initZonesStream();
    _initMembersStream();
    _initLocationTracking();
    _loadUser();
  }

  void _initMembersStream() {
    _authService.appUserStream().listen((user) {
      if (user != null && mounted) {
        _membersSub?.cancel();
        _membersSub = Supabase.instance.client
            .from('profiles')
            .stream(primaryKey: ['id'])
            .eq('group_id', user.groupId ?? '')
            .listen((data) {
          if (mounted) {
            setState(() {
              _groupMembers = data.map((m) => AppUser.fromMap(m)).where((m) => m.uid != user.uid).toList();
            });
          }
        });
      }
    });
  }

  @override
  void dispose() {
    _membersSub?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadUser() async {
    final user = await _authService.getCurrentAppUser();
    if (mounted) setState(() => _currentUser = user);
  }

  void _initZonesStream() {
    _authService.appUserStream().listen((user) {
      if (user != null && mounted) {
        _storageService.streamZones(user.groupId ?? '').listen((zones) {
          if (mounted) setState(() => _savedZones = zones);
        });
      }
    });
  }

  void _initLocationTracking() {
    Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.best,
        distanceFilter: 3, // Mise à jour tous les 3 mètres
      ),
    ).listen((Position position) {
      if (mounted) {
        setState(() {
          _currentPosition = LatLng(position.latitude, position.longitude);
        });
      }
    });
  }

  Future<void> _getCurrentLocation() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return;

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) return;
      }
      
      Position position = await Geolocator.getCurrentPosition();
      if (mounted) setState(() => _currentPosition = LatLng(position.latitude, position.longitude));

      Geolocator.getPositionStream().listen((Position pos) async {
        if (mounted) {
          setState(() => _currentPosition = LatLng(pos.latitude, pos.longitude));
          // Sauvegarder la position en DB pour les autres
          if (_currentUser != null) {
            await Supabase.instance.client.from('profiles').update({
              'last_lat': pos.latitude,
              'last_lng': pos.longitude,
              'last_seen': DateTime.now().toIso8601String(),
            }).eq('id', _currentUser!.uid);
          }
        }
      });
    } catch (e) {
      debugPrint('Error: $e');
    }
  }

  Future<void> _fetchRoute(LatLng destination) async {
    if (_currentPosition == null) return;

    try {
      final url = 'https://router.project-osrm.org/route/v1/driving/'
          '${_currentPosition!.longitude},${_currentPosition!.latitude};'
          '${destination.longitude},${destination.latitude}'
          '?overview=full&geometries=geojson';

      final response = await http.get(Uri.parse(url));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final List coords = data['routes'][0]['geometry']['coordinates'];
        setState(() {
          _routePoints = coords.map((c) => LatLng(c[1], c[0])).toList();
        });
      }
    } catch (e) {
      debugPrint('Erreur itinéraire: $e');
    }
  }

  Future<void> _searchLocation(String query) async {
    if (query.isEmpty) return;
    
    setState(() {
      _isSearching = true;
      _routePoints = []; // Reset l'ancien itinéraire
    });
    try {
      final response = await http.get(
        Uri.parse('https://nominatim.openstreetmap.org/search?q=${Uri.encodeComponent(query)}&format=json&limit=1'),
        headers: {'User-Agent': 'association_chasse_app'},
      );

      if (response.statusCode == 200) {
        final List results = json.decode(response.body);
        if (results.isNotEmpty) {
          final lat = double.parse(results[0]['lat']);
          final lon = double.parse(results[0]['lon']);
          final location = LatLng(lat, lon);
          
          setState(() => _searchResultLocation = location);
          _mapController.move(location, 14);
          
          // Calculer l'itinéraire vers ce lieu
          _fetchRoute(location);
          
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Trouvé : ${results[0]['display_name']}')),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Lieu non trouvé')));
        }
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur : $e')));
    } finally {
      setState(() => _isSearching = false);
    }
  }

  void _onMapTap(TapPosition tapPosition, LatLng point) {
    if (_isDrawingMode) {
      setState(() {
        _currentDrawingPoints.add(point);
      });
    } else {
      // Vérifier si on a cliqué sur une zone existante
      // (Optionnel: Implémenter la détection de clic dans le polygone)
    }
  }

  void _savePolygon(ZoneType type) async {
    if (_currentDrawingPoints.length < 3 || _currentUser == null) return;
    
    // Sécurité supplémentaire : Chef (Admin) ou SuperAdmin peuvent sauvegarder
    if (_currentUser!.role != UserRole.admin && _currentUser!.role != UserRole.superAdmin) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Action réservée aux Admins ! 🛡️')));
      return;
    }

    final newZone = HuntingZone(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: "Zone ${type.name}",
      points: List.from(_currentDrawingPoints),
      type: type,
    );

    setState(() {
      _currentDrawingPoints = [];
      _isDrawingMode = false;
    });

    final groupId = _currentUser?.groupId;
    if (groupId == null || groupId.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Erreur : Vous n\'appartenez à aucun groupe ! ❌'), backgroundColor: AppColors.danger)
        );
      }
      return;
    }

    try {
      await _storageService.saveZone(newZone, groupId);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Zone "${newZone.name}" enregistrée ! ✅'), backgroundColor: AppColors.success)
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur sauvegarde : $e ❌'), backgroundColor: AppColors.danger)
        );
      }
    }
  }

  void _sendSOS() async {
    if (_currentPosition == null || _currentUser == null) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.backgroundDark,
        title: const Text('CONFIRMER SOS ? 🆘', style: TextStyle(color: AppColors.danger, fontWeight: FontWeight.bold)),
        content: const Text('Cela enverra votre position d\'urgence à tout le groupe.', style: TextStyle(color: Colors.white)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('ANNULER')),
          ElevatedButton(onPressed: () => Navigator.pop(context, true), style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger), child: const Text('ENVOYER SOS')),
        ],
      ),
    );

    if (confirm == true) {
      try {
        final notifService = NotificationService();
        await notifService.notifyGroup(
          groupId: _currentUser!.groupId ?? '',
          title: '🚨 URGENCE SOS : ${_currentUser!.fullName}',
          body: 'Un membre a besoin d\'aide ! Cliquez pour voir sa position.',
          type: NotificationType.emergency,
          relatedId: _currentUser!.uid,
        );
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('SOS Envoyé ! L\'aide arrive.'), backgroundColor: AppColors.danger));
      } catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur SOS: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: AppTheme.lightTheme,
      child: Scaffold(
        backgroundColor: AppColors.backgroundLight,
        body: Stack(
          children: [
            FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: LatLng(34.7, 10.7), // Centre par défaut (Tunisie)
                initialZoom: 13,
                onTap: _onMapTap,
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.association_chasse.app',
                ),
                PolylineLayer(
                  polylines: [
                    if (_routePoints.isNotEmpty)
                      Polyline(
                        points: _routePoints,
                        color: AppColors.secondary,
                        strokeWidth: 5,
                      ),
                  ],
                ),
                PolygonLayer(
                polygons: [
                  // Zones sauvegardées
                  ..._savedZones.map((z) => Polygon(
                    points: z.points,
                    color: z.color.withValues(alpha: 0.3),
                    borderColor: z.color,
                    borderStrokeWidth: 2,
                  )),
                  // Zone en cours de dessin
                  if (_currentDrawingPoints.isNotEmpty)
                    Polygon(
                      points: _currentDrawingPoints,
                      color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.3),
                      borderColor: Theme.of(context).colorScheme.primary,
                      borderStrokeWidth: 2,
                    ),
                ],
              ),
              if (_currentPosition != null)
                MarkerLayer(
                  markers: [
                    Marker(
                      point: _currentPosition!,
                      width: 40,
                      height: 40,
                      child: const Icon(Icons.my_location, color: AppColors.secondary, size: 30),
                    ),
                  ],
                ),
            ],
          ),

          // Bouton SOS (en bas à gauche)
          if (!_isDrawingMode)
            Positioned(
              bottom: 40,
              left: 20,
              child: FloatingActionButton.extended(
                onPressed: _sendSOS,
                backgroundColor: AppColors.danger,
                icon: const Icon(Icons.warning_amber_rounded, color: Colors.white),
                label: const Text('SOS', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            ),

          // Bouton Chef / Tracer (en bas à droite)
          if (!_isDrawingMode && (_currentUser?.role == UserRole.admin || _currentUser?.role == UserRole.superAdmin))
            Positioned(
              bottom: 40,
              right: 20,
              child: FloatingActionButton.extended(
                onPressed: () => setState(() => _isDrawingMode = true),
                backgroundColor: AppColors.secondary,
                icon: const Icon(Icons.edit_location_alt, color: Colors.white),
                label: const Text('OUTILS CHEF', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            ),
          
          // Barre de contrôle supérieure
          Positioned(
            top: 50,
            left: 20,
            right: 20,
            child: Column(
              children: [
                _buildTopControls(),
                const SizedBox(height: 12),
                if (!_isDrawingMode) _buildSearchBar(),
              ],
            ),
          ),

          // Boutons de dessin (en bas)
          if (_isDrawingMode)
            Positioned(
              bottom: 40,
              left: 20,
              right: 20,
              child: _buildDrawingControls(),
            ),
        ],
      ),
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade300),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 8)],
      ),
      child: TextField(
        controller: _searchController,
        style: const TextStyle(color: Colors.black),
        decoration: InputDecoration(
          hintText: "Rechercher une ville, forêt...",
          hintStyle: TextStyle(color: Colors.grey.shade500),
          prefixIcon: const Icon(Icons.search, color: Colors.black54),
          suffixIcon: _isSearching 
            ? const SizedBox(width: 20, height: 20, child: Padding(padding: EdgeInsets.all(12), child: CircularProgressIndicator(strokeWidth: 2)))
            : IconButton(
                icon: const Icon(Icons.send, color: AppColors.secondary),
                onPressed: () => _searchLocation(_searchController.text),
              ),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 14),
        ),
        onSubmitted: _searchLocation,
      ),
    );
  }

  void _shareMyLocation() {
    if (_currentPosition == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Position non disponible')));
      return;
    }
    final url = 'https://www.google.com/maps/search/?api=1&query=${_currentPosition!.latitude},${_currentPosition!.longitude}';
    Share.share('📍 Ma position actuelle (Association de Chasse) :\n$url');
  }

  Widget _buildTopControls() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: Colors.grey.shade300),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10)],
      ),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.black87),
            onPressed: () => Navigator.pop(context),
          ),
          const Expanded(
            child: Text("Terrain & Sécurité", textAlign: TextAlign.center, style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 13)),
          ),
          IconButton(
            icon: const Icon(Icons.share, color: Colors.blue, size: 20),
            onPressed: _shareMyLocation,
            tooltip: 'Partager ma position',
          ),
          IconButton(
            icon: const Icon(Icons.gps_fixed, color: AppColors.secondary),
            onPressed: () async {
              if (_currentPosition != null) {
                _mapController.move(_currentPosition!, 15);
              } else {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Recherche de votre position...')));
                await _getCurrentLocation();
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _buildDrawingControls() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardDark,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.5), blurRadius: 10)],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text("Tracer une zone (3 points min)", style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildDrawAction(Icons.undo, "Annuler", () {
                if (_currentDrawingPoints.isNotEmpty) {
                  setState(() => _currentDrawingPoints.removeLast());
                }
              }),
              _buildDrawAction(Icons.close, "Quitter", () {
                setState(() {
                  _isDrawingMode = false;
                  _currentDrawingPoints = [];
                });
              }),
              if (_currentDrawingPoints.length >= 3)
                ElevatedButton(
                  onPressed: () => _showTypeSelector(),
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.secondary),
                  child: const Text("Valider"),
                ),
            ],
          ),
        ],
      ),
    );
  }

  void _showTypeSelector() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.cardDark,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text("Type de zone", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildTypeItem(ZoneType.danger, "Danger"),
                _buildTypeItem(ZoneType.warning, "Alerte"),
                _buildTypeItem(ZoneType.safe, "Sûr"),
                _buildTypeItem(ZoneType.forbidden, "Interdit"),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTypeItem(ZoneType type, String label) {
    final zone = HuntingZone(id: '', name: '', points: [], type: type);
    return GestureDetector(
      onTap: () {
        Navigator.pop(context);
        _savePolygon(type);
      },
      child: Column(
        children: [
          CircleAvatar(backgroundColor: zone.color, radius: 25),
          const SizedBox(height: 8),
          Text(label, style: const TextStyle(color: Colors.white, fontSize: 12)),
        ],
      ),
    );
  }

  void _showMemberInfo(AppUser m) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.backgroundDark,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(radius: 30, backgroundColor: AppColors.primary.withValues(alpha: 0.2), child: Text(m.firstName[0], style: const TextStyle(color: AppColors.primary, fontSize: 24))),
            const SizedBox(height: 12),
            Text(m.fullName, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: m.role == UserRole.guest ? Colors.blueGrey : (m.role == UserRole.admin ? Colors.amber : AppColors.primary),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                m.role == UserRole.admin ? 'CHEF' : (m.role == UserRole.guest ? 'INVITÉ' : 'CHASSEUR'),
                style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(height: 16),
            if (m.lastSeen != null)
              Text('Dernière position : ${DateFormat('HH:mm').format(DateTime.parse(m.lastSeen!))}', style: const TextStyle(color: AppColors.secondary, fontSize: 12)),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: () => _mapController.move(LatLng(m.lastLat!, m.lastLng!), 16),
              icon: const Icon(Icons.gps_fixed),
              label: const Text('Suivre'),
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, minimumSize: const Size(double.infinity, 45)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDrawAction(IconData icon, String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Icon(icon, color: Colors.white70),
          Text(label, style: const TextStyle(color: Colors.white70, fontSize: 10)),
        ],
      ),
    );
  }
}
