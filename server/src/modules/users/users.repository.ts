import prisma from '../../config/db';
import { RoleName } from '@prisma/client';

export class UsersRepository {
  async findById(id: string) {
    const user = await prisma.user.findFirst({
      where: { id, deletedAt: null },
      include: {
        role: true,
        manager: {
          select: {
            id: true,
            firstName: true,
            lastName: true,
            phoneNumber: true,
          },
        },
        employeeLocations: {
          orderBy: { timestamp: 'desc' },
          take: 1,
        },
      },
    });

    if (!user) return null;

    const latestLocation = user.employeeLocations?.[0];
    const currentLocation = latestLocation 
      ? `${latestLocation.latitude.toFixed(6)}, ${latestLocation.longitude.toFixed(6)}`
      : null;

    return {
      ...user,
      currentLocation,
      employeeLocations: undefined,
    };
  }

  async findByPhone(phoneNumber: string) {
    return prisma.user.findFirst({
      where: { phoneNumber, deletedAt: null },
    });
  }

  async findByEmail(email: string) {
    return prisma.user.findFirst({
      where: { email, deletedAt: null },
    });
  }

  async findRoleByName(name: RoleName) {
    return prisma.role.findUnique({
      where: { name },
    });
  }

  async anonymizeSoftDeletedUser(phoneNumber: string, email?: string) {
    const deletedUsers = await prisma.user.findMany({
      where: {
        deletedAt: { not: null },
        OR: [
          { phoneNumber },
          ...(email ? [{ email }] : []),
        ],
      },
    });

    for (const u of deletedUsers) {
      const ts = Date.now();
      await prisma.user.update({
        where: { id: u.id },
        data: {
          phoneNumber: `${u.phoneNumber}_del_${ts}`,
          email: u.email ? `${u.email}_del_${ts}` : null,
          employeeId: u.employeeId ? `${u.employeeId}_del_${ts}` : null,
        },
      });
    }
  }

  async createUser(data: {
    phoneNumber: string;
    firstName: string;
    lastName: string;
    email?: string;
    password?: string;
    roleId: string;
    managerId?: string;
    department?: string;
    designation?: string;
    primaryLocation?: string;
    employeeId?: string;
  }) {
    if (data.phoneNumber) {
      await this.anonymizeSoftDeletedUser(data.phoneNumber, data.email);
    }

    return prisma.user.create({
      data,
      include: {
        role: true,
        manager: {
          select: {
            id: true,
            firstName: true,
            lastName: true,
          },
        },
      },
    });
  }

  async updateUser(
    id: string,
    data: {
      phoneNumber?: string;
      firstName?: string;
      lastName?: string;
      email?: string;
      roleId?: string;
      managerId?: string;
      department?: string;
      designation?: string;
      primaryLocation?: string;
      isActive?: boolean;
    }
  ) {
    return prisma.user.update({
      where: { id },
      data,
      include: { role: true },
    });
  }

  async deleteUser(id: string) {
    return prisma.user.update({
      where: { id },
      data: {
        isActive: false,
        deletedAt: new Date(),
      },
      include: { role: true },
    });
  }

  async restoreUser(id: string) {
    return prisma.user.update({
      where: { id },
      data: {
        isActive: true,
        deletedAt: null,
      },
      include: { role: true },
    });
  }

  async findAllUsers(filters: {
    businessId?: string;
    roleName?: RoleName;
    managerId?: string;
    department?: string;
    search?: string;
    limit?: number;
    offset?: number;
  }) {
    const userWhere: any = {
      deletedAt: null,
    };
    if (filters.roleName) {
      userWhere.role = { name: filters.roleName };
    }
    if (filters.managerId) {
      userWhere.managerId = filters.managerId;
    }
    if (filters.department) {
      userWhere.department = filters.department;
    }
    if (filters.search) {
      userWhere.OR = [
        { firstName: { contains: filters.search, mode: 'insensitive' } },
        { lastName: { contains: filters.search, mode: 'insensitive' } },
        { email: { contains: filters.search, mode: 'insensitive' } },
        { phoneNumber: { contains: filters.search, mode: 'insensitive' } },
        { employeeId: { contains: filters.search, mode: 'insensitive' } },
      ];
    }

    const [total, userList] = await prisma.$transaction([
      prisma.user.count({ where: userWhere }),
      prisma.user.findMany({
        where: userWhere,
        include: {
          role: true,
          manager: {
            select: {
              id: true,
              firstName: true,
              lastName: true,
            },
          },
          employeeLocations: {
            orderBy: { timestamp: 'desc' },
            take: 1,
          },
        },
        orderBy: { createdAt: 'desc' },
        take: filters.limit,
        skip: filters.offset,
      }),
    ]);

    const users = userList.map(user => {
      const latestLocation = user.employeeLocations?.[0];
      const currentLocation = latestLocation
        ? `${latestLocation.latitude.toFixed(6)}, ${latestLocation.longitude.toFixed(6)}`
        : null;

      return {
        ...user,
        currentLocation,
        employeeLocations: undefined,
      };
    });

    return { total, users };
  }

  async isUserInBusiness(_businessId: string, _userId: string): Promise<boolean> {
    return true;
  }
}
