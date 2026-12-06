# Track_me - Enterprise HR Management Platform

Track_me is a comprehensive human resource management system designed for modern enterprises. It streamlines HR operations from employee onboarding to payroll, ensuring compliance and maximizing efficiency.

## 🚀 Key Features

### 👥 Employee Lifecycle Management
- **Onboarding**: Streamlined digital onboarding process with guided checklists.
- **Offboarding**: Systematic and compliant employee separation process.
- **Profile Management**: Centralized repository for employee data, documents, and credentials.
- **Task Management**: Assign and track tasks across roles with visual progress tracking.

### ⏰ Attendance & Leave Management
- **Biometric Integration**: Seamless integration with fingerprint and facial recognition systems.
- **Real-time Attendance**: Track employee presence and absence instantly.
- **Leave Automation**: Automated leave application, approval, and accrual tracking.
- **Geofencing**: Enforce work location policies with GPS-based geofencing.

### 💼 Employee Records
- **Digital Document Vault**: Secure storage for contracts, IDs, and certificates.
- **Education & Experience**: Comprehensive history tracking for skills and career growth.
- **Emergency Contacts**: Quick access to critical contact information.
- **Job History**: Track role changes, promotions, and transfers within the organization.

### 💰 Payroll & Compensation
- **Salary Processing**: Automated salary calculation and disbursement.
- **Tax Compliance**: Built-in tax calculation and regulatory compliance checks.
- **Deductions & Additions**: Flexible management of deductions and bonuses.

### 🏢 Organization Management
- **Multi-level Hierarchy**: Define departments, branches, and teams.
- **Role-Based Access**: Granular permissions ensuring data security.
- **Organizational Charts**: Visual representation of the company structure.

### 📊 Analytics & Reports
- **Dashboard Analytics**: Real-time insights into attendance, payroll, and employee data.
- **Export Functionality**: Generate and export reports in various formats (PDF, Excel).
- **Custom Reporting**: Create tailored reports based on specific business needs.

## 🛠️ Technology Stack

- **Frontend**: React, Redux, Ant Design
- **Backend**: Spring Boot
- **Database**: MySQL
- **Security**: JWT Authentication, Spring Security
- **APIs**: RESTful Architecture

## 📦 Installation & Setup

### Prerequisites
- Java 17 or higher
- MySQL Database
- Node.js 16 or higher

### Backend Setup
1. Clone the repository:
   ```bash
   git clone <repository-url>
   cd Track_me-Backend
   ```
2. Configure database connection in `application.properties`.
3. Build and run:
   ```bash
   ./mvnw spring-boot:run
   ```

### Frontend Setup
1. Navigate to the frontend directory:
   ```bash
   cd Track_me
   ```
2. Install dependencies:
   ```bash
   npm install
   ```
3. Run the application:
   ```bash
   npm run start
   ```

## 🔌 API Endpoints

The application uses standard RESTful endpoints. Key modules include:
- `api/auth/**` - Authentication and user management
- `api/employee/**` - Employee lifecycle operations
- `api/attendance/**` - Attendance and geofencing
- `api/payroll/**` - Salary and compensation
- `api/organization/**` - Organization structure
- `api/report/**` - Analytics and exports

## 🤝 Contributing

Contributions are welcome! Please follow these steps:
1. Fork the repository.
2. Create a feature branch (`git checkout -b feature/AmazingFeature`).
3. Commit your changes (`git commit -m 'Add some AmazingFeature'`).
4. Push to the branch (`git push origin feature/AmazingFeature`).
5. Open a Pull Request.

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.