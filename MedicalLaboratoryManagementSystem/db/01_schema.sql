/*
    Medical Laboratory Management System - Phase 1
    Safe setup: creates the database only when it does not exist. This script
    never drops or overwrites an existing database or its data. To rebuild an
    existing database, back it up and remove it manually before running this
    script. Re-running this script preserves existing tables and rows.
*/

IF DB_ID(N'MedicalLaboratoryDB') IS NULL
BEGIN
    CREATE DATABASE MedicalLaboratoryDB;
END;
GO

USE MedicalLaboratoryDB;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

/* Lookup and identity tables */
IF OBJECT_ID(N'dbo.Roles', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Roles
    (
        RoleId UNIQUEIDENTIFIER NOT NULL
            CONSTRAINT DF_Roles_RoleId DEFAULT NEWSEQUENTIALID(),
        RoleName NVARCHAR(30) NOT NULL,
        Description NVARCHAR(250) NOT NULL,
        IsSystemRole BIT NOT NULL
            CONSTRAINT DF_Roles_IsSystemRole DEFAULT (1),
        CreatedAt DATETIME2(0) NOT NULL
            CONSTRAINT DF_Roles_CreatedAt DEFAULT SYSUTCDATETIME(),
        CONSTRAINT PK_Roles PRIMARY KEY (RoleId),
        CONSTRAINT UQ_Roles_RoleName UNIQUE (RoleName),
        CONSTRAINT CK_Roles_RoleName_NotBlank CHECK (LEN(LTRIM(RTRIM(RoleName))) > 0)
    );
END;
GO

IF OBJECT_ID(N'dbo.Patients', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Patients
    (
        PatientId UNIQUEIDENTIFIER NOT NULL
            CONSTRAINT DF_Patients_PatientId DEFAULT NEWSEQUENTIALID(),
        FirstName NVARCHAR(80) NOT NULL,
        LastName NVARCHAR(80) NOT NULL,
        DateOfBirth DATE NOT NULL,
        Gender NVARCHAR(20) NOT NULL,
        Email NVARCHAR(254) NULL,
        PhoneNumber NVARCHAR(30) NULL,
        Address NVARCHAR(300) NULL,
        MedicalRecordNumber NVARCHAR(30) NOT NULL,
        IsActive BIT NOT NULL
            CONSTRAINT DF_Patients_IsActive DEFAULT (1),
        CreatedAt DATETIME2(0) NOT NULL
            CONSTRAINT DF_Patients_CreatedAt DEFAULT SYSUTCDATETIME(),
        UpdatedAt DATETIME2(0) NOT NULL
            CONSTRAINT DF_Patients_UpdatedAt DEFAULT SYSUTCDATETIME(),
        CONSTRAINT PK_Patients PRIMARY KEY (PatientId),
        CONSTRAINT UQ_Patients_MedicalRecordNumber UNIQUE (MedicalRecordNumber),
        CONSTRAINT CK_Patients_Gender CHECK (Gender IN (N'Female', N'Male', N'Non-binary', N'Other', N'Unknown')),
        CONSTRAINT CK_Patients_FirstName_NotBlank CHECK (LEN(LTRIM(RTRIM(FirstName))) > 0),
        CONSTRAINT CK_Patients_LastName_NotBlank CHECK (LEN(LTRIM(RTRIM(LastName))) > 0)
    );
END;
GO

IF OBJECT_ID(N'dbo.Users', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Users
    (
        UserId UNIQUEIDENTIFIER NOT NULL
            CONSTRAINT DF_Users_UserId DEFAULT NEWSEQUENTIALID(),
        RoleId UNIQUEIDENTIFIER NOT NULL,
        PatientId UNIQUEIDENTIFIER NULL,
        FirstName NVARCHAR(80) NOT NULL,
        LastName NVARCHAR(80) NOT NULL,
        Email NVARCHAR(254) NOT NULL,
        PasswordHash NVARCHAR(255) NOT NULL,
        PhoneNumber NVARCHAR(30) NULL,
        IsActive BIT NOT NULL
            CONSTRAINT DF_Users_IsActive DEFAULT (1),
        IsEmailVerified BIT NOT NULL
            CONSTRAINT DF_Users_IsEmailVerified DEFAULT (0),
        LastLoginAt DATETIME2(0) NULL,
        CreatedAt DATETIME2(0) NOT NULL
            CONSTRAINT DF_Users_CreatedAt DEFAULT SYSUTCDATETIME(),
        UpdatedAt DATETIME2(0) NOT NULL
            CONSTRAINT DF_Users_UpdatedAt DEFAULT SYSUTCDATETIME(),
        CONSTRAINT PK_Users PRIMARY KEY (UserId),
        CONSTRAINT FK_Users_Roles FOREIGN KEY (RoleId) REFERENCES dbo.Roles (RoleId),
        CONSTRAINT FK_Users_Patients FOREIGN KEY (PatientId) REFERENCES dbo.Patients (PatientId),
        CONSTRAINT UQ_Users_Email UNIQUE (Email),
        CONSTRAINT CK_Users_Email_NotBlank CHECK (LEN(LTRIM(RTRIM(Email))) > 0),
        CONSTRAINT CK_Users_PasswordHash_NotBlank CHECK (LEN(LTRIM(RTRIM(PasswordHash))) > 0)
    );
END;
GO

IF OBJECT_ID(N'dbo.TestCategories', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.TestCategories
    (
        CategoryId UNIQUEIDENTIFIER NOT NULL
            CONSTRAINT DF_TestCategories_CategoryId DEFAULT NEWSEQUENTIALID(),
        CategoryName NVARCHAR(100) NOT NULL,
        Description NVARCHAR(500) NULL,
        IsActive BIT NOT NULL
            CONSTRAINT DF_TestCategories_IsActive DEFAULT (1),
        CreatedAt DATETIME2(0) NOT NULL
            CONSTRAINT DF_TestCategories_CreatedAt DEFAULT SYSUTCDATETIME(),
        CONSTRAINT PK_TestCategories PRIMARY KEY (CategoryId),
        CONSTRAINT UQ_TestCategories_CategoryName UNIQUE (CategoryName),
        CONSTRAINT CK_TestCategories_CategoryName_NotBlank CHECK (LEN(LTRIM(RTRIM(CategoryName))) > 0)
    );
END;
GO

IF OBJECT_ID(N'dbo.TestTypes', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.TestTypes
    (
        TestTypeId UNIQUEIDENTIFIER NOT NULL
            CONSTRAINT DF_TestTypes_TestTypeId DEFAULT NEWSEQUENTIALID(),
        CategoryId UNIQUEIDENTIFIER NOT NULL,
        TestCode NVARCHAR(30) NOT NULL,
        TestName NVARCHAR(150) NOT NULL,
        Description NVARCHAR(500) NULL,
        DefaultPrice DECIMAL(10, 2) NOT NULL,
        EstimatedTurnaroundHours INT NOT NULL,
        IsActive BIT NOT NULL
            CONSTRAINT DF_TestTypes_IsActive DEFAULT (1),
        CreatedAt DATETIME2(0) NOT NULL
            CONSTRAINT DF_TestTypes_CreatedAt DEFAULT SYSUTCDATETIME(),
        UpdatedAt DATETIME2(0) NOT NULL
            CONSTRAINT DF_TestTypes_UpdatedAt DEFAULT SYSUTCDATETIME(),
        CONSTRAINT PK_TestTypes PRIMARY KEY (TestTypeId),
        CONSTRAINT FK_TestTypes_TestCategories FOREIGN KEY (CategoryId) REFERENCES dbo.TestCategories (CategoryId),
        CONSTRAINT UQ_TestTypes_TestCode UNIQUE (TestCode),
        CONSTRAINT CK_TestTypes_DefaultPrice_NonNegative CHECK (DefaultPrice >= 0),
        CONSTRAINT CK_TestTypes_TurnaroundHours_Positive CHECK (EstimatedTurnaroundHours > 0),
        CONSTRAINT CK_TestTypes_TestName_NotBlank CHECK (LEN(LTRIM(RTRIM(TestName))) > 0)
    );
END;
GO

/* Orders, order items, and sample tracking */
IF OBJECT_ID(N'dbo.TestOrders', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.TestOrders
    (
        OrderId UNIQUEIDENTIFIER NOT NULL
            CONSTRAINT DF_TestOrders_OrderId DEFAULT NEWSEQUENTIALID(),
        PatientId UNIQUEIDENTIFIER NOT NULL,
        OrderedByUserId UNIQUEIDENTIFIER NOT NULL,
        OrderNumber NVARCHAR(30) NOT NULL,
        OrderDate DATETIME2(0) NOT NULL
            CONSTRAINT DF_TestOrders_OrderDate DEFAULT SYSUTCDATETIME(),
        Priority NVARCHAR(20) NOT NULL
            CONSTRAINT DF_TestOrders_Priority DEFAULT (N'Routine'),
        OrderStatus NVARCHAR(30) NOT NULL
            CONSTRAINT DF_TestOrders_OrderStatus DEFAULT (N'Pending'),
        Notes NVARCHAR(1000) NULL,
        CreatedAt DATETIME2(0) NOT NULL
            CONSTRAINT DF_TestOrders_CreatedAt DEFAULT SYSUTCDATETIME(),
        UpdatedAt DATETIME2(0) NOT NULL
            CONSTRAINT DF_TestOrders_UpdatedAt DEFAULT SYSUTCDATETIME(),
        CONSTRAINT PK_TestOrders PRIMARY KEY (OrderId),
        CONSTRAINT FK_TestOrders_Patients FOREIGN KEY (PatientId) REFERENCES dbo.Patients (PatientId),
        CONSTRAINT FK_TestOrders_Users FOREIGN KEY (OrderedByUserId) REFERENCES dbo.Users (UserId),
        CONSTRAINT UQ_TestOrders_OrderNumber UNIQUE (OrderNumber),
        CONSTRAINT CK_TestOrders_OrderNumber_NotBlank CHECK (LEN(LTRIM(RTRIM(OrderNumber))) > 0),
        CONSTRAINT CK_TestOrders_Priority CHECK (Priority IN (N'Routine', N'Urgent', N'Stat')),
        CONSTRAINT CK_TestOrders_OrderStatus CHECK (OrderStatus IN (N'Pending', N'PartiallyCompleted', N'Completed', N'Cancelled'))
    );
END;
GO

IF OBJECT_ID(N'dbo.OrderItems', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.OrderItems
    (
        OrderItemId UNIQUEIDENTIFIER NOT NULL
            CONSTRAINT DF_OrderItems_OrderItemId DEFAULT NEWSEQUENTIALID(),
        OrderId UNIQUEIDENTIFIER NOT NULL,
        TestTypeId UNIQUEIDENTIFIER NOT NULL,
        PriceAtOrder DECIMAL(10, 2) NOT NULL,
        ItemStatus NVARCHAR(30) NOT NULL
            CONSTRAINT DF_OrderItems_ItemStatus DEFAULT (N'Pending'),
        CreatedAt DATETIME2(0) NOT NULL
            CONSTRAINT DF_OrderItems_CreatedAt DEFAULT SYSUTCDATETIME(),
        UpdatedAt DATETIME2(0) NOT NULL
            CONSTRAINT DF_OrderItems_UpdatedAt DEFAULT SYSUTCDATETIME(),
        CONSTRAINT PK_OrderItems PRIMARY KEY (OrderItemId),
        CONSTRAINT FK_OrderItems_TestOrders FOREIGN KEY (OrderId) REFERENCES dbo.TestOrders (OrderId),
        CONSTRAINT FK_OrderItems_TestTypes FOREIGN KEY (TestTypeId) REFERENCES dbo.TestTypes (TestTypeId),
        CONSTRAINT UQ_OrderItems_Order_TestType UNIQUE (OrderId, TestTypeId),
        CONSTRAINT CK_OrderItems_PriceAtOrder_NonNegative CHECK (PriceAtOrder >= 0),
        CONSTRAINT CK_OrderItems_ItemStatus CHECK (ItemStatus IN (N'Pending', N'Processing', N'Completed', N'Cancelled'))
    );
END;
GO

IF OBJECT_ID(N'dbo.SampleTypes', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.SampleTypes
    (
        SampleTypeId UNIQUEIDENTIFIER NOT NULL
            CONSTRAINT DF_SampleTypes_SampleTypeId DEFAULT NEWSEQUENTIALID(),
        SampleTypeName NVARCHAR(80) NOT NULL,
        Description NVARCHAR(300) NULL,
        IsActive BIT NOT NULL
            CONSTRAINT DF_SampleTypes_IsActive DEFAULT (1),
        CONSTRAINT PK_SampleTypes PRIMARY KEY (SampleTypeId),
        CONSTRAINT UQ_SampleTypes_SampleTypeName UNIQUE (SampleTypeName),
        CONSTRAINT CK_SampleTypes_Name_NotBlank CHECK (LEN(LTRIM(RTRIM(SampleTypeName))) > 0)
    );
END;
GO

IF OBJECT_ID(N'dbo.Samples', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Samples
    (
        SampleId UNIQUEIDENTIFIER NOT NULL
            CONSTRAINT DF_Samples_SampleId DEFAULT NEWSEQUENTIALID(),
        OrderItemId UNIQUEIDENTIFIER NOT NULL,
        SampleTypeId UNIQUEIDENTIFIER NOT NULL,
        SampleNumber NVARCHAR(40) NOT NULL,
        CollectionDate DATETIME2(0) NULL,
        ReceivedDate DATETIME2(0) NULL,
        CollectedByUserId UNIQUEIDENTIFIER NULL,
        SampleStatus NVARCHAR(30) NOT NULL
            CONSTRAINT DF_Samples_SampleStatus DEFAULT (N'PendingCollection'),
        Notes NVARCHAR(500) NULL,
        CreatedAt DATETIME2(0) NOT NULL
            CONSTRAINT DF_Samples_CreatedAt DEFAULT SYSUTCDATETIME(),
        UpdatedAt DATETIME2(0) NOT NULL
            CONSTRAINT DF_Samples_UpdatedAt DEFAULT SYSUTCDATETIME(),
        CONSTRAINT PK_Samples PRIMARY KEY (SampleId),
        CONSTRAINT FK_Samples_OrderItems FOREIGN KEY (OrderItemId) REFERENCES dbo.OrderItems (OrderItemId),
        CONSTRAINT FK_Samples_SampleTypes FOREIGN KEY (SampleTypeId) REFERENCES dbo.SampleTypes (SampleTypeId),
        CONSTRAINT FK_Samples_Users FOREIGN KEY (CollectedByUserId) REFERENCES dbo.Users (UserId),
        CONSTRAINT UQ_Samples_SampleNumber UNIQUE (SampleNumber),
        CONSTRAINT CK_Samples_SampleStatus CHECK (SampleStatus IN (N'PendingCollection', N'Collected', N'Received', N'Rejected')),
        CONSTRAINT CK_Samples_ReceivedAfterCollection CHECK (ReceivedDate IS NULL OR CollectionDate IS NULL OR ReceivedDate >= CollectionDate)
    );
END;
GO

/* Results, parameter measurements, and audit history */
IF OBJECT_ID(N'dbo.ResultStatuses', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.ResultStatuses
    (
        ResultStatusId UNIQUEIDENTIFIER NOT NULL
            CONSTRAINT DF_ResultStatuses_ResultStatusId DEFAULT NEWSEQUENTIALID(),
        StatusName NVARCHAR(30) NOT NULL,
        Description NVARCHAR(250) NULL,
        CONSTRAINT PK_ResultStatuses PRIMARY KEY (ResultStatusId),
        CONSTRAINT UQ_ResultStatuses_StatusName UNIQUE (StatusName),
        CONSTRAINT CK_ResultStatuses_StatusName CHECK (StatusName IN (N'Pending', N'Processing', N'Completed', N'Rejected', N'Approved'))
    );
END;
GO

IF OBJECT_ID(N'dbo.TestResults', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.TestResults
    (
        ResultId UNIQUEIDENTIFIER NOT NULL
            CONSTRAINT DF_TestResults_ResultId DEFAULT NEWSEQUENTIALID(),
        OrderItemId UNIQUEIDENTIFIER NOT NULL,
        ResultStatusId UNIQUEIDENTIFIER NOT NULL,
        PerformedByUserId UNIQUEIDENTIFIER NULL,
        VerifiedByUserId UNIQUEIDENTIFIER NULL,
        ResultDate DATETIME2(0) NULL,
        GeneralNotes NVARCHAR(1000) NULL,
        CreatedAt DATETIME2(0) NOT NULL
            CONSTRAINT DF_TestResults_CreatedAt DEFAULT SYSUTCDATETIME(),
        UpdatedAt DATETIME2(0) NOT NULL
            CONSTRAINT DF_TestResults_UpdatedAt DEFAULT SYSUTCDATETIME(),
        CONSTRAINT PK_TestResults PRIMARY KEY (ResultId),
        CONSTRAINT FK_TestResults_OrderItems FOREIGN KEY (OrderItemId) REFERENCES dbo.OrderItems (OrderItemId),
        CONSTRAINT FK_TestResults_ResultStatuses FOREIGN KEY (ResultStatusId) REFERENCES dbo.ResultStatuses (ResultStatusId),
        CONSTRAINT FK_TestResults_PerformedBy FOREIGN KEY (PerformedByUserId) REFERENCES dbo.Users (UserId),
        CONSTRAINT FK_TestResults_VerifiedBy FOREIGN KEY (VerifiedByUserId) REFERENCES dbo.Users (UserId),
        CONSTRAINT UQ_TestResults_OrderItem UNIQUE (OrderItemId),
        CONSTRAINT CK_TestResults_VerificationRequiresDate CHECK (VerifiedByUserId IS NULL OR ResultDate IS NOT NULL)
    );
END;
GO

IF OBJECT_ID(N'dbo.ResultParameters', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.ResultParameters
    (
        ParameterId UNIQUEIDENTIFIER NOT NULL
            CONSTRAINT DF_ResultParameters_ParameterId DEFAULT NEWSEQUENTIALID(),
        ResultId UNIQUEIDENTIFIER NOT NULL,
        ParameterName NVARCHAR(120) NOT NULL,
        MeasuredValue DECIMAL(18, 6) NOT NULL,
        Unit NVARCHAR(40) NULL,
        ReferenceRangeMin DECIMAL(18, 6) NULL,
        ReferenceRangeMax DECIMAL(18, 6) NULL,
        IsAbnormal BIT NOT NULL
            CONSTRAINT DF_ResultParameters_IsAbnormal DEFAULT (0),
        Notes NVARCHAR(500) NULL,
        CONSTRAINT PK_ResultParameters PRIMARY KEY (ParameterId),
        CONSTRAINT FK_ResultParameters_TestResults FOREIGN KEY (ResultId) REFERENCES dbo.TestResults (ResultId),
        CONSTRAINT CK_ResultParameters_ReferenceRange CHECK (ReferenceRangeMin IS NULL OR ReferenceRangeMax IS NULL OR ReferenceRangeMin <= ReferenceRangeMax),
        CONSTRAINT CK_ResultParameters_ParameterName_NotBlank CHECK (LEN(LTRIM(RTRIM(ParameterName))) > 0)
    );
END;
GO

IF OBJECT_ID(N'dbo.AuditLogs', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.AuditLogs
    (
        AuditLogId UNIQUEIDENTIFIER NOT NULL
            CONSTRAINT DF_AuditLogs_AuditLogId DEFAULT NEWSEQUENTIALID(),
        UserId UNIQUEIDENTIFIER NULL,
        Action NVARCHAR(80) NOT NULL,
        EntityName NVARCHAR(80) NOT NULL,
        EntityId UNIQUEIDENTIFIER NULL,
        Description NVARCHAR(1000) NULL,
        CreatedAt DATETIME2(0) NOT NULL
            CONSTRAINT DF_AuditLogs_CreatedAt DEFAULT SYSUTCDATETIME(),
        CONSTRAINT PK_AuditLogs PRIMARY KEY (AuditLogId),
        CONSTRAINT FK_AuditLogs_Users FOREIGN KEY (UserId) REFERENCES dbo.Users (UserId),
        CONSTRAINT CK_AuditLogs_Action_NotBlank CHECK (LEN(LTRIM(RTRIM(Action))) > 0),
        CONSTRAINT CK_AuditLogs_EntityName_NotBlank CHECK (LEN(LTRIM(RTRIM(EntityName))) > 0)
    );
END;
GO

IF OBJECT_ID(N'dbo.CK_TestOrders_OrderNumber_NotBlank', N'C') IS NULL
BEGIN
    ALTER TABLE dbo.TestOrders WITH CHECK
        ADD CONSTRAINT CK_TestOrders_OrderNumber_NotBlank
        CHECK (LEN(LTRIM(RTRIM(OrderNumber))) > 0);
END;
GO

/* Filtered uniqueness for optional user-to-patient links, plus FK/search indexes */
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.Users') AND name = N'UX_Users_PatientId')
    CREATE UNIQUE INDEX UX_Users_PatientId ON dbo.Users (PatientId) WHERE PatientId IS NOT NULL;
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.Users') AND name = N'IX_Users_RoleId')
    CREATE INDEX IX_Users_RoleId ON dbo.Users (RoleId);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.Patients') AND name = N'IX_Patients_LastName_FirstName')
    CREATE INDEX IX_Patients_LastName_FirstName ON dbo.Patients (LastName, FirstName);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.TestTypes') AND name = N'IX_TestTypes_CategoryId')
    CREATE INDEX IX_TestTypes_CategoryId ON dbo.TestTypes (CategoryId);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.TestOrders') AND name = N'IX_TestOrders_PatientId_OrderDate')
    CREATE INDEX IX_TestOrders_PatientId_OrderDate ON dbo.TestOrders (PatientId, OrderDate DESC);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.TestOrders') AND name = N'IX_TestOrders_OrderedByUserId')
    CREATE INDEX IX_TestOrders_OrderedByUserId ON dbo.TestOrders (OrderedByUserId);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.OrderItems') AND name = N'IX_OrderItems_TestTypeId')
    CREATE INDEX IX_OrderItems_TestTypeId ON dbo.OrderItems (TestTypeId);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.Samples') AND name = N'IX_Samples_OrderItemId')
    CREATE INDEX IX_Samples_OrderItemId ON dbo.Samples (OrderItemId);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.Samples') AND name = N'IX_Samples_SampleTypeId')
    CREATE INDEX IX_Samples_SampleTypeId ON dbo.Samples (SampleTypeId);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.Samples') AND name = N'IX_Samples_CollectedByUserId')
    CREATE INDEX IX_Samples_CollectedByUserId ON dbo.Samples (CollectedByUserId);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.TestResults') AND name = N'IX_TestResults_ResultStatusId')
    CREATE INDEX IX_TestResults_ResultStatusId ON dbo.TestResults (ResultStatusId);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.TestResults') AND name = N'IX_TestResults_PerformedByUserId')
    CREATE INDEX IX_TestResults_PerformedByUserId ON dbo.TestResults (PerformedByUserId);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.TestResults') AND name = N'IX_TestResults_VerifiedByUserId')
    CREATE INDEX IX_TestResults_VerifiedByUserId ON dbo.TestResults (VerifiedByUserId);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.ResultParameters') AND name = N'IX_ResultParameters_ResultId')
    CREATE INDEX IX_ResultParameters_ResultId ON dbo.ResultParameters (ResultId);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.AuditLogs') AND name = N'IX_AuditLogs_UserId_CreatedAt')
    CREATE INDEX IX_AuditLogs_UserId_CreatedAt ON dbo.AuditLogs (UserId, CreatedAt DESC);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.AuditLogs') AND name = N'IX_AuditLogs_EntityName_EntityId')
    CREATE INDEX IX_AuditLogs_EntityName_EntityId ON dbo.AuditLogs (EntityName, EntityId);
GO

PRINT N'MedicalLaboratoryDB schema is present. Existing data was preserved.';
GO
