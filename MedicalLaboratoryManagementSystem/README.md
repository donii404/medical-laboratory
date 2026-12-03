# Medical Laboratory Management System

## Project description

The Medical Laboratory Management System (MLMS) is an academic Software Engineering project for organizing patient registration and laboratory testing workflows. Its SQL Server database models users and roles, patients, test categories and types, test orders, samples, results, result parameters, and audit history.

**Current phase: Phase 1 — requirements analysis and database design.** This repository contains the requirements and database documentation and three T-SQL scripts. It does not contain a Java application. A Java application, potentially using Spring Boot, is planned for Phase 2.

## Technologies

- Microsoft SQL Server and T-SQL
- SQL Server Management Studio (SSMS) or the `sqlcmd` command-line utility
- Microsoft Word document format (`.docx`) for the academic requirements and design deliverable
- Git for version control

## Main features

- Separate `Users` accounts from `Patients`; optionally link an account to a patient.
- Store the three initial roles in the `Roles` table: `SUPER_ADMIN`, `ADMIN`, and `USER`.
- Maintain laboratory test categories and test types.
- Create patient test orders containing individual order items, with the price preserved at order time.
- Track sample types, sample numbers, collection and receipt dates, collectors, and sample statuses.
- Store result statuses and multiple individually structured parameters for each laboratory result, including units, reference ranges, and abnormal indicators.
- Record important activity in audit logs.
- Provide patient/order and laboratory-result views, patient CRUD procedures, a transactional order-creation procedure, and a result-approval procedure.
- Include five example reports and invented, repeatable sample records.

The project is an academic database design, not a production clinical system. The procedures enforce selected administrative checks; they do not replace application authentication, SQL permission management, or a full authorization layer.

## Database overview

The database is named **`MedicalLaboratoryDB`** and contains these 13 tables:

`Roles`, `Users`, `Patients`, `TestCategories`, `TestTypes`, `TestOrders`, `OrderItems`, `SampleTypes`, `Samples`, `ResultStatuses`, `TestResults`, `ResultParameters`, and `AuditLogs`.

Primary and foreign keys use `UNIQUEIDENTIFIER` values. Named constraints enforce key relationships, unique values, allowed status and priority values, non-negative prices, and valid reference-range bounds. `OrderItems` is the junction table for the many-to-many relationship between `TestOrders` and `TestTypes`. Foreign-key and lookup indexes support common joins and searches.

### Initial roles

| Role | Intended access |
|---|---|
| `SUPER_ADMIN` | Full system oversight, including user and administrator management, role and laboratory configuration, audit review, and access to all operational records. |
| `ADMIN` | Patient, test-catalogue, order, sample, and result operations and operational reporting. Cannot manage Super Admin accounts or critical system-wide security settings. |
| `USER` | View their own profile and linked patient's orders, statuses, and authorized results. Cannot access other patients' records or administrative functions. |

Role names are stored as data in `Roles`, rather than duplicated as a role lookup table throughout the schema. `Users.PatientId` is optional so staff accounts do not have to represent patients.

## Repository structure

```text
MedicalLaboratoryManagementSystem/
├── README.md
├── .gitignore
├── docs/
│   └── Phase1_Name_Surname.docx
└── db/
    ├── 01_schema.sql
    ├── 02_seed.sql
    └── 03_logic.sql
```

The Word document contains sections A1–A6 and B1–B3, including the requirements, exactly three user stories, three use cases, an embedded UML use-case diagram, an embedded Crow's Foot ERD, a data dictionary for `Users`, `Patients`, and `TestOrders`, and a project-specific normalization explanation. Replace the student-name placeholder in the document before submission.

## Prerequisites

- Microsoft SQL Server 2016 SP1 or later. The logic script uses `OPENJSON` and `CREATE OR ALTER`; the database must support compatibility level 130 or later.
- Permission to create the `MedicalLaboratoryDB` database and its tables, views, procedures, indexes, and trigger.
- Either:
  - SQL Server Management Studio (SSMS), connected to the SQL Server instance; or
  - `sqlcmd`, installed and available in the terminal.

## Create and populate the database

Run the three SQL files **in order** from the project directory. The schema script creates the database if it does not exist. It does not drop an existing database or delete its data.

### Option 1: SQL Server Management Studio

1. Connect to the intended SQL Server instance.
2. Open `db/01_schema.sql` and execute it.
3. Open and execute `db/02_seed.sql`.
4. Open and execute `db/03_logic.sql`.
5. Review the report result sets and procedure demonstrations in the Messages/Results panes.

### Option 2: `sqlcmd` on Windows

Open PowerShell in the repository directory. The following example uses Windows integrated authentication and a local SQL Server instance; change `localhost` to the server or instance you are authorized to use:

```powershell
sqlcmd -S localhost -E -b -i .\db\01_schema.sql
sqlcmd -S localhost -E -b -i .\db\02_seed.sql
sqlcmd -S localhost -E -b -i .\db\03_logic.sql
```

`-E` uses the current Windows credentials. `-b` makes `sqlcmd` return a failure exit code for SQL errors. Do not put database passwords in this README, SQL scripts, or Git.

### Script responsibilities

| Script | Purpose |
|---|---|
| `db/01_schema.sql` | Create `MedicalLaboratoryDB` when absent; create the required tables, named constraints, and indexes when missing. Safe to rerun without intentionally dropping or replacing database objects. |
| `db/02_seed.sql` | Insert invented example roles, users, patients, catalogue records, orders, samples, results, parameters, and audit records. Stable IDs and existence checks allow rerunning without duplicating the seed rows. |
| `db/03_logic.sql` | Create two views, patient CRUD procedures, transactional order creation, result approval, and a result-insert audit trigger; execute five reports and procedure examples, including an expected invalid-order failure. |

To deliberately rebuild the database, make and verify a backup first, then have an authorized administrator remove the existing database manually. The supplied schema script will not perform a destructive rebuild.

## Validation status

The three scripts were executed in order, and rerun, on a local SQL Server 2025 Developer instance after confirming the target database did not exist. The final database contained all 13 tables and 16 trusted foreign keys; `DBCC CHECKCONSTRAINTS` reported no violations. The sample reports returned rows, stored procedure examples ran, and the intentionally invalid order was rejected without creating an order.

This validation describes that local environment only. Run the scripts on the SQL Server instance used for assessment or defense and verify the SQL Server version, permissions, and compatibility settings there.

## Data safety and limitations

- Seed records use invented names, contact details, measurements, and example identifiers. No real patient information is included.
- Demonstration password-hash strings are placeholders, not usable login credentials. They do not implement authentication.
- A `CHECK` constraint cannot enforce cross-table authorization. The future application must authenticate accounts, enforce role permissions, scope user queries to their linked patient, and expose only authorized results.
- Do not use this academic database with real patient or production clinical data.

## Phase 2

Java functionality is intentionally not implemented in Phase 1. Phase 2 may add the Java application, authentication and authorization, REST APIs, patient and administrator dashboards, laboratory workflows, and other features after their requirements and security design are reviewed.
