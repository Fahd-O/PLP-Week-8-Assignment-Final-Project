-- answer.sql
-- Relational schema for a Clinic Booking + Basic EHR system (MySQL / InnoDB)

-- Drop DB if it exists so repeated runs are idempotent (useful for tests)
DROP DATABASE IF EXISTS clinicDB;
CREATE DATABASE clinicDB CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE clinicDB;

-- Patients (basic demographics)
CREATE TABLE Patients (
  patient_id INT AUTO_INCREMENT PRIMARY KEY,
  national_id VARCHAR(50) UNIQUE,            -- optional national identifier
  first_name VARCHAR(100) NOT NULL,
  last_name VARCHAR(100) NOT NULL,
  date_of_birth DATE,
  gender ENUM('M','F','Other') DEFAULT 'Other',
  phone VARCHAR(30),
  email VARCHAR(255) UNIQUE,
  address TEXT,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB;

-- One-to-One example: PatientProfiles (one profile per patient)
CREATE TABLE PatientProfiles (
  profile_id INT AUTO_INCREMENT PRIMARY KEY,
  patient_id INT NOT NULL UNIQUE,            -- enforces 1:1 with Patients
  blood_type VARCHAR(3),
  height_cm DECIMAL(5,2),
  weight_kg DECIMAL(5,2),
  chronic_conditions TEXT,
  emergency_contact_name VARCHAR(150),
  emergency_contact_phone VARCHAR(30),
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (patient_id) REFERENCES Patients(patient_id)
    ON DELETE CASCADE
    ON UPDATE CASCADE
) ENGINE=InnoDB;

-- Doctors
CREATE TABLE Doctors (
  doctor_id INT AUTO_INCREMENT PRIMARY KEY,
  license_number VARCHAR(50) UNIQUE NOT NULL,
  first_name VARCHAR(100) NOT NULL,
  last_name VARCHAR(100) NOT NULL,
  phone VARCHAR(30),
  email VARCHAR(255) UNIQUE,
  bio TEXT,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

-- Clinics (physical locations or departments)
CREATE TABLE Clinics (
  clinic_id INT AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(150) NOT NULL,
  address TEXT,
  phone VARCHAR(30),
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

-- Specialties + Many-to-Many Doctors <-> Specialties
CREATE TABLE Specialties (
  specialty_id INT AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(100) NOT NULL UNIQUE,
  description TEXT
) ENGINE=InnoDB;

CREATE TABLE DoctorSpecialties (
  doctor_id INT NOT NULL,
  specialty_id INT NOT NULL,
  PRIMARY KEY (doctor_id, specialty_id),
  FOREIGN KEY (doctor_id) REFERENCES Doctors(doctor_id)
    ON DELETE CASCADE
    ON UPDATE CASCADE,
  FOREIGN KEY (specialty_id) REFERENCES Specialties(specialty_id)
    ON DELETE CASCADE
    ON UPDATE CASCADE
) ENGINE=InnoDB;

-- Appointments (One-to-Many: Patients -> Appointments; Doctors -> Appointments)
CREATE TABLE Appointments (
  appointment_id INT AUTO_INCREMENT PRIMARY KEY,
  patient_id INT NOT NULL,
  doctor_id INT NOT NULL,
  clinic_id INT,
  scheduled_at DATETIME NOT NULL,
  duration_minutes INT DEFAULT 30,
  status ENUM('scheduled','checked_in','completed','cancelled','no_show') DEFAULT 'scheduled',
  reason TEXT,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  FOREIGN KEY (patient_id) REFERENCES Patients(patient_id)
    ON DELETE CASCADE
    ON UPDATE CASCADE,
  FOREIGN KEY (doctor_id) REFERENCES Doctors(doctor_id)
    ON DELETE SET NULL
    ON UPDATE CASCADE,
  FOREIGN KEY (clinic_id) REFERENCES Clinics(clinic_id)
    ON DELETE SET NULL
    ON UPDATE CASCADE,
  INDEX idx_sched_doc (doctor_id, scheduled_at),
  INDEX idx_sched_pat (patient_id, scheduled_at)
) ENGINE=InnoDB;

-- MedicalRecords: multiple records per patient (One-to-Many)
CREATE TABLE MedicalRecords (
  record_id INT AUTO_INCREMENT PRIMARY KEY,
  patient_id INT NOT NULL,
  recorded_at DATETIME DEFAULT CURRENT_TIMESTAMP,
  recorded_by_doctor_id INT NULL,
  title VARCHAR(200),
  notes TEXT,
  attachments_url TEXT,
  FOREIGN KEY (patient_id) REFERENCES Patients(patient_id)
    ON DELETE CASCADE
    ON UPDATE CASCADE,
  FOREIGN KEY (recorded_by_doctor_id) REFERENCES Doctors(doctor_id)
    ON DELETE SET NULL
    ON UPDATE CASCADE,
  INDEX (patient_id),
  INDEX (recorded_at)
) ENGINE=InnoDB;

-- Medications (catalog)
CREATE TABLE Medications (
  medication_id INT AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(200) NOT NULL,
  ndc_code VARCHAR(100) UNIQUE,    -- optional manufacturer code
  form VARCHAR(100),
  instructions TEXT,
  UNIQUE KEY uq_med_name (name)
) ENGINE=InnoDB;

-- Prescriptions (issued per appointment) -> One-to-Many: Appointment -> Prescriptions
CREATE TABLE Prescriptions (
  prescription_id INT AUTO_INCREMENT PRIMARY KEY,
  appointment_id INT,                 -- nullable: prescriptions could be issued outside appointment
  prescribed_by INT,                  -- doctor_id
  issued_date DATE DEFAULT CURRENT_DATE,
  notes TEXT,
  FOREIGN KEY (appointment_id) REFERENCES Appointments(appointment_id)
    ON DELETE SET NULL
    ON UPDATE CASCADE,
  FOREIGN KEY (prescribed_by) REFERENCES Doctors(doctor_id)
    ON DELETE SET NULL
    ON UPDATE CASCADE,
  INDEX (issued_date)
) ENGINE=InnoDB;

-- Many-to-Many: Prescriptions <-> Medications (with dosage/frequency fields)
CREATE TABLE PrescriptionMedications (
  prescription_id INT NOT NULL,
  medication_id INT NOT NULL,
  dosage VARCHAR(100),          -- e.g., "500 mg"
  frequency VARCHAR(100),       -- e.g., "twice daily"
  duration_days INT,
  notes TEXT,
  PRIMARY KEY (prescription_id, medication_id),
  FOREIGN KEY (prescription_id) REFERENCES Prescriptions(prescription_id)
    ON DELETE CASCADE
    ON UPDATE CASCADE,
  FOREIGN KEY (medication_id) REFERENCES Medications(medication_id)
    ON DELETE RESTRICT
    ON UPDATE CASCADE
) ENGINE=InnoDB;

-- Allergies and Patient-Allergies (Many-to-Many)
CREATE TABLE Allergies (
  allergy_id INT AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(150) NOT NULL UNIQUE,
  description TEXT
) ENGINE=InnoDB;

CREATE TABLE PatientAllergies (
  patient_id INT NOT NULL,
  allergy_id INT NOT NULL,
  reaction VARCHAR(255),
  severity ENUM('mild','moderate','severe') DEFAULT 'moderate',
  PRIMARY KEY (patient_id, allergy_id),
  FOREIGN KEY (patient_id) REFERENCES Patients(patient_id)
    ON DELETE CASCADE
    ON UPDATE CASCADE,
  FOREIGN KEY (allergy_id) REFERENCES Allergies(allergy_id)
    ON DELETE CASCADE
    ON UPDATE CASCADE
) ENGINE=InnoDB;

-- Lab tests catalog and orders/results
CREATE TABLE LabTests (
  lab_test_id INT AUTO_INCREMENT PRIMARY KEY,
  code VARCHAR(100) UNIQUE,
  name VARCHAR(200) NOT NULL,
  description TEXT
) ENGINE=InnoDB;

CREATE TABLE LabOrders (
  lab_order_id INT AUTO_INCREMENT PRIMARY KEY,
  appointment_id INT,
  ordered_by INT,            -- doctor_id
  ordered_at DATETIME DEFAULT CURRENT_TIMESTAMP,
  status ENUM('ordered','in_progress','completed','cancelled') DEFAULT 'ordered',
  notes TEXT,
  FOREIGN KEY (appointment_id) REFERENCES Appointments(appointment_id)
    ON DELETE SET NULL
    ON UPDATE CASCADE,
  FOREIGN KEY (ordered_by) REFERENCES Doctors(doctor_id)
    ON DELETE SET NULL
    ON UPDATE CASCADE
) ENGINE=InnoDB;

CREATE TABLE LabOrderItems (
  lab_order_item_id INT AUTO_INCREMENT PRIMARY KEY,
  lab_order_id INT NOT NULL,
  lab_test_id INT NOT NULL,
  result_text TEXT,
  result_file_url VARCHAR(512),
  result_date DATETIME,
  FOREIGN KEY (lab_order_id) REFERENCES LabOrders(lab_order_id)
    ON DELETE CASCADE
    ON UPDATE CASCADE,
  FOREIGN KEY (lab_test_id) REFERENCES LabTests(lab_test_id)
    ON DELETE RESTRICT
    ON UPDATE CASCADE
) ENGINE=InnoDB;

-- Payments (billing)
CREATE TABLE Payments (
  payment_id INT AUTO_INCREMENT PRIMARY KEY,
  patient_id INT NOT NULL,
  appointment_id INT,
  amount DECIMAL(10,2) NOT NULL,
  method ENUM('cash','card','insurance','transfer','mobile') DEFAULT 'cash',
  status ENUM('pending','paid','failed','refunded') DEFAULT 'pending',
  paid_at DATETIME,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (patient_id) REFERENCES Patients(patient_id)
    ON DELETE CASCADE
    ON UPDATE CASCADE,
  FOREIGN KEY (appointment_id) REFERENCES Appointments(appointment_id)
    ON DELETE SET NULL
    ON UPDATE CASCADE
) ENGINE=InnoDB;

-- Simple indexing for common lookups
CREATE INDEX idx_patient_email ON Patients(email);
CREATE INDEX idx_doctor_email ON Doctors(email);
