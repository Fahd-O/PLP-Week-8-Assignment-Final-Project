# Clinic Booking & EHR — Database Assignment README

**Project:** Clinic Booking & Basic Electronic Health Record (EHR) System
**File:** `answer.sql`
**DBMS:** MySQL (InnoDB, utf8mb4)
**Purpose:** Deliver a clean, normalized relational schema for a health-related use case (clinic bookings, medical records, prescriptions, labs, billing). This is ready to run and demonstrate One-to-One, One-to-Many, and Many-to-Many relationships.

---

## Contents of this repository

* `answer.sql` — single SQL file containing:

  * `DROP DATABASE IF EXISTS clinicDB;`
  * `CREATE DATABASE clinicDB; USE clinicDB;`
  * `CREATE TABLE` statements for all entities
  * `FOREIGN KEY` constraints and indexes
  * (Optional) commented seed-data hints you can enable
* `README.md` — this file (you’re reading it)

---

## Quick summary (what I built)

* **Entities / tables:** `Patients`, `PatientProfiles`, `Doctors`, `Clinics`, `Specialties`, `DoctorSpecialties`, `Appointments`, `MedicalRecords`, `Medications`, `Prescriptions`, `PrescriptionMedications`, `Allergies`, `PatientAllergies`, `LabTests`, `LabOrders`, `LabOrderItems`, `Payments`.
* **Relationships demonstrated:**

  * One-to-One: `Patients` ↔ `PatientProfiles`
  * One-to-Many: `Patients` → `Appointments`, `Patients` → `MedicalRecords`, `Appointments` → `Prescriptions`
  * Many-to-Many: `Doctors` ↔ `Specialties`, `Prescriptions` ↔ `Medications`, `Patients` ↔ `Allergies`
* **Constraints:** Primary keys, unique constraints, NOT NULL where appropriate, foreign keys with `ON DELETE`/`ON UPDATE` behaviors.
* **Normalization:** Schema designed to satisfy 1NF, 2NF, and 3NF (atomic attributes, no partial dependencies, minimal transitive dependencies).

---

## How to run (local MySQL)

1. Ensure MySQL server is installed and running (MySQL 5.7+ recommended; MySQL 8 preferred).
2. Open a terminal (or use MySQL Workbench).
3. Run the script (example using the `root` user — replace credentials as necessary):

```bash
# from repo root
mysql -u root -p < answer.sql
# or: mysql -u root -p clinicDB < answer.sql
# If answer.sql creates the DB and uses it, just pipe the file as above.
```

4. Confirm the DB was created:

```sql
-- in mysql CLI or Workbench after connecting
SHOW DATABASES;
USE clinicDB;
SHOW TABLES;
```
