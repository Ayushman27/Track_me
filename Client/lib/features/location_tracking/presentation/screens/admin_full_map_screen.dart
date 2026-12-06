import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/entities/employee_live_location.dart';
import '../providers/location_provider.dart';
import '../../../../core/localization/language_provider.dart';
import '../../../../shared/widgets/loading_indicator.dart';

class AdminFullMapScreen extends ConsumerStatefulWidget {
  final String? initialEmployeeId;
  const AdminFullMapScreen({super.key, this.initialEmployeeId});

  @override
  ConsumerState<AdminFullMapScreen> createState() => _AdminFullMapScreenState();
}

class _AdminFullMapScreenState extends ConsumerState<AdminFullMapScreen> {
  final MapController _mapController = MapController();
  final TextEditingController _searchController = TextEditingController();
  EmployeeLiveLocation? _selectedEmployee;
  bool _isSearching = false;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text.trim().toLowerCase();
      });
    });

    if (widget.initialEmployeeId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final locationsAsync = ref.read(adminAllLocationsProvider);
        locationsAsync.whenData((locations) {
          try {
            final emp = locations.firstWhere((e) => e.id == widget.initialEmployeeId || e.employeeId == widget.initialEmployeeId);
            _centerOnEmployee(emp);
          } catch (_) {}
        });
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _mapController.dispose();
    super.dispose();
  }

  void _centerOnEmployee(EmployeeLiveLocation emp) {
    setState(() => _selectedEmployee = emp);
    _mapController.move(emp.position, 15.5);
    final langNotifier = ref.read(languageProvider.notifier);
    _showEmployeeDetailsSheet(emp, langNotifier);
  }

  void _fitAllMarkers(List<EmployeeLiveLocation> locations) {
    if (locations.isEmpty) return;
    setState(() => _selectedEmployee = null);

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
      padding: const EdgeInsets.all(50),
    ));
  }

  void _showEmployeeDetailsSheet(EmployeeLiveLocation emp, LanguageNotifier langNotifier) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: isDark ? AppColors.surfaceDark : AppColors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.2),
                blurRadius: 20,
                offset: const Offset(0, -4),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.grey700 : AppColors.grey300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: emp.isLive ? AppColors.primary.withValues(alpha: 0.15) : AppColors.grey200,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: emp.isLive ? AppColors.success : AppColors.grey400,
                        width: 2.5,
                      ),
                    ),
                    child: Center(
                      child: Text(
                        emp.initials,
                        style: AppTextStyles.headingMedium.copyWith(
                          color: emp.isLive ? AppColors.primary : AppColors.grey600,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          emp.fullName,
                          style: AppTextStyles.headingSmall.copyWith(
                            fontWeight: FontWeight.bold,
                            color: isDark ? AppColors.white : AppColors.black,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${emp.designation} • ${emp.department}',
                          style: AppTextStyles.caption.copyWith(
                            color: isDark ? AppColors.textSecondaryDark : AppColors.grey600,
                          ),
                        ),
                        Text(
                          'ID: ${emp.employeeId}',
                          style: AppTextStyles.caption.copyWith(
                            fontSize: 10,
                            color: AppColors.grey500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: (emp.isLive ? AppColors.success : AppColors.grey500).withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: emp.isLive ? AppColors.success : AppColors.grey500,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          emp.statusLabel,
                          style: AppTextStyles.caption.copyWith(
                            color: emp.isLive ? AppColors.success : AppColors.grey600,
                            fontWeight: FontWeight.bold,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              const Divider(),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _buildMetricTile(
                      Icons.battery_charging_full_rounded,
                      '${emp.batteryPercentage}%',
                      langNotifier.translate('battery_level'),
                      isDark,
                    ),
                  ),
                  Expanded(
                    child: _buildMetricTile(
                      Icons.wifi_rounded,
                      emp.networkStatus,
                      langNotifier.translate('signal_status'),
                      isDark,
                    ),
                  ),
                  Expanded(
                    child: _buildMetricTile(
                      Icons.access_time_rounded,
                      DateFormat('HH:mm').format(emp.lastUpdated),
                      langNotifier.translate('last_ping'),
                      isDark,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.backgroundDark : AppColors.grey50,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: isDark ? AppColors.borderDark : AppColors.divider),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.location_on_rounded, size: 20, color: AppColors.primary),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            langNotifier.translate('current_address_caps'),
                            style: AppTextStyles.caption.copyWith(
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                              color: AppColors.grey500,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            emp.address,
                            style: AppTextStyles.bodySmall.copyWith(
                              fontWeight: FontWeight.w600,
                              color: isDark ? AppColors.white : AppColors.black,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () async {
                    if (emp.phoneNumber.isNotEmpty) {
                      final url = Uri.parse('tel:${emp.phoneNumber}');
                      if (await canLaunchUrl(url)) {
                        await launchUrl(url);
                      }
                    }
                  },
                  icon: const Icon(Icons.call_rounded, size: 20),
                  label: Text(langNotifier.translate('call_employee_format').replaceAll('{name}', emp.fullName.split(' ').first).replaceAll('{phone}', emp.phoneNumber)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],
          ),
        );
      },
    );
  }

  Widget _buildMetricTile(IconData icon, String value, String label, bool isDark) {
    return Column(
      children: [
        Icon(icon, size: 22, color: AppColors.primary),
        const SizedBox(height: 6),
        Text(
          value,
          style: AppTextStyles.labelMedium.copyWith(
            fontWeight: FontWeight.bold,
            color: isDark ? AppColors.white : AppColors.black,
          ),
        ),
        Text(
          label,
          style: AppTextStyles.caption.copyWith(
            fontSize: 10,
            color: isDark ? AppColors.textSecondaryDark : AppColors.grey500,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final asyncLocations = ref.watch(adminAllLocationsProvider);
    final langNotifier = ref.watch(languageProvider.notifier);

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : AppColors.background,
      appBar: AppBar(
        title: _isSearching
            ? TextField(
                controller: _searchController,
                autofocus: true,
                style: TextStyle(color: isDark ? AppColors.white : AppColors.black),
                decoration: InputDecoration(
                  hintText: langNotifier.translate('search_staff_hint'),
                  border: InputBorder.none,
                ),
              )
            : Text(langNotifier.translate('live_field_map_title')),
        centerTitle: !_isSearching,
        backgroundColor: isDark ? AppColors.surfaceDark : AppColors.white,
        elevation: 1,
        actions: [
          IconButton(
            onPressed: () {
              setState(() {
                _isSearching = !_isSearching;
                if (!_isSearching) {
                  _searchController.clear();
                  _searchQuery = '';
                }
              });
            },
            icon: Icon(_isSearching ? Icons.close : Icons.search_rounded),
            tooltip: _isSearching ? langNotifier.translate('close_search_tooltip') : langNotifier.translate('search_staff_tooltip'),
          ),
          asyncLocations.when(
            data: (locations) => IconButton(
              onPressed: () => _fitAllMarkers(locations),
              icon: const Icon(Icons.center_focus_strong_rounded, color: AppColors.primary),
              tooltip: langNotifier.translate('fit_all_employees_tooltip'),
            ),
            loading: () => const SizedBox(),
            error: (_, __) => const SizedBox(),
          ),
          IconButton(
            onPressed: () => ref.invalidate(adminAllLocationsProvider),
            icon: const Icon(Icons.refresh_rounded),
            tooltip: langNotifier.translate('refresh_locations_tooltip'),
          ),
        ],
      ),
      body: asyncLocations.when(
        loading: () => const AppLoadingIndicator(),
        error: (err, _) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline_rounded, size: 48, color: AppColors.error),
              const SizedBox(height: 16),
              Text(langNotifier.translate('load_locations_fail'), style: AppTextStyles.headingSmall),
              const SizedBox(height: 8),
              Text('$err', style: AppTextStyles.bodySmall, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => ref.invalidate(adminAllLocationsProvider),
                child: Text(langNotifier.translate('retry_btn')),
              ),
            ],
          ),
        ),
        data: (allLocations) {
          final filteredLocations = allLocations.where((emp) {
            if (_searchQuery.isEmpty) return true;
            return emp.fullName.toLowerCase().contains(_searchQuery) ||
                emp.department.toLowerCase().contains(_searchQuery) ||
                emp.designation.toLowerCase().contains(_searchQuery) ||
                emp.employeeId.toLowerCase().contains(_searchQuery);
          }).toList();

          final initialCenter = filteredLocations.isNotEmpty
              ? filteredLocations.first.position
              : const LatLng(28.5700, 77.3200);

          return Stack(
            children: [
              // 1. Full Screen FlutterMap
              FlutterMap(
                mapController: _mapController,
                options: MapOptions(
                  initialCenter: initialCenter,
                  initialZoom: 13.5,
                  interactionOptions: const InteractionOptions(
                    flags: InteractiveFlag.all,
                  ),
                ),
                children: [
                  TileLayer(
                    urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.humantech.trackme',
                  ),
                  MarkerLayer(
                    markers: filteredLocations.map((emp) {
                      final isSelected = _selectedEmployee?.id == emp.id;
                      return Marker(
                        point: emp.position,
                        width: 85,
                        height: 75,
                        child: GestureDetector(
                          onTap: () {
                            setState(() => _selectedEmployee = emp);
                            _mapController.move(emp.position, 15.5);
                            _showEmployeeDetailsSheet(emp, langNotifier);
                          },
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 250),
                                padding: const EdgeInsets.all(3),
                                decoration: BoxDecoration(
                                  color: emp.isLive ? AppColors.success : AppColors.grey500,
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: (emp.isLive ? AppColors.success : Colors.black)
                                          .withValues(alpha: isSelected ? 0.6 : 0.3),
                                      blurRadius: isSelected ? 14 : 6,
                                      spreadRadius: isSelected ? 4 : 1,
                                    ),
                                  ],
                                ),
                                child: CircleAvatar(
                                  radius: isSelected ? 20 : 16,
                                  backgroundColor: isDark ? AppColors.surfaceDark : AppColors.white,
                                  child: Text(
                                    emp.initials,
                                    style: TextStyle(
                                      fontSize: isSelected ? 13 : 11,
                                      fontWeight: FontWeight.bold,
                                      color: isDark ? AppColors.white : AppColors.black,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                decoration: BoxDecoration(
                                  color: (isDark ? AppColors.surfaceDark : AppColors.white)
                                      .withValues(alpha: 0.95),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: emp.isLive ? AppColors.success : AppColors.grey400,
                                    width: 1,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.1),
                                      blurRadius: 4,
                                    ),
                                  ],
                                ),
                                child: Text(
                                  emp.fullName.split(' ').first,
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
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

              // 2. Active Count Banner Top
              Positioned(
                top: 16,
                left: 16,
                right: 16,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    color: (isDark ? AppColors.surfaceDark : AppColors.white).withValues(alpha: 0.92),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.1),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 10,
                            height: 10,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: AppColors.success,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            langNotifier.translate('active_staff_count').replaceAll('{active_count}', filteredLocations.where((e) => e.isLive).length.toString()),
                            style: AppTextStyles.labelMedium.copyWith(
                              fontWeight: FontWeight.bold,
                              color: isDark ? AppColors.white : AppColors.black,
                            ),
                          ),
                        ],
                      ),
                      Text(
                        langNotifier.translate('total_staff_count').replaceAll('{total_count}', filteredLocations.length.toString()),
                        style: AppTextStyles.caption.copyWith(
                          fontWeight: FontWeight.w600,
                          color: isDark ? AppColors.textSecondaryDark : AppColors.grey600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // 3. Persistent Bottom Employee Name Tags Overlay
              Positioned(
                bottom: 24,
                left: 0,
                right: 0,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 16),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        color: (isDark ? AppColors.surfaceDark : AppColors.white).withValues(alpha: 0.95),
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.15),
                            blurRadius: 15,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(left: 4, bottom: 8),
                            child: Text(
                              langNotifier.translate('staff_directory_hint'),
                              style: AppTextStyles.caption.copyWith(
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1.2,
                                color: isDark ? AppColors.textSecondaryDark : AppColors.grey600,
                              ),
                            ),
                          ),
                          SizedBox(
                            height: 46,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: filteredLocations.length + 1,
                              separatorBuilder: (_, __) => const SizedBox(width: 10),
                              itemBuilder: (context, index) {
                                if (index == 0) {
                                  final isAllSelected = _selectedEmployee == null;
                                  return ChoiceChip(
                                    avatar: const Icon(Icons.map_rounded, size: 16, color: Colors.white),
                                    label: Text(langNotifier.translate('all_staff_filter').replaceAll('{total}', filteredLocations.length.toString())),
                                    selected: isAllSelected,
                                    onSelected: (_) => _fitAllMarkers(filteredLocations),
                                    selectedColor: AppColors.primary,
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                    labelStyle: TextStyle(
                                      color: isAllSelected ? Colors.white : (isDark ? AppColors.white : AppColors.black),
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                    ),
                                  );
                                }
                                final emp = filteredLocations[index - 1];
                                final isSelected = _selectedEmployee?.id == emp.id;

                                return ChoiceChip(
                                  avatar: CircleAvatar(
                                    radius: 12,
                                    backgroundColor: emp.isLive ? AppColors.success : AppColors.grey500,
                                    child: Text(
                                      emp.initials,
                                      style: const TextStyle(
                                        fontSize: 9,
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  label: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(emp.fullName),
                                      const SizedBox(width: 6),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                                        decoration: BoxDecoration(
                                          color: isSelected
                                              ? Colors.white.withValues(alpha: 0.25)
                                              : (isDark ? AppColors.grey800 : AppColors.grey200),
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          emp.department,
                                          style: TextStyle(
                                            fontSize: 9,
                                            fontWeight: FontWeight.w600,
                                            color: isSelected ? Colors.white : (isDark ? AppColors.white : AppColors.black),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  selected: isSelected,
                                  onSelected: (_) {
                                    setState(() => _selectedEmployee = emp);
                                    _mapController.move(emp.position, 15.5);
                                    _showEmployeeDetailsSheet(emp, langNotifier);
                                  },
                                  selectedColor: AppColors.primary,
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                  labelStyle: TextStyle(
                                    color: isSelected ? Colors.white : (isDark ? AppColors.white : AppColors.black),
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
