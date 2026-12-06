import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../providers/task_provider.dart';
import '../providers/employee_location_provider.dart';
import '../../data/models/task_model.dart';
import 'package:dio/dio.dart';
import '../../../../shared/providers/auth_state_provider.dart';
import '../../../../shared/enums/user_role.dart';
import '../../../location_tracking/presentation/providers/location_provider.dart';
import '../../../../core/localization/language_provider.dart';
import '../../../../core/network/api_client.dart';

final taskDestinationProvider =
    FutureProvider.family<LatLng?, TaskModel>((ref, task) async {

  // ── Helper: validate India bounds ──────────────────────────────────────
  bool isInsideIndia(double lat, double lng) =>
      lat >= 8.0 && lat <= 38.0 && lng >= 68.0 && lng <= 98.0;

  // ── 1. Use stored coordinates if valid ─────────────────────────────────
  if (task.locationLatitude != null &&
      task.locationLongitude != null &&
      task.locationLatitude != 0.0 &&
      task.locationLongitude != 0.0) {
    return LatLng(task.locationLatitude!, task.locationLongitude!);
  }

  final rawLink = task.locationLink ?? '';
  if (rawLink.isEmpty) return null;

  // ── 2. Ask the backend to resolve via SerpApi (most accurate) ──────────
  try {
    final apiClient = ref.read(apiClientProvider);
    final response = await apiClient.dio.get(
      '/employee/tasks/resolve-location',
      queryParameters: {'link': rawLink},
    );
    final data = response.data;
    if (data != null && data['success'] == true && data['data'] != null) {
      final coords = data['data'];
      final lat = (coords['lat'] as num?)?.toDouble();
      final lng = (coords['lng'] as num?)?.toDouble();
      if (lat != null && lng != null) {
        debugPrint('[taskDestinationProvider] SerpApi resolved: $lat, $lng (${coords['source']})');
        return LatLng(lat, lng);
      }
    }
  } catch (e) {
    debugPrint('[taskDestinationProvider] Backend resolve failed: $e');
  }

  // ── 3. Regex fallback directly on the stored link ──────────────────────
  final link = Uri.decodeFull(rawLink);

  final patterns = [
    RegExp(r'[?&]query=(-?\d+\.\d+),(-?\d+\.\d+)'),    // ?query=lat,lng (embedded by server)
    RegExp(r'!3d(-?\d+\.\d+)!4d(-?\d+\.\d+)'),          // !3d!4d (exact pin)
    RegExp(r'@(-?\d+\.\d+),(-?\d+\.\d+)'),               // @lat,lng (viewport)
    RegExp(r'll=(-?\d+\.\d+),(-?\d+\.\d+)'),             // ll=lat,lng
    RegExp(r'place/(-?\d+\.\d+),(-?\d+\.\d+)'),          // place/lat,lng
  ];

  for (final pattern in patterns) {
    final m = pattern.firstMatch(link);
    if (m != null) {
      final lat = double.tryParse(m.group(1)!);
      final lng = double.tryParse(m.group(2)!);
      if (lat != null && lng != null && isInsideIndia(lat, lng)) {
        debugPrint('[taskDestinationProvider] Regex resolved: $lat, $lng');
        return LatLng(lat, lng);
      }
    }
  }

  // ── 4. Follow redirect once to get expanded URL, then retry regex ───────
  if (link.contains('goo.gl') || link.contains('maps.app')) {
    try {
      final dio = Dio();
      final resp = await dio.get(
        link,
        options: Options(
          followRedirects: false,
          validateStatus: (s) => s != null && s >= 200 && s < 400,
        ),
      );
      final redirectUrl = Uri.decodeFull(
        resp.headers.value('location') ?? resp.realUri.toString(),
      );
      for (final pattern in patterns) {
        final m = pattern.firstMatch(redirectUrl);
        if (m != null) {
          final lat = double.tryParse(m.group(1)!);
          final lng = double.tryParse(m.group(2)!);
          if (lat != null && lng != null && isInsideIndia(lat, lng)) {
            debugPrint('[taskDestinationProvider] Redirect regex resolved: $lat, $lng');
            return LatLng(lat, lng);
          }
        }
      }
    } catch (e) {
      debugPrint('[taskDestinationProvider] Redirect error: $e');
    }
  }

  return null;
});


class TaskProgressScreen extends ConsumerStatefulWidget {
  final String taskId;
  const TaskProgressScreen({super.key, required this.taskId});

  @override
  ConsumerState<TaskProgressScreen> createState() => _TaskProgressScreenState();
}

class _TaskProgressScreenState extends ConsumerState<TaskProgressScreen> {
  final MapController _mapController = MapController();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final task = ref.watch(taskProvider).firstWhere(
          (t) => t.id == widget.taskId,
          orElse: () => throw Exception('Task not found'),
        );

    final destinationAsync = ref.watch(taskDestinationProvider(task));
    final destinationLatLng = destinationAsync.value;

    final authState = ref.watch(authStateProvider);
    final isAssignedEmployee = authState.userId == task.assignedTo &&
        (authState.role == UserRole.employee || authState.role == UserRole.manager);
    final langNotifier = ref.watch(languageProvider.notifier);

    final deviceLocation = ref.watch(locationProvider).currentPosition;
    final employeeLocationAsync =
        ref.watch(employeeCurrentLocationProvider(task.assignedTo));
    final backendLocation = employeeLocationAsync.value?.position;

    LatLng employeeLatLng;
    DateTime? lastUpdatedTime;

    if (deviceLocation.latitude != 0 && deviceLocation.longitude != 0) {
      employeeLatLng = deviceLocation;
      lastUpdatedTime = DateTime.now();
    } else if (backendLocation != null &&
        backendLocation.latitude != 0 &&
        backendLocation.longitude != 0) {
      employeeLatLng = backendLocation;
      lastUpdatedTime = employeeLocationAsync.value?.timestamp;
    } else {
      employeeLatLng = deviceLocation;
      lastUpdatedTime = DateTime.now();
    }

    final double geofenceRadius = 300.0;

    bool isInGeofence = false;
    if (destinationLatLng != null) {
      const distanceCalc = Distance();
      final double distanceInMeters =
          distanceCalc.as(LengthUnit.Meter, employeeLatLng, destinationLatLng);
      isInGeofence = distanceInMeters <= geofenceRadius;
    } else {
      isInGeofence = true;
    }

    final screenHeight = MediaQuery.of(context).size.height;
    final mapHeight = screenHeight * 0.50;

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : AppColors.background,
      appBar: AppBar(
        title: Text(
          langNotifier.translate('task_progress'),
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        centerTitle: true,
        backgroundColor: isDark ? AppColors.surfaceDark : Colors.white,
        foregroundColor: isDark ? Colors.white : Colors.black87,
        elevation: 0.5,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
      ),
      body: Stack(
        children: [
          // 1. Full-width Sticky Map at Top with Geofence Mark & Aim Button
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: mapHeight,
            child: Stack(
              children: [
                FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: destinationLatLng ?? employeeLatLng,
                    initialZoom: destinationLatLng != null ? 14.0 : 15.0,
                  ),
                  children: [
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.trackme.app',
                    ),
                    if (destinationLatLng != null)
                      CircleLayer(
                        circles: [
                          CircleMarker(
                            point: destinationLatLng,
                            radius: geofenceRadius,
                            useRadiusInMeter: true,
                            color: isInGeofence
                                ? Colors.green.withValues(alpha: 0.18)
                                : Colors.amber.withValues(alpha: 0.18),
                            borderColor: isInGeofence
                                ? const Color(0xFF00C853)
                                : const Color(0xFFFFB300),
                            borderStrokeWidth: 2.5,
                          ),
                        ],
                      ),
                    if (destinationLatLng != null)
                      PolylineLayer(
                        polylines: [
                          Polyline(
                            points: _generateCurve(
                                employeeLatLng, destinationLatLng),
                            strokeWidth: 4.5,
                            color: Colors.black87,
                            pattern: StrokePattern.dashed(
                                segments: const [10.0, 10.0]),
                          ),
                        ],
                      ),
                    MarkerLayer(
                      markers: [
                        if (destinationLatLng != null)
                          Marker(
                            point: destinationLatLng,
                            width: 120,
                            height: 75,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: Colors.redAccent,
                                    borderRadius: BorderRadius.circular(8),
                                    boxShadow: [
                                      BoxShadow(
                                        color:
                                            Colors.black.withValues(alpha: 0.3),
                                        blurRadius: 4,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  child: Text(
                                    task.locationName ??
                                        langNotifier
                                            .translate('target_destination'),
                                    style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const Icon(Icons.location_on_rounded,
                                    color: Colors.redAccent, size: 38),
                              ],
                            ),
                          ),
                        Marker(
                          point: employeeLatLng,
                          width: 100,
                          height: 75,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: AppColors.primary,
                                  borderRadius: BorderRadius.circular(8),
                                  boxShadow: [
                                    BoxShadow(
                                      color:
                                          Colors.black.withValues(alpha: 0.3),
                                      blurRadius: 4,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: Text(
                                  langNotifier.translate('live_position'),
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 9,
                                      fontWeight: FontWeight.bold),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Image.asset(
                                'assets/top-down-bike-racing-monsterbraingames.png',
                                width: 45,
                                height: 45,
                                fit: BoxFit.contain,
                                errorBuilder: (context, error, stackTrace) =>
                                    const Icon(
                                  Icons.navigation,
                                  color: AppColors.primary,
                                  size: 32,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),

                // Geofence Mark Badge Box on Map (Bottom-Left)
                Positioned(
                  bottom: 44,
                  left: 14,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: isInGeofence
                          ? const Color(0xFF00C853)
                          : const Color(0xFFFFB300),
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isInGeofence
                              ? Icons.gpp_good
                              : Icons.warning_amber_rounded,
                          color: isInGeofence ? Colors.white : Colors.black87,
                          size: 16,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          isInGeofence
                              ? langNotifier.translate('in_geofence')
                              : langNotifier.translate('outside_geofence'),
                          style: TextStyle(
                            color: isInGeofence ? Colors.white : Colors.black87,
                            fontWeight: FontWeight.w900,
                            fontSize: 12,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Aim / Center-on-Live-Location Button (Bottom-Right)
                Positioned(
                  bottom: 44,
                  right: 14,
                  child: Material(
                    elevation: 4,
                    shape: const CircleBorder(),
                    color: isDark ? const Color(0xFF1E293B) : Colors.white,
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () {
                        _mapController.move(employeeLatLng, 16.0);
                      },
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.my_location_rounded,
                          color: Color(0xFF0056FF),
                          size: 22,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // 2. Content Sheet with Fixed Blue Status Header & Scrollable Body over Map
          Positioned.fill(
            top: mapHeight - 32, // Overlap map by 32px
            child: Container(
              decoration: BoxDecoration(
                color: isDark ? AppColors.backgroundDark : AppColors.background,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(28)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.2),
                    blurRadius: 12,
                    offset: const Offset(0, -4),
                  ),
                ],
              ),
              child: Column(
                children: [
                  // FIXED (Non-Scrollable) Header with Drag Handle & Blue Status Badge
                  Container(
                    padding: const EdgeInsets.only(top: 10, bottom: 12),
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppColors.backgroundDark
                          : AppColors.background,
                      borderRadius:
                          const BorderRadius.vertical(top: Radius.circular(28)),
                    ),
                    child: Column(
                      children: [
                        // Drag Handle Bar
                        Container(
                          width: 40,
                          height: 4,
                          margin: const EdgeInsets.only(bottom: 12),
                          decoration: BoxDecoration(
                            color: isDark ? Colors.grey[700] : Colors.grey[300],
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),

                        // Fixed Blue Status Pill Badge with Location Last Updated Time
                        // Row containing Blue Status Pill + Outside Timestamp Badge
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            // Blue Status Pill
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 8),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? const Color(0xFF0D253F)
                                    : const Color(0xFFEBF3FF),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: const Color(0xFF0056FF),
                                  width: 1.5,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(0xFF0056FF)
                                        .withValues(alpha: 0.25),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.directions_bike,
                                      color: Color(0xFF0056FF), size: 18),
                                  const SizedBox(width: 6),
                                  Text(
                                    langNotifier
                                        .translate('live_tracking_in_progress'),
                                    style: const TextStyle(
                                      color: Color(0xFF0056FF),
                                      fontWeight: FontWeight.bold,
                                      fontSize: 11,
                                      letterSpacing: 0.4,
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            // Outside Timestamp Badge
                            if (lastUpdatedTime != null) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 8),
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? AppColors.surfaceVariantDark
                                          .withValues(alpha: 0.6)
                                      : Colors.grey[200],
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: isDark
                                        ? AppColors.borderDark
                                        : Colors.grey[300]!,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.access_time_rounded,
                                      color: isDark
                                          ? Colors.grey[400]
                                          : Colors.grey[700],
                                      size: 14,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      DateFormat('hh:mm a')
                                          .format(lastUpdatedTime.toLocal()),
                                      style: TextStyle(
                                        color: isDark
                                            ? Colors.grey[300]
                                            : Colors.grey[800],
                                        fontWeight: FontWeight.bold,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),

                  // Scrollable Body Content
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(langNotifier.translate('live_tracking'),
                              style: AppTextStyles.headingMedium
                                  .copyWith(fontWeight: FontWeight.bold)),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              const Icon(Icons.location_on,
                                  color: Colors.blueAccent, size: 20),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                    langNotifier
                                        .translate('destination_label')
                                        .replaceAll(
                                            '{dest}',
                                            task.locationName ??
                                                langNotifier.translate(
                                                    'not_specified')),
                                    style: AppTextStyles.bodyMedium
                                        .copyWith(fontWeight: FontWeight.bold)),
                              ),
                            ],
                          ),
                          if (lastUpdatedTime != null) ...[
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                Icon(Icons.access_time_rounded,
                                    color: isDark
                                        ? Colors.grey[400]
                                        : Colors.grey[600],
                                    size: 16),
                                const SizedBox(width: 8),
                                Text(
                                  langNotifier
                                      .translate('last_updated_location')
                                      .replaceAll(
                                          '{date}',
                                          DateFormat('MMM dd, hh:mm a').format(
                                              lastUpdatedTime.toLocal())),
                                  style: AppTextStyles.bodySmall.copyWith(
                                    color: isDark
                                        ? Colors.grey[400]
                                        : Colors.grey[600],
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ],
                          const SizedBox(height: 16),
                          SizedBox(
                            width: double.infinity,
                            height: 54,
                            child: ElevatedButton.icon(
                              onPressed: () async {
                                if (task.locationLink != null &&
                                    task.locationLink!.isNotEmpty) {
                                  final uri = Uri.parse(task.locationLink!);
                                  if (await canLaunchUrl(uri)) {
                                    await launchUrl(uri,
                                        mode: LaunchMode.externalApplication);
                                  }
                                } else if (task.locationName != null &&
                                    task.locationName!.isNotEmpty) {
                                  final query =
                                      Uri.encodeComponent(task.locationName!);
                                  final uri = Uri.parse(
                                      'https://www.google.com/maps/search/?api=1&query=$query');
                                  if (await canLaunchUrl(uri)) {
                                    await launchUrl(uri,
                                        mode: LaunchMode.externalApplication);
                                  }
                                } else {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                        content: Text(langNotifier.translate(
                                            'no_location_specified'))),
                                  );
                                }
                              },
                              icon: const Icon(Icons.navigation,
                                  color: Colors.white),
                              label: Text(
                                  langNotifier.translate('get_directions_caps'),
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w900,
                                      color: Colors.white,
                                      letterSpacing: 1,
                                      fontSize: 16)),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF0056FF),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12)),
                              ),
                            ),
                          ),
                          const SizedBox(height: 32),
                          Text(langNotifier.translate('task_details_caps'),
                              style: AppTextStyles.headingMedium
                                  .copyWith(fontWeight: FontWeight.bold)),
                          const SizedBox(height: 16),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 8),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? AppColors.surfaceVariantDark
                                      .withValues(alpha: 0.5)
                                  : Colors.grey[100],
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                  color: isDark
                                      ? AppColors.borderDark
                                      : AppColors.divider),
                            ),
                            child: Column(
                              children: [
                                _buildDetailRow(
                                    langNotifier.translate('title_label'),
                                    task.title,
                                    isDark),
                                _buildDivider(isDark),
                                _buildDetailRow(
                                    langNotifier.translate('duration_label'),
                                    langNotifier.translate('ongoing_label'),
                                    isDark),
                                _buildDivider(isDark),
                                _buildDetailRow(
                                    langNotifier.translate('start_date_label'),
                                    DateFormat('MMM dd, hh:mm a')
                                        .format(task.assignedDate),
                                    isDark),
                                _buildDivider(isDark),
                                _buildDetailRow(
                                    langNotifier.translate('due_date_label'),
                                    DateFormat('MMM dd, hh:mm a')
                                        .format(task.dueDate),
                                    isDark),
                              ],
                            ),
                          ),
                          const SizedBox(height: 32),
                          if (task.status != TaskStatus.completed &&
                              task.status != TaskStatus.approved &&
                              task.status != TaskStatus.rejected)
                            SizedBox(
                              width: double.infinity,
                              height: 56,
                              child: ElevatedButton(
                                onPressed: () {
                                  if (!isInGeofence) {
                                    showDialog(
                                      context: context,
                                      builder: (dialogContext) => AlertDialog(
                                        shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(16)),
                                        title: Row(
                                          children: [
                                            const Icon(
                                                Icons.warning_amber_rounded,
                                                color: Colors.orange),
                                            const SizedBox(width: 8),
                                            Text(
                                                langNotifier.translate(
                                                    'outside_geofence'),
                                                style: const TextStyle(
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 18)),
                                          ],
                                        ),
                                        content: Text(langNotifier
                                            .translate('not_in_geofence_desc')),
                                        actions: [
                                          TextButton(
                                            onPressed: () =>
                                                Navigator.pop(dialogContext),
                                            child: Text(
                                                langNotifier
                                                    .translate('ok_caps'),
                                                style: const TextStyle(
                                                    fontWeight:
                                                        FontWeight.bold)),
                                          ),
                                        ],
                                      ),
                                    );
                                    return;
                                  }

                                  showDialog(
                                    context: context,
                                    builder: (dialogContext) => AlertDialog(
                                      shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(16)),
                                      title: Row(
                                        children: [
                                          const Icon(Icons.location_on,
                                              color: Colors.green),
                                          const SizedBox(width: 8),
                                          Text(
                                              langNotifier
                                                  .translate('arrived_label'),
                                              style: const TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 18)),
                                        ],
                                      ),
                                      content: Text(langNotifier.translate(
                                          'destination_reached_desc')),
                                      actions: [
                                        TextButton(
                                          onPressed: () {
                                            Navigator.pop(dialogContext);
                                            context.pop();
                                          },
                                          child: Text(
                                              langNotifier.translate('ok_caps'),
                                              style: const TextStyle(
                                                  fontWeight: FontWeight.bold)),
                                        ),
                                      ],
                                    ),
                                  );
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: isInGeofence
                                      ? const Color(0xFF00C853)
                                      : Colors.grey[700],
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12)),
                                ),
                                child: Text(
                                    isInGeofence
                                        ? langNotifier.translate('arrived_caps')
                                        : langNotifier.translate(
                                            'arrived_outside_geofence_caps'),
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w900,
                                        color: Colors.white,
                                        letterSpacing: 1,
                                        fontSize: 15)),
                              ),
                            ),
                          const SizedBox(height: 32),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, bool isDark) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: AppTextStyles.bodyMedium.copyWith(
                  color: isDark ? Colors.grey[400] : Colors.grey[600])),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: AppTextStyles.bodyMedium.copyWith(
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : Colors.black),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDivider(bool isDark) {
    return Divider(
        color: isDark ? Colors.grey[800] : Colors.grey[300], height: 1);
  }
}

List<LatLng> _generateCurve(LatLng start, LatLng end) {
  final List<LatLng> points = [];
  const int numberOfPoints = 50;

  final double midLat = (start.latitude + end.latitude) / 2;
  final double midLng = (start.longitude + end.longitude) / 2;

  final double dx = end.latitude - start.latitude;
  final double dy = end.longitude - start.longitude;

  // Invert offset so the Bezier arc curves upwards (North)
  final double controlLat = midLat + dy * 0.2;
  final double controlLng = midLng - dx * 0.2;

  for (int i = 0; i <= numberOfPoints; i++) {
    final double t = i / numberOfPoints;
    final double lat = (1 - t) * (1 - t) * start.latitude +
        2 * (1 - t) * t * controlLat +
        t * t * end.latitude;
    final double lng = (1 - t) * (1 - t) * start.longitude +
        2 * (1 - t) * t * controlLng +
        t * t * end.longitude;
    points.add(LatLng(lat, lng));
  }
  return points;
}
