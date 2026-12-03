# Medical Laboratory Management System

A SQL Server database and requirements-design project for organizing a medical laboratory's patients, test catalogue, orders, samples, results, and audit history. **Phase 1** covers requirements, relational design, documentation, and T-SQL only; the Java application is planned for Phase 2.

## Technologies and features

- Microsoft SQL Server and T-SQL; GUID primary keys and a normalized relational schema.
- Patient and role-based user records, test categories and types, orders and order items, sample tracking, result parameters, and audit logs.
- Two reporting views, patient CRUD procedures, transactional order creation, result approval, five reports, and invented repeatable demonstration data.
- Word documentation with requirements, user stories, use cases, UML use-case diagram, Crow's Foot ERD, data dictionary, and normalization example.

## Database overview

The 13 tables are `Roles`, `Users`, `Patients`, `TestCategories`, `TestTypes`, `TestOrders`, `OrderItems`, `SampleTypes`, `Samples`, `ResultStatuses`, `TestResults`, `ResultParameters`, and `AuditLogs`. `OrderItems` resolves the many-to-many relationship between orders and test types. Foreign keys, unique/check/default constraints, and indexes protect core data integrity.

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

## Requirements and running the scripts

Use SQL Server 2016 SP1 or later and SQL Server Management Studio (SSMS) or `sqlcmd`. Open a connection to a SQL Server instance, then run each script in order:

1. `db/01_schema.sql` — creates `MedicalLaboratoryDB` if it does not exist and adds missing schema objects.
2. `db/02_seed.sql` — inserts invented sample records; stable IDs and existence checks make it repeatable.
3. `db/03_logic.sql` — creates views, procedures, and an audit trigger, runs five report queries, and demonstrates the procedures.

The schema script **does not drop or overwrite an existing database**. To rebuild an existing database, back it up and remove it manually before running the schema script. All three scripts have been executed in order on a local SQL Server 2025 Developer instance after confirming the target database was absent. Re-run them on the SQL Server instance used for the defense; the scripts cannot guarantee compatibility with an untested server configuration.

## Initial roles

- **SUPER_ADMIN** — full system oversight, configuration, account administration, and audit review.
- **ADMIN** — patient, catalogue, order, sample, and result operations and operational reporting; cannot manage Super Admin accounts or critical security settings.
- **USER** — may view their own profile and linked patient orders, statuses, and authorized results; must not access another patient's records or administrative functions.

`Users` and `Patients` are separate entities; a user may optionally link to one patient. The database procedures enforce selected administrative checks, while complete authentication, patient-scoped result access, and application authorization require the future application layer.

## Project phases

Phase 1 does not include Java, authentication endpoints, or a user interface. Java (and potentially Spring Boot) is planned for Phase 2.
