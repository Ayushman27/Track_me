import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../location_tracking/domain/entities/employee_live_location.dart';
import '../../../location_tracking/presentation/providers/location_provider.dart';

class AdminLiveTrackingWidget extends ConsumerStatefulWidget {
  const AdminLiveTrackingWidget({super.key});

  @override
  ConsumerState<AdminLiveTrackingWidget> createState() => _AdminLiveTrackingWidgetState();
}

class _AdminLiveTrackingWidgetState extends ConsumerState<AdminLiveTrackingWidget> {
  final MapController _mapController = MapController();
  void _fitAllMarkers(List<EmployeeLiveLocation> locations) {
    if (locations.isEmpty) return;
    
    double minLat = locations.first.position.latitude;
    double maxLat = locations.first.position.latitude;
    double minLng = locations.first.position.longitude;
    double maxLng = locations.first.position.longitude;

    for (var loc in locations) {
      if (loc.position.latitude < minLat) minLat = loc.position.latitude;
      if (loc.position.latitude > maxLat) maxLat = loc.position.latitude;
      if (loc.position.longitude < minLng) minLng = loc.position.longitude;
      if (loc.position.longitude > maxLng) maxLng = loc.position.longitude;
    }

    final bounds = LatLngBounds(
      LatLng(minLat, minLng),
      LatLng(maxLat, maxLng),
    );

    _mapController.fitCamera(CameraFit.bounds(
      bounds: bounds,
      padding: const EdgeInsets.all(40),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final asyncLocations = ref.watch(adminAllLocationsProvider);

    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surface,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: isDark ? AppColors.borderDark : AppColors.divider),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'LIVE FIELD TRACKING',
                    style: AppTextStyles.caption.copyWith(
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.2,
                      fontSize: 10,
                      color: isDark ? AppColors.textSecondaryDark : AppColors.grey500,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.success,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Employee Locations',
                        style: AppTextStyles.headingSmall.copyWith(
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              Row(
                children: [
                  IconButton(
                    onPressed: () => context.push(AppRoutes.adminLiveMap),
                    icon: const Icon(Icons.fullscreen_rounded, size: 22, color: AppColors.primary),
                    tooltip: 'Open Full Map Screen',
                  ),
                  IconButton(
                    onPressed: () => ref.invalidate(adminAllLocationsProvider),
                    icon: Icon(Icons.refresh_rounded, size: 20, color: isDark ? AppColors.white : AppColors.black),
                    tooltip: 'Refresh Locations',
                  ),
                  asyncLocations.when(
                    data: (locs) => IconButton(
                      onPressed: () => _fitAllMarkers(locs),
                      icon: const Icon(Icons.center_focus_strong_rounded, size: 20, color: AppColors.primary),
                      tooltip: 'Fit All Employees',
                    ),
                    loading: () => const SizedBox(),
                    error: (_, __) => const SizedBox(),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: Stack(
              children: [
                SizedBox(
                  height: 260,
                  width: double.infinity,
              child: asyncLocations.when(
                loading: () => Container(
                  color: isDark ? AppColors.surfaceVariantDark : AppColors.grey100,
                  child: const Center(child: CircularProgressIndicator()),
                ),
                error: (err, _) => Container(
                  color: isDark ? AppColors.surfaceVariantDark : AppColors.grey100,
                  child: Center(
                    child: Text('Unable to load locations: $err', style: AppTextStyles.bodySmall),
                  ),
                ),
                data: (locations) {
                  final initialPos = locations.isNotEmpty
                      ? locations.first.position
                      : const LatLng(28.5700, 77.3200);

                  return GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => context.push(AppRoutes.adminLiveMap),
                    child: FlutterMap(
                      mapController: _mapController,
                      options: MapOptions(
                        initialCenter: initialPos,
                        initialZoom: 13.5,
                        interactionOptions: const InteractionOptions(
                          flags: InteractiveFlag.none,
                        ),
                      ),
                      children: [
                        TileLayer(
                          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                          userAgentPackageName: 'com.humantech.trackme',
                        ),
                        MarkerLayer(
                          markers: locations.map((emp) {
                            return Marker(
                              point: emp.position,
                              width: 80,
                              height: 70,
                              child: GestureDetector(
                                onTap: () => context.push(AppRoutes.adminLiveMap, extra: emp.id),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(3),
                                      decoration: BoxDecoration(
                                        color: emp.isLive ? AppColors.success : AppColors.grey500,
                                        shape: BoxShape.circle,
                                        boxShadow: [
                                          BoxShadow(
                                            color: (emp.isLive ? AppColors.success : Colors.black)
                                                .withValues(alpha: 0.3),
                                            blurRadius: 6,
                                          ),
                                        ],
                                      ),
                                      child: CircleAvatar(
                                        radius: 15,
                                        backgroundColor: isDark ? AppColors.surfaceDark : AppColors.white,
                                        child: Text(
                                          emp.initials,
                                          style: TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold,
                                            color: isDark ? AppColors.white : AppColors.black,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: (isDark ? AppColors.surfaceDark : AppColors.white)
                                            .withValues(alpha: 0.95),
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(
                                          color: emp.isLive ? AppColors.success : AppColors.grey400,
                                          width: 1,
                                        ),
                                      ),
                                      child: Text(
                                        emp.fullName.split(' ').first,
                                        style: TextStyle(
                                          fontSize: 9,
                                          fontWeight: FontWeight.w700,
                                          color: isDark ? AppColors.white : AppColors.black,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            Positioned(
              bottom: 12,
              right: 12,
              child: InkWell(
                onTap: () => context.push(AppRoutes.adminLiveMap),
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.25),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.open_in_full_rounded, size: 14, color: Colors.white),
                      SizedBox(width: 6),
                      Text(
                        'Expand Map',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
          const SizedBox(height: 16),
          asyncLocations.when(
            data: (locations) {
              if (locations.isEmpty) return const SizedBox();
              return SizedBox(
                height: 38,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: locations.length + 1,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      return ChoiceChip(
                        label: Text('All Staff (${locations.length})'),
                        selected: false,
                        onSelected: (_) => context.push(AppRoutes.adminLiveMap),
                        selectedColor: AppColors.primary,
                        labelStyle: TextStyle(
                          color: isDark ? AppColors.white : AppColors.black,
                          fontWeight: FontWeight.bold,
                          fontSize: 11,
                        ),
                      );
                    }
                    final emp = locations[index - 1];
                    return ChoiceChip(
                      avatar: CircleAvatar(
                        radius: 10,
                        backgroundColor: emp.isLive ? AppColors.success : AppColors.grey500,
                        child: Text(
                          emp.initials,
                          style: const TextStyle(fontSize: 8, color: Colors.white, fontWeight: FontWeight.bold),
                        ),
                      ),
                      label: Text(emp.fullName.split(' ').first),
                      selected: false,
                      onSelected: (_) => context.push(AppRoutes.adminLiveMap, extra: emp.id),
                      selectedColor: AppColors.primary,
                      labelStyle: TextStyle(
                        color: isDark ? AppColors.white : AppColors.black,
                        fontWeight: FontWeight.bold,
                        fontSize: 11,
                      ),
                    );
                  },
                ),
              );
            },
            loading: () => const SizedBox(),
            error: (_, __) => const SizedBox(),
          ),
        ],
      ),
    );
  }
}
