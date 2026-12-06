import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/entities/location_history_entity.dart';
import '../providers/location_provider.dart';
import '../../../dashboard/presentation/providers/attendance_controller.dart';
import 'location_history_screen.dart';
import '../../../../core/localization/language_provider.dart';

class LocationTrackingScreen extends ConsumerStatefulWidget {
  const LocationTrackingScreen({super.key});

  @override
  ConsumerState<LocationTrackingScreen> createState() => _LocationTrackingScreenState();
}

class _LocationTrackingScreenState extends ConsumerState<LocationTrackingScreen> with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final locationState = ref.watch(locationProvider);
    final langNotifier = ref.watch(languageProvider.notifier);

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : AppColors.background,
      appBar: AppBar(
        title: Text(langNotifier.translate('live_tracking_title')),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            onPressed: () => ref.read(locationProvider.notifier).refreshLocation(),
            icon: Icon(Icons.refresh_rounded, color: isDark ? AppColors.white : AppColors.black)
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildMapSection(isDark, locationState.currentPosition, langNotifier),
            const SizedBox(height: 24),
            _buildStatusHeader(isDark, locationState, langNotifier),
            const SizedBox(height: 32),
            _buildSectionHeader(langNotifier.translate('location_details_caps'), isDark),
            _buildLocationInfoCard(isDark, locationState, langNotifier),
            const SizedBox(height: 32),
            _buildSectionHeader(langNotifier.translate('geofence_status_caps'), isDark),
            _buildGeofenceCard(isDark, locationState.status == LocationStatus.office, langNotifier),
            const SizedBox(height: 32),
            _buildSectionHeader(langNotifier.translate('activity_summary_caps'), isDark),
            _buildTodaySummary(isDark, langNotifier),
            const SizedBox(height: 48),
            _buildActionButtons(isDark, context, langNotifier),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title, bool isDark) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16, left: 4),
      child: Text(
        title, 
        style: AppTextStyles.caption.copyWith(
          fontWeight: FontWeight.bold, 
          letterSpacing: 1.5, 
          fontSize: 10,
          color: isDark ? AppColors.textSecondaryDark : AppColors.grey500,
        ),
      ),
    );
  }

  Widget _buildStatusHeader(bool isDark, CurrentLocationState state, LanguageNotifier langNotifier) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: isDark ? AppColors.borderDark : AppColors.divider),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildStatusItem(langNotifier.translate('gps_caps'), state.isGpsEnabled ? langNotifier.translate('enabled_caps') : langNotifier.translate('disabled_caps'), state.isGpsEnabled ? AppColors.success : AppColors.error, isDark),
              _buildStatusItem(langNotifier.translate('permission_caps'), langNotifier.translate(state.permissionStatus.toLowerCase().replaceAll(' ', '_')).toUpperCase(), AppColors.info, isDark), // This assumes we add permission enum strings later if needed, else fallback
              _buildStatusItem(langNotifier.translate('last_update_caps'), DateFormat('HH:mm').format(state.lastUpdate), isDark ? AppColors.textSecondaryDark : AppColors.grey500, isDark),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 20),
            child: Divider(),
          ),
          Row(
            children: [
              _buildPulseIndicator(state.isGpsEnabled),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      langNotifier.translate('tracking_status_label'), 
                      style: AppTextStyles.caption.copyWith(
                        color: isDark ? AppColors.textSecondaryDark : AppColors.grey500,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      state.isGpsEnabled ? langNotifier.translate('live_tracking_active') : langNotifier.translate('tracking_paused'), 
                      style: AppTextStyles.labelMedium.copyWith(
                        color: state.isGpsEnabled ? AppColors.success : AppColors.error, 
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatusItem(String label, String value, Color color, bool isDark) {
    return Column(
      children: [
        Text(
          label, 
          style: AppTextStyles.caption.copyWith(
            fontSize: 9, 
            fontWeight: FontWeight.w800,
            color: isDark ? AppColors.textSecondaryDark : AppColors.grey500,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          value, 
          style: AppTextStyles.labelSmall.copyWith(
            color: color, 
            fontWeight: FontWeight.w900,
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  Widget _buildPulseIndicator(bool isActive) {
    return AnimatedBuilder(
      animation: _pulseController,
      builder: (context, child) {
        return Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: (isActive ? AppColors.success : AppColors.error).withValues(alpha: 0.1),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: 24 * _pulseController.value + 12,
                height: 24 * _pulseController.value + 12,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: (isActive ? AppColors.success : AppColors.error).withValues(alpha: 1 - _pulseController.value),
                ),
              ),
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isActive ? AppColors.success : AppColors.error,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildMapSection(bool isDark, LatLng position, LanguageNotifier langNotifier) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              langNotifier.translate('live_map_view'), 
              style: AppTextStyles.headingSmall.copyWith(fontWeight: FontWeight.w800),
            ),
            Icon(Icons.layers_outlined, size: 20, color: isDark ? AppColors.white : AppColors.black),
          ],
        ),
        const SizedBox(height: 16),
        Container(
          height: 250,
          width: double.infinity,
          decoration: BoxDecoration(
            color: isDark ? AppColors.surfaceDark : AppColors.grey100,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: isDark ? AppColors.borderDark : AppColors.divider),
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: [
              FlutterMap(
                options: MapOptions(
                  initialCenter: position,
                  initialZoom: 15.0,
                  interactionOptions: const InteractionOptions(
                    flags: InteractiveFlag.all,
                  ),
                ),
                children: [
                  TileLayer(
                    urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.humantech.trackme',
                    tileBuilder: isDark ? (context, tileWidget, tile) {
                      return ColorFiltered(
                        colorFilter: const ColorFilter.matrix([
                          -1.0, 0.0, 0.0, 0.0, 255.0,
                          0.0, -1.0, 0.0, 0.0, 255.0,
                          0.0, 0.0, -1.0, 0.0, 255.0,
                          0.0, 0.0, 0.0, 1.0, 0.0,
                        ]),
                        child: tileWidget,
                      );
                    } : null,
                  ),
                  CircleLayer(
                    circles: [
                      CircleMarker(
                        point: position,
                        radius: 100,
                        useRadiusInMeter: true,
                        color: AppColors.primary.withValues(alpha: 0.2),
                        borderColor: AppColors.primary.withValues(alpha: 0.5),
                        borderStrokeWidth: 2,
                      ),
                    ],
                  ),
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: position,
                        width: 80,
                        height: 80,
                        child: _buildMarker(),
                      ),
                    ],
                  ),
                ],
              ),
              Positioned(
                right: 16,
                bottom: 16,
                child: Column(
                  children: [
                    _buildMapControl(Icons.my_location_rounded, isDark, isPrimary: true),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMarker() {
    return TweenAnimationBuilder(
      tween: Tween<double>(begin: 0, end: 1),
      duration: const Duration(seconds: 1),
      curve: Curves.elasticOut,
      builder: (context, double value, child) {
        return Transform.translate(
          offset: Offset(0, -20 * (1 - value)),
          child: const Icon(Icons.location_on_rounded, color: AppColors.error, size: 48),
        );
      },
    );
  }

  Widget _buildMapControl(IconData icon, bool isDark, {bool isPrimary = false}) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: isPrimary 
          ? (isDark ? AppColors.white : AppColors.black) 
          : (isDark ? AppColors.surfaceVariantDark : AppColors.white),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: isDark ? AppColors.borderDark : AppColors.divider),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Icon(
        icon, 
        size: 20, 
        color: isPrimary 
          ? (isDark ? AppColors.black : AppColors.white) 
          : (isDark ? AppColors.white : AppColors.black),
      ),
    );
  }

  Widget _buildLocationInfoCard(bool isDark, CurrentLocationState state, LanguageNotifier langNotifier) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: isDark ? AppColors.borderDark : AppColors.divider),
      ),
      child: Column(
        children: [
          _buildInfoRow(Icons.place_outlined, langNotifier.translate('current_address'), state.address, isDark),
          const Padding(padding: EdgeInsets.symmetric(vertical: 16), child: Divider()),
          Row(
            children: [
              Expanded(child: _buildInfoRow(Icons.explore_outlined, langNotifier.translate('latitude_label'), state.currentPosition.latitude.toStringAsFixed(3), isDark)),
              Expanded(child: _buildInfoRow(Icons.explore_outlined, langNotifier.translate('longitude_label'), state.currentPosition.longitude.toStringAsFixed(3), isDark)),
            ],
          ),
          const Padding(padding: EdgeInsets.symmetric(vertical: 16), child: Divider()),
          Row(
            children: [
              Expanded(child: _buildInfoRow(Icons.gps_fixed_rounded, langNotifier.translate('accuracy_label'), '± ${state.accuracy.toStringAsFixed(3)} m', isDark)),
              Expanded(child: _buildInfoRow(Icons.speed_rounded, langNotifier.translate('speed_label'), '${state.speed.toStringAsFixed(3)} km/h', isDark)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value, bool isDark) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: isDark ? AppColors.surfaceVariantDark : AppColors.grey50, 
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 18, color: isDark ? AppColors.white : AppColors.black),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label, 
                style: AppTextStyles.caption.copyWith(
                  fontWeight: FontWeight.bold,
                  color: isDark ? AppColors.textSecondaryDark : AppColors.grey500,
                  fontSize: 10,
                ),
              ),
              Text(
                value, 
                style: AppTextStyles.labelSmall.copyWith(
                  fontWeight: FontWeight.w700,
                  color: isDark ? AppColors.white : AppColors.black,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildGeofenceCard(bool isDark, bool inOffice, LanguageNotifier langNotifier) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: (inOffice ? AppColors.success : AppColors.warning).withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: (inOffice ? AppColors.success : AppColors.warning).withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          Icon(inOffice ? Icons.verified_user_rounded : Icons.location_off_rounded, color: inOffice ? AppColors.success : AppColors.warning, size: 32),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  inOffice ? langNotifier.translate('inside_office_caps') : langNotifier.translate('outside_office_caps'),
                  style: TextStyle(
                    color: inOffice ? AppColors.success : AppColors.warning,
                    fontWeight: FontWeight.w900,
                    fontSize: 12,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  inOffice ? langNotifier.translate('attendance_valid_msg') : langNotifier.translate('away_from_office_msg'),
                  style: AppTextStyles.caption.copyWith(
                    color: (inOffice ? AppColors.success : AppColors.warning).withOpacity(0.8),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTodaySummary(bool isDark, LanguageNotifier langNotifier) {
    final historyAsync = ref.watch(filteredLocationHistoryProvider);
    final attendanceState = ref.watch(attendanceControllerProvider).value;

    final historyItems = historyAsync.value ?? [];
    
    // 1. Calculate total distance traveled
    double totalDistanceKm = 0.0;
    if (historyItems.length > 1) {
      for (int i = 0; i < historyItems.length - 1; i++) {
        final dMeters = const Distance().as(
          LengthUnit.Meter,
          historyItems[i].position,
          historyItems[i + 1].position,
        );
        totalDistanceKm += dMeters / 1000.0;
      }
    }

    // 2. Calculate active shift working time
    Duration activeDuration = Duration.zero;
    if (attendanceState != null && attendanceState.checkInTime != null) {
      final endTime = attendanceState.checkOutTime ?? DateTime.now();
      activeDuration = endTime.difference(attendanceState.checkInTime!);
      if (activeDuration.isNegative) activeDuration = Duration.zero;
    }
    final hours = activeDuration.inHours;
    final mins = activeDuration.inMinutes.remainder(60);

    // 3. Count total stops/checkpoints
    final stopsCount = historyItems.length;

    // 4. Find max speed
    double maxSpeed = 0.0;
    for (final item in historyItems) {
      if (item.speed != null && item.speed! > maxSpeed) {
        maxSpeed = item.speed!;
      }
    }

    final distanceStr = langNotifier.translate('distance_km').replaceAll('{distance}', totalDistanceKm.toStringAsFixed(3));
    final timeStr = langNotifier.translate('time_hm').replaceAll('{hours}', hours.toString()).replaceAll('{mins}', mins.toString());
    final stopsStr = langNotifier.translate('stops_count_caps').replaceAll('{stops}', stopsCount.toString());
    final maxSpeedStr = langNotifier.translate('speed_kmh').replaceAll('{speed}', maxSpeed.toStringAsFixed(3));

    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 1.3,
      children: [
        _buildSummaryCard(langNotifier.translate('distance_caps'), distanceStr, Icons.route_rounded, isDark),
        _buildSummaryCard(langNotifier.translate('time_caps'), timeStr, Icons.timer_outlined, isDark),
        _buildSummaryCard(langNotifier.translate('stops_caps'), stopsStr, Icons.pin_drop_outlined, isDark),
        _buildSummaryCard(langNotifier.translate('max_speed_caps'), maxSpeedStr, Icons.speed_rounded, isDark),
      ],
    );
  }

  Widget _buildSummaryCard(String label, String value, IconData icon, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: isDark ? AppColors.borderDark : AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 18, color: AppColors.primary),
          const SizedBox(height: 12),
          Text(
            value, 
            style: AppTextStyles.labelLarge.copyWith(
              fontWeight: FontWeight.w900, 
              height: 1,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            label, 
            style: AppTextStyles.caption.copyWith(
              fontSize: 9, 
              fontWeight: FontWeight.bold,
              color: isDark ? AppColors.textSecondaryDark : AppColors.grey500,
            ), 
            maxLines: 1, 
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons(bool isDark, BuildContext context, LanguageNotifier langNotifier) {
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const LocationHistoryScreen()),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.history_rounded, size: 20),
                const SizedBox(width: 12),
                Text(langNotifier.translate('view_location_history_btn'), style: const TextStyle(fontWeight: FontWeight.bold)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton(
            onPressed: () => ref.read(locationProvider.notifier).refreshLocation(),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              side: BorderSide(color: isDark ? AppColors.borderDark : AppColors.divider),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
            child: Text(langNotifier.translate('manual_sync_btn')),
          ),
        ),
      ],
    );
  }
}
