import { UsersRepository } from './users.repository';
import { AppError } from '../../utils/AppError';
import bcrypt from 'bcryptjs';
import { RoleName } from '@prisma/client';
import { AuditService } from '../audit/audit.service';

export class UsersService {
  private usersRepository = new UsersRepository();

  async createUser(
    data: {
      phoneNumber: string;
      firstName: string;
      lastName: string;
      email?: string;
      password?: string;
      roleName: RoleName;
      managerId?: string;
      department?: string;
      designation?: string;
      primaryLocation?: string;
    },
    creatorId: string,
    _businessId?: string
  ) {
    let cleanPhone = data.phoneNumber.trim().replace(/[^\d+]/g, '');
    if (!cleanPhone.startsWith('+')) {
      cleanPhone = `+91${cleanPhone.replace(/^0+/, '')}`;
    }

    const role = await this.usersRepository.findRoleByName(data.roleName);
    if (!role) {
      throw new AppError('Invalid role name specified.', 400);
    }

    const existingUser = await this.usersRepository.findByPhone(cleanPhone);
    if (existingUser) {
      throw new AppError('An employee with this phone number is already registered.', 400);
    }

    let hashedPassword = undefined;
    if (data.password) {
      hashedPassword = await bcrypt.hash(data.password, 10);
    }

    let managerId = data.managerId;
    if (managerId) {
      const manager = await this.usersRepository.findById(managerId);
      if (!manager || manager.role.name !== RoleName.MANAGER) {
        throw new AppError('Assigned manager must exist and have the MANAGER role.', 400);
      }
    }

    const newUser = await this.usersRepository.createUser({
      phoneNumber: cleanPhone,
      firstName: data.firstName.trim(),
      lastName: data.lastName.trim(),
      email: data.email ? data.email.trim().toLowerCase() : undefined,
      password: hashedPassword,
      roleId: role.id,
      managerId,
      department: data.department,
      designation: data.designation,
      primaryLocation: data.primaryLocation,
    });

    await AuditService.logEvent({
      userId: creatorId,
      action: 'CREATE_USER',
      details: `Created new user ${newUser.id} (${newUser.phoneNumber}) with role ${data.roleName}`,
    });

    return newUser;
  }

  async getUserById(id: string, _businessId?: string) {
    const user = await this.usersRepository.findById(id);
    if (!user) {
      throw new AppError('User not found.', 404);
    }
    return user;
  }

  async getAllUsers(filters: {
    businessId?: string;
    roleName?: RoleName;
    managerId?: string;
    department?: string;
    search?: string;
    limitStr?: string;
    offsetStr?: string;
  }) {
    const limit = filters.limitStr ? parseInt(filters.limitStr, 10) : 20;
    const offset = filters.offsetStr ? parseInt(filters.offsetStr, 10) : 0;

    return this.usersRepository.findAllUsers({
      businessId: filters.businessId,
      roleName: filters.roleName,
      managerId: filters.managerId,
      department: filters.department,
      search: filters.search,
      limit,
      offset,
    });
  }

  async updateUser(
    id: string,
    data: {
      phoneNumber?: string;
      firstName?: string;
      lastName?: string;
      email?: string;
      roleName?: RoleName;
      managerId?: string;
      department?: string;
      designation?: string;
      primaryLocation?: string;
      isActive?: boolean;
    },
    updaterId: string,
    _businessId?: string
  ) {
    const user = await this.usersRepository.findById(id);
    if (!user) {
      throw new AppError('User not found.', 404);
    }

    const updateData: any = {};
    if (data.phoneNumber) {
      let cleanPhone = data.phoneNumber.trim().replace(/[^\d+]/g, '');
      if (!cleanPhone.startsWith('+')) {
        cleanPhone = `+91${cleanPhone.replace(/^0+/, '')}`;
      }
      if (cleanPhone !== user.phoneNumber) {
        const phoneExists = await this.usersRepository.findByPhone(cleanPhone);
        if (phoneExists) {
          throw new AppError('Phone number already in use by another account.', 400);
        }
        updateData.phoneNumber = cleanPhone;
      }
    }

    if (data.email !== undefined) {
      const cleanEmail = data.email ? data.email.trim().toLowerCase() : undefined;
      if (cleanEmail && cleanEmail !== user.email) {
        const emailExists = await this.usersRepository.findByEmail(cleanEmail);
        if (emailExists) {
          throw new AppError('Email address already in use by another account.', 400);
        }
        updateData.email = cleanEmail;
      }
    }

    if (data.firstName) updateData.firstName = data.firstName.trim();
    if (data.lastName) updateData.lastName = data.lastName.trim();
    if (data.department !== undefined) updateData.department = data.department;
    if (data.designation !== undefined) updateData.designation = data.designation;
    if (data.primaryLocation !== undefined) updateData.primaryLocation = data.primaryLocation;
    if (data.isActive !== undefined) updateData.isActive = data.isActive;

    if (data.roleName) {
      const role = await this.usersRepository.findRoleByName(data.roleName);
      if (!role) {
        throw new AppError('Invalid role name specified.', 400);
      }
      updateData.roleId = role.id;
    }

    if (data.managerId !== undefined) {
      if (data.managerId === null || data.managerId === '') {
        updateData.managerId = null;
      } else {
        const manager = await this.usersRepository.findById(data.managerId);
        if (!manager || manager.role.name !== RoleName.MANAGER) {
          throw new AppError('Assigned manager must exist and have the MANAGER role.', 400);
        }
        updateData.managerId = data.managerId;
      }
    }

    const updated = await this.usersRepository.updateUser(id, updateData);

    await AuditService.logEvent({
      userId: updaterId,
      action: 'UPDATE_USER',
      details: `Updated user ${id}`,
    });

    return updated;
  }

  async deleteUser(id: string, deleterId: string, _businessId?: string) {
    const user = await this.usersRepository.findById(id);
    if (!user) {
      throw new AppError('User not found.', 404);
    }

    await this.usersRepository.deleteUser(id);

    await AuditService.logEvent({
      userId: deleterId,
      action: 'REMOVE_EMPLOYEE',
      details: `Removed employee ${id} (${user.phoneNumber})`,
    });

    return { message: 'Employee removed successfully' };
  }

  async restoreUser(id: string, restorerId: string, _businessId?: string) {
    const restored = await this.usersRepository.restoreUser(id);

    await AuditService.logEvent({
      userId: restorerId,
      action: 'RESTORE_EMPLOYEE',
      details: `Restored employee ${id}`,
    });

    return restored;
  }
}
