import React, { useEffect, useRef, useState } from 'react';
import { useQuery, useMutation } from '@tanstack/react-query';
import L from 'leaflet';
import { 
  Navigation, 
  RotateCcw,
  Loader2,
  Calendar,
  Layers
} from 'lucide-react';
import { format, parseISO } from 'date-fns';
import { toast } from 'react-hot-toast';
import { locationsApi } from '../api/locationsApi';
import type { HistoryLocationLog } from '../api/locationsApi';
import { employeesApi } from '../../employees/api/employeesApi';

// Override default marker behaviors
delete (L.Icon.Default.prototype as any)._getIconUrl;
L.Icon.Default.mergeOptions({
  iconRetinaUrl: 'https://unpkg.com/leaflet@1.9.4/dist/images/marker-icon-2x.png',
  iconUrl: 'https://unpkg.com/leaflet@1.9.4/dist/images/marker-icon.png',
  shadowUrl: 'https://unpkg.com/leaflet@1.9.4/dist/images/marker-shadow.png',
});

export const LocationTrackingPage: React.FC = () => {
  const mapContainerRef = useRef<HTMLDivElement>(null);
  const mapRef = useRef<L.Map | null>(null);
  const activeMarkersGroupRef = useRef<L.LayerGroup | null>(null);
  const historyGroupRef = useRef<L.LayerGroup | null>(null);

  // States
  const [selectedEmployeeId, setSelectedEmployeeId] = useState<string>('');
  const [historyDate, setHistoryDate] = useState<string>(format(new Date(), 'yyyy-MM-dd'));
  const [showHistory, setShowHistory] = useState<boolean>(false);

  // Queries
  // 1. Fetch active employees' current locations
  const { data: activeLocations = [], isLoading: isCurrentLocationsLoading, refetch: refetchCurrent } = useQuery({
    queryKey: ['activeLocations'],
    queryFn: locationsApi.getCurrentLocations,
    refetchInterval: 15000, // Auto refresh every 15 seconds
  });

  // 2. Fetch staff list for route history dropdown
  const { data: staffList = [] } = useQuery({
    queryKey: ['staffListLookupLocation'],
    queryFn: async () => {
      const res = await employeesApi.getEmployees({ limit: 150 });
      return res.users || [];
    },
  });

  // 3. Mutation for fetching route history
  const historyMutation = useMutation({
    mutationFn: async () => {
      if (!selectedEmployeeId) return [];
      
      const start = new Date(historyDate);
      start.setHours(0, 0, 0, 0);
      const end = new Date(historyDate);
      end.setHours(23, 59, 59, 999);

      return locationsApi.getLocationHistory(
        selectedEmployeeId, 
        start.toISOString(), 
        end.toISOString()
      );
    },
    onSuccess: (historyPoints) => {
      drawHistoryRoute(historyPoints);
    },
    onError: (err: any) => {
      toast.error(err.message || 'Failed to fetch history route');
    },
  });

  // Initialize Map
  useEffect(() => {
    if (!mapContainerRef.current || mapRef.current) return;

    // Centered on Noida/Delhi (Humantech Solutions HQ area)
    const map = L.map(mapContainerRef.current, {
      center: [28.5700, 77.3200],
      zoom: 12,
      zoomControl: false,
    });

    // Add beautiful dark map tiles matching our premium theme
    L.tileLayer('https://{s}.basemaps.cartocdn.com/dark_all/{z}/{x}/{y}{r}.png', {
      attribution: '&copy; <a href="https://www.openstreetmap.org/copyright">OpenStreetMap</a> contributors &copy; <a href="https://carto.com/attributions">CARTO</a>',
      subdomains: 'abcd',
      maxZoom: 20
    }).addTo(map);

    // Zoom control at bottom right
    L.control.zoom({ position: 'bottomright' }).addTo(map);

    activeMarkersGroupRef.current = L.layerGroup().addTo(map);
    historyGroupRef.current = L.layerGroup().addTo(map);
    mapRef.current = map;

    // Trigger cleanup on unmount
    return () => {
      if (mapRef.current) {
        mapRef.current.remove();
        mapRef.current = null;
      }
    };
  }, []);

  // Update current location markers on map
  useEffect(() => {
    const map = mapRef.current;
    const markersGroup = activeMarkersGroupRef.current;
    if (!map || !markersGroup) return;

    markersGroup.clearLayers();

    // Only draw current markers if we are not actively focusing on historical routes
    if (showHistory) return;

    const validLocations = activeLocations.filter(loc => loc.location !== null);
    const boundsPoints: L.LatLngExpression[] = [];

    validLocations.forEach((emp) => {
      const loc = emp.location!;
      const pos: L.LatLngExpression = [loc.latitude, loc.longitude];
      boundsPoints.push(pos);

      // Create a gorgeous custom HTML marker representing the employee with avatar and initials
      const initials = `${emp.firstName[0] || ''}${emp.lastName[0] || ''}`;
      const markerHtml = `
        <div class="relative group">
          <div class="w-10 h-10 rounded-full bg-brand-500 border-2 border-slate-100 flex items-center justify-center text-white font-bold text-xs shadow-lg shadow-brand-500/30 animate-pulse-slow">
            ${initials}
          </div>
          <div class="absolute -bottom-5 left-1/2 -translate-x-1/2 bg-slate-900 border border-slate-800 text-[9px] font-semibold text-slate-200 px-1.5 py-0.5 rounded shadow whitespace-nowrap">
            ${emp.firstName}
          </div>
        </div>
      `;

      const customIcon = L.divIcon({
        className: 'custom-div-marker-icon',
        html: markerHtml,
        iconSize: [40, 40],
        iconAnchor: [20, 20],
      });

      const popupContent = `
        <div class="p-3 bg-slate-950 text-slate-100 rounded-xl space-y-2.5 font-sans min-w-[200px]">
          <div class="border-b border-slate-800 pb-1.5">
            <h4 class="text-sm font-bold text-slate-100">${emp.firstName} ${emp.lastName}</h4>
            <span class="text-[10px] text-slate-400 font-mono">${emp.designation} (${emp.department})</span>
          </div>
          <div class="space-y-1.5 text-xs text-slate-350">
            <div class="flex items-center gap-1.5"><span class="text-slate-555">Phone:</span> ${emp.phoneNumber}</div>
            <div class="flex items-center gap-1.5"><span class="text-slate-555">Battery:</span> ${loc.batteryPercentage}%</div>
            <div class="flex items-center gap-1.5"><span class="text-slate-555">Network:</span> ${loc.networkStatus}</div>
            <div class="flex items-center gap-1.5"><span class="text-slate-555">Accuracy:</span> ${loc.accuracy.toFixed(1)}m</div>
            <div class="flex items-center gap-1.5"><span class="text-slate-555">Updated:</span> ${format(parseISO(loc.timestamp), 'hh:mm:ss a')}</div>
          </div>
        </div>
      `;

      L.marker(pos, { icon: customIcon })
        .bindPopup(popupContent, { className: 'leaflet-custom-popup-box' })
        .addTo(markersGroup);
    });

    // Auto-fit to bounds if multiple locations exist
    if (boundsPoints.length > 0) {
      map.fitBounds(L.latLngBounds(boundsPoints), { padding: [50, 50], maxZoom: 14 });
    }
  }, [activeLocations, showHistory]);

  // Draw History Route Polyline
  const drawHistoryRoute = (points: HistoryLocationLog[]) => {
    const map = mapRef.current;
    const historyGroup = historyGroupRef.current;
    if (!map || !historyGroup) return;

    historyGroup.clearLayers();

    if (points.length === 0) {
      toast.error('No tracking logs recorded for this employee on the selected date.');
      return;
    }

    const latlngs: L.LatLngExpression[] = points.map(p => [p.latitude, p.longitude]);

    // 1. Draw Polyline
    L.polyline(latlngs, {
      color: '#6366f1', // Indigo route line
      weight: 4,
      opacity: 0.8,
      dashArray: '5, 10',
    }).addTo(historyGroup);

    // 2. Add checkpoint markers along the route
    points.forEach((checkpoint, index) => {
      const isStart = index === 0;
      const isEnd = index === points.length - 1;

      // Color coding start/end
      const pinColor = isStart ? 'bg-emerald-500' : (isEnd ? 'bg-red-500' : 'bg-indigo-500');
      const pointInitial = isStart ? 'S' : (isEnd ? 'E' : `${index + 1}`);

      const markerHtml = `
        <div class="w-6 h-6 rounded-full ${pinColor} border border-white flex items-center justify-center text-[10px] font-bold text-white shadow-md">
          ${pointInitial}
        </div>
      `;

      const customIcon = L.divIcon({
        className: 'custom-history-marker',
        html: markerHtml,
        iconSize: [24, 24],
        iconAnchor: [12, 12],
      });

      const popupContent = `
        <div class="p-2 bg-slate-950 text-slate-100 rounded-lg space-y-1 text-xs">
          <div class="font-bold border-b border-slate-800 pb-1 mb-1">
            Checkpoint #${index + 1}
          </div>
          <div>Location: ${checkpoint.latitude}, ${checkpoint.longitude}</div>
          <div>Status: <span class="font-semibold text-brand-400">${checkpoint.status}</span></div>
          <div>Battery: ${checkpoint.batteryPercentage}%</div>
          <div>Network: ${checkpoint.networkStatus}</div>
          <div>Time: ${format(parseISO(checkpoint.timestamp), 'hh:mm a')}</div>
        </div>
      `;

      L.marker([checkpoint.latitude, checkpoint.longitude], { icon: customIcon })
        .bindPopup(popupContent)
        .addTo(historyGroup);
    });

    // Fit bounds to polyline
    map.fitBounds(L.latLngBounds(latlngs), { padding: [60, 60] });
  };

  const handleFetchHistory = (e: React.FormEvent) => {
    e.preventDefault();
    if (!selectedEmployeeId) {
      toast.error('Please select an employee');
      return;
    }
    setShowHistory(true);
    
    // Clear active layers
    if (activeMarkersGroupRef.current) activeMarkersGroupRef.current.clearLayers();
    
    historyMutation.mutate();
  };

  const handleResetMap = () => {
    setShowHistory(false);
    setSelectedEmployeeId('');
    if (historyGroupRef.current) historyGroupRef.current.clearLayers();
    refetchCurrent();
  };

  return (
    <div className="space-y-6">
      {/* Title */}
      <div>
        <h1 className="text-2xl font-bold text-slate-100 tracking-tight m-0">Live Location Tracking</h1>
        <p className="text-xs text-slate-400 font-medium mt-1">
          Monitor current field agent locations and trace historical path polylines.
        </p>
      </div>

      <div className="grid grid-cols-1 lg:grid-cols-4 gap-6 items-start h-[70vh]">
        {/* Left column sidebar filters */}
        <div className="lg:col-span-1 glass-panel p-5 rounded-2xl border border-slate-800 bg-slate-900/10 flex flex-col gap-5 h-full">
          <h3 className="text-xs font-bold text-slate-400 uppercase tracking-wider flex items-center gap-1.5 border-b border-slate-800 pb-3">
            <Layers className="w-4 h-4 text-slate-500" />
            <span>Tracking Console</span>
          </h3>

          {/* Mode indicators */}
          <div className="space-y-2">
            <div className={`p-3 rounded-xl border flex items-center justify-between transition-all ${
              !showHistory 
                ? 'bg-emerald-500/10 border-emerald-500/30 text-emerald-400 font-semibold' 
                : 'bg-slate-950/40 border-slate-800/80 text-slate-500'
            }`}>
              <span className="text-xs">Live Monitoring</span>
              <span className={`w-2 h-2 rounded-full ${!showHistory ? 'bg-emerald-500 animate-ping' : 'bg-slate-700'}`} />
            </div>

            <div className={`p-3 rounded-xl border flex items-center justify-between transition-all ${
              showHistory 
                ? 'bg-indigo-500/10 border-indigo-500/30 text-indigo-400 font-semibold' 
                : 'bg-slate-950/40 border-slate-800/80 text-slate-500'
            }`}>
              <span className="text-xs">History Trace</span>
              <span className={`w-2 h-2 rounded-full ${showHistory ? 'bg-indigo-500' : 'bg-slate-700'}`} />
            </div>
          </div>

          {/* History form */}
          <form onSubmit={handleFetchHistory} className="space-y-4 pt-3 border-t border-slate-800/80 mt-auto">
            <div className="flex flex-col gap-1.5">
              <label className="text-xs font-semibold text-slate-400">Target Employee</label>
              <select
                value={selectedEmployeeId}
                onChange={(e) => setSelectedEmployeeId(e.target.value)}
                className="input-field"
              >
                <option value="">-- Choose Agent --</option>
                {staffList.map((emp) => (
                  <option key={emp.id} value={emp.id}>{emp.firstName} {emp.lastName}</option>
                ))}
              </select>
            </div>

            <div className="flex flex-col gap-1.5">
              <label className="text-xs font-semibold text-slate-400 flex items-center gap-1">
                <Calendar className="w-3.5 h-3.5" />
                <span>Select Date</span>
              </label>
              <input
                type="date"
                value={historyDate}
                onChange={(e) => setHistoryDate(e.target.value)}
                className="input-field"
              />
            </div>

            <button
              type="submit"
              disabled={historyMutation.isPending}
              className="btn-primary w-full flex items-center justify-center gap-1.5"
            >
              {historyMutation.isPending ? <Loader2 className="w-4 h-4 animate-spin" /> : <Navigation className="w-4 h-4" />}
              <span>Trace Route</span>
            </button>

            {showHistory && (
              <button
                type="button"
                onClick={handleResetMap}
                className="btn-secondary w-full flex items-center justify-center gap-1.5"
              >
                <RotateCcw className="w-4 h-4" />
                <span>Clear & Live Map</span>
              </button>
            )}
          </form>
        </div>

        {/* Right column map viewport */}
        <div className="lg:col-span-3 h-full relative rounded-2xl overflow-hidden border border-slate-800 bg-slate-950 shadow-2xl">
          {/* Overlay loading states */}
          {isCurrentLocationsLoading && (
            <div className="absolute inset-0 bg-slate-950/80 z-20 flex flex-col items-center justify-center gap-2">
              <Loader2 className="w-8 h-8 animate-spin text-brand-500" />
              <span className="text-xs text-slate-400 font-semibold">Initializing live positioning...</span>
            </div>
          )}

          {/* Map canvas container */}
          <div ref={mapContainerRef} className="w-full h-full" style={{ minHeight: '400px' }} />

          {/* Quick Stats Overlay (Shows total tracked) */}
          <div className="absolute top-4 left-4 bg-slate-900/90 backdrop-blur-md border border-slate-800 p-3.5 rounded-xl shadow-2xl z-[1000] text-left pointer-events-none space-y-1.5">
            <div className="text-[10px] font-bold text-slate-500 uppercase tracking-wider">Operational Summary</div>
            <div className="text-xs font-semibold text-slate-200">
              Active Transmitting Devices: <span className="text-emerald-400 font-bold">{activeLocations.filter(l => l.location !== null).length}</span>
            </div>
          </div>
        </div>
      </div>
    </div>
  );
};
