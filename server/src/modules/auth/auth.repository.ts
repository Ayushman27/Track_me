import prisma from '../../config/db';

export class AuthRepository {
  private sanitizePhone(input: string) {
    const cleaned = input.trim().replace(/[^\d+]/g, '');
    let withoutCc = cleaned;
    let withCc = cleaned;

    if (cleaned.startsWith('+91')) {
      withoutCc = cleaned.substring(3);
    } else if (cleaned.length === 10) {
      withCc = `+91${cleaned}`;
    }

    return { cleaned, withoutCc, withCc };
  }

  async findUserByPhone(phoneNumber: string) {
    const { cleaned, withoutCc, withCc } = this.sanitizePhone(phoneNumber);

    return prisma.user.findFirst({
      where: {
        deletedAt: null,
        OR: [
          { phoneNumber: cleaned },
          { phoneNumber: withCc },
          { phoneNumber: withoutCc },
        ],
      },
      include: { role: true },
    });
  }

  async findUserByIdentifier(identifier: string) {
    const isEmail = identifier.includes('@');
    if (isEmail) {
      const cleanEmail = identifier.trim().toLowerCase();
      return prisma.user.findFirst({
        where: { email: cleanEmail, deletedAt: null },
        include: { role: true },
      });
    }

    const { cleaned, withoutCc, withCc } = this.sanitizePhone(identifier);

    return prisma.user.findFirst({
      where: {
        deletedAt: null,
        OR: [
          { phoneNumber: cleaned },
          { phoneNumber: withCc },
          { phoneNumber: withoutCc },
          { email: identifier.trim() },
        ],
      },
      include: { role: true },
    });
  }

  async createUser(data: {
    phoneNumber: string;
    firstName: string;
    lastName: string;
    email?: string;
    password?: string;
    roleId: string;
  }) {
    return prisma.user.create({
      data,
      include: { role: true },
    });
  }

  async createAdminWithCompany(userData: any, companyId: string, companyName: string) {
    return prisma.$transaction(async (tx) => {
      const newUser = await tx.user.create({ data: userData });
      const newCompany = await tx.company.create({
        data: {
          id: companyId,
          name: companyName,
          adminId: newUser.id,
        },
      });
      return tx.user.update({
        where: { id: newUser.id },
        data: { companyId: newCompany.id },
        include: { role: true },
      });
    });
  }

  async findRoleByName(name: string) {
    return prisma.role.findFirst({
      where: { name: name as any },
    });
  }

  async saveOtp(phoneNumber: string, code: string, expiresAt: Date) {
    await prisma.otpVerification.deleteMany({
      where: { phoneNumber },
    });

    return prisma.otpVerification.create({
      data: {
        phoneNumber,
        code,
        expiresAt,
      },
    });
  }

  async findLatestOtp(phoneNumber: string) {
    return prisma.otpVerification.findFirst({
      where: { phoneNumber, isVerified: false },
      orderBy: { createdAt: 'desc' },
    });
  }

  async markOtpVerified(otpId: string) {
    return prisma.otpVerification.update({
      where: { id: otpId },
      data: { isVerified: true },
    });
  }

  async createDeviceSession(data: {
    userId: string;
    refreshToken: string;
    deviceToken?: string;
    deviceInfo?: string;
  }) {
    return prisma.deviceSession.create({
      data: {
        userId: data.userId,
        refreshToken: data.refreshToken,
        deviceToken: data.deviceToken,
        deviceInfo: data.deviceInfo,
      },
    });
  }

  async findSessionByRefreshToken(refreshToken: string) {
    return prisma.deviceSession.findUnique({
      where: { refreshToken },
      include: {
        user: {
          include: { role: true },
        },
      },
    });
  }

  async revokeSession(refreshToken: string) {
    return prisma.deviceSession.update({
      where: { refreshToken },
      data: { isActive: false },
    });
  }

  // ── Login OTP Methods ──

  async findRecentLoginOtp(employeeId: string, withinSeconds: number = 60) {
    const since = new Date(Date.now() - withinSeconds * 1000);
    return prisma.loginOtp.findFirst({
      where: {
        employeeId,
        createdAt: { gte: since },
      },
      orderBy: { createdAt: 'desc' },
    });
  }

  async saveLoginOtp(data: {
    employeeId: string;
    hashedOtp: string;
    expiresAt: Date;
    purpose?: string;
  }) {
    return prisma.loginOtp.create({
      data: {
        employeeId: data.employeeId,
        hashedOtp: data.hashedOtp,
        expiresAt: data.expiresAt,
        purpose: data.purpose || 'LOGIN',
      },
    });
  }

  async findLatestLoginOtp(employeeId: string) {
    return prisma.loginOtp.findFirst({
      where: {
        employeeId,
        used: false,
        purpose: 'LOGIN',
      },
      orderBy: { createdAt: 'desc' },
    });
  }

  async incrementOtpAttempts(id: string) {
    return prisma.loginOtp.update({
      where: { id },
      data: { attempts: { increment: 1 } },
    });
  }

  async markLoginOtpUsed(id: string) {
    return prisma.loginOtp.update({
      where: { id },
      data: { used: true },
    });
  }
}
