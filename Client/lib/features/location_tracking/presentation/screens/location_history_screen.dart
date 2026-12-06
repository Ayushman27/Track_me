import 'dart:async';
import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../providers/location_provider.dart';
import '../../domain/entities/location_history_entity.dart';
import '../../../../core/localization/language_provider.dart';
import '../../../../shared/widgets/loading_indicator.dart';

class LocationHistoryScreen extends ConsumerStatefulWidget {
  final String? employeeId;
  const LocationHistoryScreen({super.key, this.employeeId});

  @override
  ConsumerState<LocationHistoryScreen> createState() => _LocationHistoryScreenState();
}

class _LocationHistoryScreenState extends ConsumerState<LocationHistoryScreen> {
  bool _isPlaying = false;
  int _playbackIndex = 0;
  Timer? _playbackTimer;
  double _playbackSpeed = 1.0;

  @override
  void dispose() {
    _playbackTimer?.cancel();
    super.dispose();
  }

  void _togglePlayback(List<LocationHistoryEntity> items) {
    if (items.isEmpty) return;
    if (_isPlaying) {
      _stopPlayback();
    } else {
      _startPlayback(items);
    }
  }

  void _startPlayback(List<LocationHistoryEntity> items) {
    if (items.length < 2) return;
    setState(() {
      _isPlaying = true;
      if (_playbackIndex >= items.length - 1) {
        _playbackIndex = 0;
      }
    });

    _playbackTimer?.cancel();
    final intervalMs = (1000 / _playbackSpeed).round();
    _playbackTimer = Timer.periodic(Duration(milliseconds: intervalMs), (timer) {
      if (_playbackIndex < items.length - 1) {
        setState(() {
          _playbackIndex++;
        });
      } else {
        _stopPlayback();
      }
    });
  }

  void _stopPlayback() {
    _playbackTimer?.cancel();
    setState(() {
      _isPlaying = false;
    });
  }

  void _cycleSpeed() {
    setState(() {
      if (_playbackSpeed == 1.0) {
        _playbackSpeed = 2.0;
      } else if (_playbackSpeed == 2.0) {
        _playbackSpeed = 4.0;
      } else {
        _playbackSpeed = 1.0;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final historyAsync = ref.watch(filteredLocationHistoryProvider);
    final selectedDate = ref.watch(selectedHistoryDateProvider);
    final langNotifier = ref.watch(languageProvider.notifier);

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : AppColors.background,
      appBar: AppBar(
        title: Text(langNotifier.translate('location_history_title')),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () {
              ref.read(locationHistoryProvider.notifier).fetchHistory(
                employeeId: widget.employeeId,
                date: selectedDate,
              );
            },
          ),
        ],
      ),
      body: historyAsync.when(
        loading: () => const AppLoadingIndicator(),
        error: (err, stack) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline_rounded, size: 48, color: AppColors.error),
                const SizedBox(height: 16),
                Text(langNotifier.translate('location_history_load_fail'), style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () {
                    ref.read(locationHistoryProvider.notifier).fetchHistory(
                      employeeId: widget.employeeId,
                      date: selectedDate,
                    );
                  },
                  child: Text(langNotifier.translate('retry_btn')),
                ),
              ],
            ),
          ),
        ),
        data: (historyItems) {
          final liveState = ref.watch(locationProvider);
          final points = historyItems.map((e) => e.position).toList();
          final now = DateTime.now();
          final isTodaySelected = selectedDate.year == now.year &&
              selectedDate.month == now.month &&
              selectedDate.day == now.day;

          return Column(
            children: [
              _buildDateFilter(context, ref, selectedDate, isDark),
              if (points.isNotEmpty) ...[
                _buildPlaybackMap(points, historyItems, isDark),
                _buildPlaybackControls(historyItems, isDark),
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
                    itemCount: historyItems.length,
                    itemBuilder: (context, index) {
                      final item = historyItems[index];
                      final isLast = index == historyItems.length - 1;
                      final isHighlighted = index == _playbackIndex;
                      return _TimelineItem(
                        item: item,
                        isLast: isLast,
                        isDark: isDark,
                        isHighlighted: isHighlighted,
                        langNotifier: langNotifier,
                      );
                    },
                  ),
                ),
              ] else if (isTodaySelected) ...[
                _buildLiveCurrentLocationMap(isDark, liveState),
                Expanded(
                  child: _buildCurrentLocationTimelineItem(isDark, liveState, langNotifier),
                ),
              ] else ...[
                Expanded(
                  child: _buildEmptyState(isDark, langNotifier),
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _buildDateFilter(BuildContext context, WidgetRef ref, DateTime selectedDate, bool isDark) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: selectedDate,
                  firstDate: DateTime(2025),
                  lastDate: DateTime.now(),
                );
                if (picked != null) {
                  ref.read(selectedHistoryDateProvider.notifier).state = picked;
                  ref.read(locationHistoryProvider.notifier).fetchHistory(
                    employeeId: widget.employeeId,
                    date: picked,
                  );
                }
              },
              borderRadius: BorderRadius.circular(15),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.surfaceDark : AppColors.surface,
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: isDark ? AppColors.borderDark : AppColors.divider),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.calendar_today_rounded, size: 18, color: AppColors.primary),
                    const SizedBox(width: 12),
                    Text(
                      DateFormat('EEE, MMM dd, yyyy').format(selectedDate),
                      style: AppTextStyles.labelSmall.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const Spacer(),
                    const Icon(Icons.keyboard_arrow_down_rounded, size: 20, color: AppColors.grey500),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlaybackMap(List<LatLng> points, List<LocationHistoryEntity> items, bool isDark) {
    final activePos = (points.isNotEmpty && _playbackIndex < points.length)
        ? points[_playbackIndex]
        : (points.isNotEmpty ? points.first : const LatLng(28.5700, 77.3200));

    return Container(
      height: 220,
      width: double.infinity,
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.grey100,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: isDark ? AppColors.borderDark : AppColors.divider),
      ),
      clipBehavior: Clip.antiAlias,
      child: FlutterMap(
        options: MapOptions(
          initialCenter: activePos,
          initialZoom: 14.0,
        ),
        children: [
          TileLayer(
            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            userAgentPackageName: 'com.humantech.trackme',
            tileBuilder: isDark
                ? (context, tileWidget, tile) {
                    return ColorFiltered(
                      colorFilter: const ColorFilter.matrix([
                        -1.0, 0.0, 0.0, 0.0, 255.0,
                        0.0, -1.0, 0.0, 0.0, 255.0,
                        0.0, 0.0, -1.0, 0.0, 255.0,
                        0.0, 0.0, 0.0, 1.0, 0.0,
                      ]),
                      child: tileWidget,
                    );
                  }
                : null,
          ),
          if (points.length > 1)
            PolylineLayer(
              polylines: [
                Polyline(
                  points: points,
                  strokeWidth: 4.0,
                  color: AppColors.primary,
                ),
              ],
            ),
          MarkerLayer(
            markers: [
              ...List.generate(points.length, (index) {
                final pt = points[index];
                
                // Color determination
                Color color;
                double size;
                if (index == 0) {
                  // Clock-in: Green dot
                  color = AppColors.success;
                  size = 14.0;
                } else if (index == points.length - 1) {
                  // Clock-out: Red dot
                  color = AppColors.error;
                  size = 14.0;
                } else {
                  // Intermediate points: Blue dot
                  color = AppColors.info;
                  size = 10.0;
                }

                return Marker(
                  point: pt,
                  width: size + 8,
                  height: size + 8,
                  child: Container(
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                      boxShadow: [
                        BoxShadow(
                          color: color.withOpacity(0.4),
                          blurRadius: 4,
                          spreadRadius: 1,
                        ),
                      ],
                    ),
                  ),
                );
              }),
              if (points.isNotEmpty)
                Marker(
                  point: activePos,
                  width: 36,
                  height: 36,
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.3),
                          blurRadius: 6,
                          spreadRadius: 1,
                        ),
                      ],
                    ),
                    child: Center(
                      child: Container(
                        width: 26,
                        height: 26,
                        decoration: const BoxDecoration(
                          color: AppColors.primary,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.navigation_rounded,
                          color: Colors.white,
                          size: 14,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPlaybackControls(List<LocationHistoryEntity> items, bool isDark) {
    if (items.length < 2) return const SizedBox.shrink();

    final activeTimeStr = DateFormat('hh:mm a').format(items[_playbackIndex].timestamp.toLocal());

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isDark ? AppColors.borderDark : AppColors.divider),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: () => _togglePlayback(items),
            icon: Icon(
              _isPlaying ? Icons.pause_circle_filled_rounded : Icons.play_circle_fill_rounded,
              color: AppColors.primary,
              size: 32,
            ),
          ),
          Expanded(
            child: SliderTheme(
              data: SliderTheme.of(context).copyWith(
                trackHeight: 4,
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
              ),
              child: Slider(
                value: _playbackIndex.toDouble().clamp(0.0, (items.length - 1).toDouble()),
                min: 0.0,
                max: (items.length - 1).toDouble(),
                activeColor: AppColors.primary,
                onChanged: (val) {
                  setState(() {
                    _playbackIndex = val.round();
                  });
                },
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            activeTimeStr,
            style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(width: 8),
          InkWell(
            onTap: _cycleSpeed,
            borderRadius: BorderRadius.circular(8),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '${_playbackSpeed.toInt()}x',
                style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 11),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLiveCurrentLocationMap(bool isDark, CurrentLocationState liveState) {
    return Container(
      height: 220,
      width: double.infinity,
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.grey100,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: isDark ? AppColors.borderDark : AppColors.divider),
      ),
      clipBehavior: Clip.antiAlias,
      child: FlutterMap(
        options: MapOptions(
          initialCenter: liveState.currentPosition,
          initialZoom: 15.0,
        ),
        children: [
          TileLayer(
            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            userAgentPackageName: 'com.humantech.trackme',
            tileBuilder: isDark
                ? (context, tileWidget, tile) {
                    return ColorFiltered(
                      colorFilter: const ColorFilter.matrix([
                        -1.0, 0.0, 0.0, 0.0, 255.0,
                        0.0, -1.0, 0.0, 0.0, 255.0,
                        0.0, 0.0, -1.0, 0.0, 255.0,
                        0.0, 0.0, 0.0, 1.0, 0.0,
                      ]),
                      child: tileWidget,
                    );
                  }
                : null,
          ),
          CircleLayer(
            circles: [
              CircleMarker(
                point: liveState.currentPosition,
                radius: 60,
                useRadiusInMeter: true,
                color: AppColors.success.withOpacity(0.15),
                borderColor: AppColors.success.withOpacity(0.4),
                borderStrokeWidth: 2,
              ),
            ],
          ),
          MarkerLayer(
            markers: [
              Marker(
                point: liveState.currentPosition,
                width: 22,
                height: 22,
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.success,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.success.withOpacity(0.4),
                        blurRadius: 4,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCurrentLocationTimelineItem(bool isDark, CurrentLocationState liveState, LanguageNotifier langNotifier) {
    final liveItem = LocationHistoryEntity(
      id: 'live-current-loc',
      position: liveState.currentPosition,
      address: liveState.address.isNotEmpty
          ? liveState.address
          : langNotifier.translate('current_live_position_format')
              .replaceAll('{lat}', liveState.currentPosition.latitude.toStringAsFixed(3))
              .replaceAll('{lng}', liveState.currentPosition.longitude.toStringAsFixed(3)),
      timestamp: liveState.lastUpdate,
      status: LocationStatus.office,
      accuracy: liveState.accuracy,
      speed: liveState.speed,
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
      children: [
        _TimelineItem(
          item: liveItem,
          isLast: true,
          isDark: isDark,
          isHighlighted: true,
          langNotifier: langNotifier,
        ),
      ],
    );
  }

  Widget _buildEmptyState(bool isDark, LanguageNotifier langNotifier) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.location_off_rounded, size: 56, color: isDark ? AppColors.textSecondaryDark : AppColors.grey500),
            const SizedBox(height: 16),
            Text(
              langNotifier.translate('no_location_history_msg'),
              style: AppTextStyles.bodyMedium.copyWith(color: isDark ? AppColors.textSecondaryDark : AppColors.grey500),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _TimelineItem extends StatefulWidget {
  final LocationHistoryEntity item;
  final bool isLast;
  final bool isDark;
  final bool isHighlighted;
  final LanguageNotifier langNotifier;

  const _TimelineItem({
    required this.item,
    required this.isLast,
    required this.isDark,
    this.isHighlighted = false,
    required this.langNotifier,
  });

  @override
  State<_TimelineItem> createState() => _TimelineItemState();
}

class _TimelineItemState extends State<_TimelineItem> {
  static final Map<String, String> _addressCache = {};
  String? _resolvedAddress;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadAddress();
  }

  @override
  void didUpdateWidget(covariant _TimelineItem oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.item.position != widget.item.position) {
      _loadAddress();
    }
  }

  Future<void> _loadAddress() async {
    final lat = widget.item.position.latitude;
    final lng = widget.item.position.longitude;
    final key = '${lat.toStringAsFixed(4)},${lng.toStringAsFixed(4)}';

    final originalAddress = widget.item.address;
    if (originalAddress.isNotEmpty &&
        !originalAddress.startsWith('Checkpoint') &&
        !originalAddress.startsWith('Shift Checkpoint') &&
        !originalAddress.startsWith('Lat:')) {
      setState(() {
        _resolvedAddress = originalAddress;
      });
      return;
    }

    if (_addressCache.containsKey(key)) {
      setState(() {
        _resolvedAddress = _addressCache[key];
      });
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      await Future.delayed(Duration(milliseconds: (hashCode % 10) * 150));
      
      final dio = Dio();
      final response = await dio.get(
        'https://nominatim.openstreetmap.org/reverse',
        queryParameters: {
          'format': 'jsonv2',
          'lat': lat,
          'lng': lng,
        },
        options: Options(
          headers: {
            'User-Agent': 'Track_me_App/1.0',
          },
          receiveTimeout: const Duration(seconds: 5),
          connectTimeout: const Duration(seconds: 5),
        ),
      );

      if (response.statusCode == 200 && response.data != null) {
        final displayName = response.data['display_name']?.toString() ?? '';
        if (displayName.isNotEmpty) {
          _addressCache[key] = displayName;
          if (mounted) {
            setState(() {
              _resolvedAddress = displayName;
              _isLoading = false;
            });
          }
          return;
        }
      }
    } catch (e) {
      debugPrint('Error reverse geocoding in timeline: $e');
    }

    if (mounted) {
      setState(() {
        _resolvedAddress = 'Lat: ${lat.toStringAsFixed(4)}, Lng: ${lng.toStringAsFixed(4)}';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLast = widget.isLast;
    final isDark = widget.isDark;
    final isHighlighted = widget.isHighlighted;
    final item = widget.item;
    final langNotifier = widget.langNotifier;

    return IntrinsicHeight(
      child: Row(
        children: [
          Column(
            children: [
              Container(
                width: 16,
                height: 16,
                decoration: BoxDecoration(
                  color: _getStatusColor(item.status),
                  shape: BoxShape.circle,
                  border: Border.all(color: isHighlighted ? AppColors.primary : Colors.white, width: isHighlighted ? 3 : 2),
                  boxShadow: [
                    BoxShadow(color: _getStatusColor(item.status).withOpacity(0.3), blurRadius: 4, spreadRadius: 1),
                  ],
                ),
              ),
              if (!isLast)
                Expanded(
                  child: Container(
                    width: 2,
                    color: isDark ? AppColors.borderDark : AppColors.divider,
                  ),
                ),
            ],
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      DateFormat('hh:mm a').format(item.timestamp.toLocal()),
                      style: AppTextStyles.labelSmall.copyWith(
                        fontWeight: FontWeight.bold,
                        color: isHighlighted ? AppColors.primary : null,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: _getStatusColor(item.status).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        langNotifier.translate(item.status.label.toLowerCase().replaceAll(' ', '_')).toUpperCase(),
                        style: TextStyle(color: _getStatusColor(item.status), fontSize: 8, fontWeight: FontWeight.w900),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 24),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: isHighlighted
                        ? AppColors.primary.withOpacity(0.08)
                        : (isDark ? AppColors.surfaceDark : AppColors.surface),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isHighlighted
                          ? AppColors.primary
                          : (isDark ? AppColors.borderDark : AppColors.divider),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (_isLoading && _resolvedAddress == null)
                        const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      else
                        Text(
                          _resolvedAddress ?? 'Lat: ${item.position.latitude.toStringAsFixed(4)}, Lng: ${item.position.longitude.toStringAsFixed(4)}',
                          style: AppTextStyles.bodySmall.copyWith(fontWeight: FontWeight.w600),
                        ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 12,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.gps_fixed_rounded, size: 12, color: isDark ? AppColors.textSecondaryDark : AppColors.grey500),
                              const SizedBox(width: 4),
                              Text(langNotifier.translate('accuracy_format').replaceAll('{acc}', item.accuracy.toStringAsFixed(3)), style: AppTextStyles.caption.copyWith(fontSize: 10)),
                            ],
                          ),
                          if (item.speed != null && item.speed! > 0)
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.speed_rounded, size: 12, color: isDark ? AppColors.textSecondaryDark : AppColors.grey500),
                                const SizedBox(width: 4),
                                Text(langNotifier.translate('speed_format').replaceAll('{speed}', item.speed!.toStringAsFixed(3)), style: AppTextStyles.caption.copyWith(fontSize: 10)),
                              ],
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Color _getStatusColor(LocationStatus status) {
    switch (status) {
      case LocationStatus.office: return AppColors.success;
      case LocationStatus.home: return AppColors.info;
      case LocationStatus.moving: return AppColors.primary;
      case LocationStatus.stationary: return AppColors.warning;
      case LocationStatus.offline: return AppColors.error;
      case LocationStatus.unavailable: return AppColors.error;
    }
  }
}
