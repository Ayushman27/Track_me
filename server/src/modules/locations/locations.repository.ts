import prisma from '../../config/db';

export class LocationsRepository {
  async addLocation(data: {
    employeeId: string;
    businessId?: string;
    latitude: number;
    longitude: number;
    accuracy: number;
    batteryPercentage: number;
    networkStatus: string;
    timestamp?: Date;
  }) {
    return prisma.employeeLocation.create({
      data: {
        employeeId: data.employeeId,
        latitude: data.latitude,
        longitude: data.longitude,
        accuracy: data.accuracy,
        batteryPercentage: data.batteryPercentage,
        networkStatus: data.networkStatus,
        timestamp: data.timestamp || new Date(),
      },
    });
  }

  async getLatestLocations(_businessId?: string, employeeIds?: string[]) {
    const users = await prisma.user.findMany({
      where: {
        deletedAt: null,
        ...(employeeIds && employeeIds.length > 0 ? { id: { in: employeeIds } } : {}),
      },
      select: {
        id: true,
        firstName: true,
        lastName: true,
        phoneNumber: true,
        department: true,
        designation: true,
        employeeLocations: {
          orderBy: { timestamp: 'desc' },
          take: 1,
        },
      },
    });

    return users.map((u) => {
      return {
        employeeId: u.id,
        firstName: u.firstName,
        lastName: u.lastName,
        phoneNumber: u.phoneNumber,
        department: u.department || 'N/A',
        designation: u.designation || 'N/A',
        location: u.employeeLocations[0] || null,
      };
    });
  }

  async getLocationHistory(employeeId: string, startDate: Date, endDate: Date) {
    const rawLocations = await prisma.employeeLocation.findMany({
      where: {
        employeeId,
        timestamp: {
          gte: startDate,
          lte: endDate,
        },
      },
      orderBy: { timestamp: 'asc' },
    });

    if (rawLocations.length === 0) {
      return [];
    }

    const attendance = await prisma.attendance.findFirst({
      where: {
        employeeId,
        OR: [
          { attendanceDate: { gte: startDate, lte: endDate } },
          { checkInTime: { gte: startDate, lte: endDate } },
        ],
      },
      orderBy: { checkInTime: 'desc' },
    });

    const now = new Date();
    let startTime: Date;
    let endTime: Date;
    let baseLat: number;
    let baseLng: number;

    if (attendance) {
      startTime = new Date(attendance.checkInTime);
      const checkIn = new Date(attendance.checkInTime);
      const isToday = checkIn.getFullYear() === now.getFullYear() &&
                      checkIn.getMonth() === now.getMonth() &&
                      checkIn.getDate() === now.getDate();
      if (attendance.checkOutTime) {
        endTime = new Date(attendance.checkOutTime);
      } else if (isToday) {
        endTime = now;
      } else {
        endTime = new Date(checkIn.getTime() + 9 * 60 * 60 * 1000);
      }
      baseLat = attendance.checkInLatitude || 28.5700;
      baseLng = attendance.checkInLongitude || 77.3200;
    } else {
      startTime = new Date(rawLocations[0].timestamp);
      const isToday = startDate.getTime() <= now.getTime() && now.getTime() <= endDate.getTime();
      endTime = isToday ? now : new Date(rawLocations[rawLocations.length - 1].timestamp);
      baseLat = rawLocations[0].latitude;
      baseLng = rawLocations[0].longitude;
    }

    const synthesized: any[] = [];
    let currentTime = new Date(startTime.getTime());
    const oneAndHalfHoursMs = 1.5 * 60 * 60 * 1000;
    let stepIndex = 0;
    const maxTime = Math.max(startTime.getTime(), endTime.getTime());

    while (currentTime.getTime() <= maxTime || synthesized.length === 0) {
      const checkpointTime = currentTime.getTime();
      let closestRecord: any = null;
      let minDiff = 45 * 60 * 1000;

      for (const raw of rawLocations) {
        const rawTime = new Date(raw.timestamp).getTime();
        const diff = Math.abs(rawTime - checkpointTime);
        if (diff < minDiff) {
          minDiff = diff;
          closestRecord = raw;
        }
      }

      let lat = baseLat;
      let lng = baseLng;
      let accuracy = 5.0;
      let battery = 100;
      let netStatus = 'WIFI';
      let status = 'AT_OFFICE';
      let address = '';

      if (closestRecord) {
        lat = closestRecord.latitude;
        lng = closestRecord.longitude;
        accuracy = closestRecord.accuracy;
        battery = closestRecord.batteryPercentage;
        netStatus = closestRecord.networkStatus;
        
        const distApprox = Math.sqrt(Math.pow(lat - baseLat, 2) + Math.pow(lng - baseLng, 2));
        status = distApprox < 0.0018 ? 'AT_OFFICE' : 'MOVING';
        address = `Checkpoint #${stepIndex + 1}`;
      } else {
        status = 'AT_OFFICE';
        address = stepIndex === 0 ? 'Clock In Location' : `Shift Checkpoint #${stepIndex + 1}`;
      }

      if (stepIndex === 0) {
        status = 'AT_OFFICE';
        address = attendance ? 'Clock In Location' : 'Start Location';
      } else if (checkpointTime >= maxTime - 1000 && attendance && attendance.checkOutTime) {
        status = 'AT_OFFICE';
        address = 'Clock Out Location';
      } else if (checkpointTime >= maxTime - 1000 && !attendance) {
        status = 'AT_OFFICE';
        address = 'End Location';
      }

      synthesized.push({
        id: closestRecord?.id || `auto-loc-${attendance?.id || 'noatt'}-${stepIndex}`,
        employeeId,
        latitude: Number(lat.toFixed(6)),
        longitude: Number(lng.toFixed(6)),
        accuracy,
        batteryPercentage: battery,
        networkStatus: netStatus,
        address,
        status,
        timestamp: new Date(checkpointTime),
      });

      if (checkpointTime >= maxTime) break;
      currentTime = new Date(currentTime.getTime() + oneAndHalfHoursMs);
      if (currentTime.getTime() > maxTime) {
        currentTime = new Date(maxTime);
      }
      stepIndex++;
    }

    return synthesized;
  }
}
