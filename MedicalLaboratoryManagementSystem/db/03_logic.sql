/*
    Views, stored procedures, reports, and executable examples.
    Requires SQL Server 2016 SP1 or later (CREATE OR ALTER and OPENJSON).
*/
USE MedicalLaboratoryDB;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

/* A.1: Patient, order, and requested-test summary for authorized reporting */
CREATE OR ALTER VIEW dbo.vw_PatientTestOrders
AS
    SELECT
        p.PatientId,
        p.MedicalRecordNumber,
        p.FirstName AS PatientFirstName,
        p.LastName AS PatientLastName,
        o.OrderId,
        o.OrderNumber,
        o.OrderDate,
        o.Priority,
        o.OrderStatus,
        tt.TestTypeId,
        tt.TestCode,
        tt.TestName,
        oi.OrderItemId,
        oi.PriceAtOrder,
        oi.ItemStatus
    FROM dbo.Patients AS p
    INNER JOIN dbo.TestOrders AS o ON o.PatientId = p.PatientId
    INNER JOIN dbo.OrderItems AS oi ON oi.OrderId = o.OrderId
    INNER JOIN dbo.TestTypes AS tt ON tt.TestTypeId = oi.TestTypeId;
GO

/* A.2: Result and individual measurement detail, including results with no parameters */
CREATE OR ALTER VIEW dbo.vw_LaboratoryResults
AS
    SELECT
        p.PatientId,
        p.MedicalRecordNumber,
        p.FirstName AS PatientFirstName,
        p.LastName AS PatientLastName,
        o.OrderId,
        o.OrderNumber,
        oi.OrderItemId,
        tt.TestCode,
        tt.TestName,
        tr.ResultId,
        rs.StatusName AS ResultStatus,
        tr.ResultDate,
        tr.GeneralNotes,
        performer.UserId AS PerformedByUserId,
        verifier.UserId AS VerifiedByUserId,
        rp.ParameterId,
        rp.ParameterName,
        rp.MeasuredValue,
        rp.Unit,
        rp.ReferenceRangeMin,
        rp.ReferenceRangeMax,
        rp.IsAbnormal,
        rp.Notes AS ParameterNotes
    FROM dbo.TestResults AS tr
    INNER JOIN dbo.OrderItems AS oi ON oi.OrderItemId = tr.OrderItemId
    INNER JOIN dbo.TestOrders AS o ON o.OrderId = oi.OrderId
    INNER JOIN dbo.Patients AS p ON p.PatientId = o.PatientId
    INNER JOIN dbo.TestTypes AS tt ON tt.TestTypeId = oi.TestTypeId
    INNER JOIN dbo.ResultStatuses AS rs ON rs.ResultStatusId = tr.ResultStatusId
    LEFT JOIN dbo.Users AS performer ON performer.UserId = tr.PerformedByUserId
    LEFT JOIN dbo.Users AS verifier ON verifier.UserId = tr.VerifiedByUserId
    LEFT JOIN dbo.ResultParameters AS rp ON rp.ResultId = tr.ResultId;
GO

/* B.1: Patient CRUD - creation is restricted to active administrators */
CREATE OR ALTER PROCEDURE dbo.sp_CreatePatient
    @FirstName NVARCHAR(80),
    @LastName NVARCHAR(80),
    @DateOfBirth DATE,
    @Gender NVARCHAR(20),
    @MedicalRecordNumber NVARCHAR(30),
    @Email NVARCHAR(254) = NULL,
    @PhoneNumber NVARCHAR(30) = NULL,
    @Address NVARCHAR(300) = NULL,
    @PerformedByUserId UNIQUEIDENTIFIER,
    @PatientId UNIQUEIDENTIFIER OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRANSACTION;

        IF NOT EXISTS
        (
            SELECT 1
            FROM dbo.Users u
            INNER JOIN dbo.Roles r ON r.RoleId = u.RoleId
            WHERE u.UserId = @PerformedByUserId
              AND u.IsActive = 1
              AND r.RoleName IN (N'SUPER_ADMIN', N'ADMIN')
        )
            THROW 51001, N'An active administrator is required to create a patient.', 1;

        SET @PatientId = NEWID();
        INSERT dbo.Patients
            (PatientId, FirstName, LastName, DateOfBirth, Gender, Email, PhoneNumber, Address, MedicalRecordNumber)
        VALUES
            (@PatientId, @FirstName, @LastName, @DateOfBirth, @Gender, @Email, @PhoneNumber, @Address, @MedicalRecordNumber);

        INSERT dbo.AuditLogs (UserId, Action, EntityName, EntityId, Description)
        VALUES (@PerformedByUserId, N'CREATE', N'Patient', @PatientId, N'Patient created through sp_CreatePatient.');

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0
            ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_GetPatientById
    @PatientId UNIQUEIDENTIFIER,
    @RequestedByUserId UNIQUEIDENTIFIER
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS
    (
        SELECT 1
        FROM dbo.Users requester
        INNER JOIN dbo.Patients p ON p.PatientId = @PatientId
        LEFT JOIN dbo.Roles r ON r.RoleId = requester.RoleId
        WHERE requester.UserId = @RequestedByUserId
          AND requester.IsActive = 1
          AND
          (
              r.RoleName IN (N'SUPER_ADMIN', N'ADMIN')
              OR requester.PatientId = p.PatientId
          )
    )
        THROW 51002, N'Patient not found or the requesting account is not authorized.', 1;

    SELECT PatientId, FirstName, LastName, DateOfBirth, Gender, Email, PhoneNumber,
           Address, MedicalRecordNumber, IsActive, CreatedAt, UpdatedAt
    FROM dbo.Patients
    WHERE PatientId = @PatientId;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_UpdatePatient
    @PatientId UNIQUEIDENTIFIER,
    @FirstName NVARCHAR(80),
    @LastName NVARCHAR(80),
    @DateOfBirth DATE,
    @Gender NVARCHAR(20),
    @MedicalRecordNumber NVARCHAR(30),
    @Email NVARCHAR(254) = NULL,
    @PhoneNumber NVARCHAR(30) = NULL,
    @Address NVARCHAR(300) = NULL,
    @PerformedByUserId UNIQUEIDENTIFIER
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRANSACTION;

        IF NOT EXISTS
        (
            SELECT 1
            FROM dbo.Users u
            INNER JOIN dbo.Roles r ON r.RoleId = u.RoleId
            WHERE u.UserId = @PerformedByUserId
              AND u.IsActive = 1
              AND r.RoleName IN (N'SUPER_ADMIN', N'ADMIN')
        )
            THROW 51003, N'An active administrator is required to update a patient.', 1;

        UPDATE dbo.Patients
        SET FirstName = @FirstName,
            LastName = @LastName,
            DateOfBirth = @DateOfBirth,
            Gender = @Gender,
            MedicalRecordNumber = @MedicalRecordNumber,
            Email = @Email,
            PhoneNumber = @PhoneNumber,
            Address = @Address,
            UpdatedAt = SYSUTCDATETIME()
        WHERE PatientId = @PatientId;

        IF @@ROWCOUNT = 0
            THROW 51004, N'Patient does not exist.', 1;

        INSERT dbo.AuditLogs (UserId, Action, EntityName, EntityId, Description)
        VALUES (@PerformedByUserId, N'UPDATE', N'Patient', @PatientId, N'Patient updated through sp_UpdatePatient.');

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0
            ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_DeactivatePatient
    @PatientId UNIQUEIDENTIFIER,
    @PerformedByUserId UNIQUEIDENTIFIER
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRANSACTION;

        IF NOT EXISTS
        (
            SELECT 1
            FROM dbo.Users u
            INNER JOIN dbo.Roles r ON r.RoleId = u.RoleId
            WHERE u.UserId = @PerformedByUserId
              AND u.IsActive = 1
              AND r.RoleName IN (N'SUPER_ADMIN', N'ADMIN')
        )
            THROW 51005, N'An active administrator is required to deactivate a patient.', 1;

        UPDATE dbo.Patients
        SET IsActive = 0, UpdatedAt = SYSUTCDATETIME()
        WHERE PatientId = @PatientId AND IsActive = 1;

        IF @@ROWCOUNT = 0
            THROW 51006, N'Patient does not exist or is already inactive.', 1;

        INSERT dbo.AuditLogs (UserId, Action, EntityName, EntityId, Description)
        VALUES (@PerformedByUserId, N'DEACTIVATE', N'Patient', @PatientId, N'Patient deactivated through sp_DeactivatePatient.');

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0
            ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

/* C: Create an order and all requested items atomically from a JSON GUID array */
CREATE OR ALTER PROCEDURE dbo.sp_CreateLaboratoryOrder
    @PatientId UNIQUEIDENTIFIER,
    @OrderedByUserId UNIQUEIDENTIFIER,
    @TestTypeIds NVARCHAR(MAX),
    @Priority NVARCHAR(20) = N'Routine',
    @Notes NVARCHAR(1000) = NULL,
    @OrderNumber NVARCHAR(30) = NULL,
    @OrderId UNIQUEIDENTIFIER OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @RequestedTests TABLE (TestTypeId UNIQUEIDENTIFIER NOT NULL PRIMARY KEY);
    DECLARE @JsonItemCount INT;

    BEGIN TRY
        IF ISJSON(@TestTypeIds) <> 1 OR LEFT(LTRIM(@TestTypeIds), 1) <> N'['
            THROW 51010, N'TestTypeIds must be a JSON array of test type GUID strings.', 1;

        SELECT @JsonItemCount = COUNT(*) FROM OPENJSON(@TestTypeIds);

        INSERT @RequestedTests (TestTypeId)
        SELECT DISTINCT TRY_CONVERT(UNIQUEIDENTIFIER, [value])
        FROM OPENJSON(@TestTypeIds)
        WHERE [type] = 1 AND TRY_CONVERT(UNIQUEIDENTIFIER, [value]) IS NOT NULL;

        IF @JsonItemCount = 0 OR @JsonItemCount <> (SELECT COUNT(*) FROM @RequestedTests)
            THROW 51011, N'Provide one or more distinct, valid test type GUIDs.', 1;

        IF @Priority NOT IN (N'Routine', N'Urgent', N'Stat')
            THROW 51012, N'Priority must be Routine, Urgent, or Stat.', 1;
        IF @OrderNumber IS NOT NULL AND LEN(LTRIM(RTRIM(@OrderNumber))) = 0
            THROW 51016, N'OrderNumber cannot be blank.', 1;

        BEGIN TRANSACTION;

        IF NOT EXISTS (SELECT 1 FROM dbo.Patients WHERE PatientId = @PatientId AND IsActive = 1)
            THROW 51013, N'Patient does not exist or is inactive.', 1;

        IF NOT EXISTS
        (
            SELECT 1
            FROM dbo.Users u
            INNER JOIN dbo.Roles r ON r.RoleId = u.RoleId
            WHERE u.UserId = @OrderedByUserId
              AND u.IsActive = 1
              AND r.RoleName IN (N'SUPER_ADMIN', N'ADMIN')
        )
            THROW 51014, N'An active administrator is required to create an order.', 1;

        IF EXISTS
        (
            SELECT 1
            FROM @RequestedTests requested
            LEFT JOIN dbo.TestTypes test ON test.TestTypeId = requested.TestTypeId AND test.IsActive = 1
            WHERE test.TestTypeId IS NULL
        )
            THROW 51015, N'Every requested test type must exist and be active.', 1;

        SET @OrderId = NEWID();
        IF @OrderNumber IS NULL
            SET @OrderNumber = N'LAB-' + LEFT(REPLACE(CONVERT(NVARCHAR(36), @OrderId), N'-', N''), 26);

        INSERT dbo.TestOrders (OrderId, PatientId, OrderedByUserId, OrderNumber, Priority, OrderStatus, Notes)
        VALUES (@OrderId, @PatientId, @OrderedByUserId, @OrderNumber, @Priority, N'Pending', @Notes);

        INSERT dbo.OrderItems (OrderId, TestTypeId, PriceAtOrder, ItemStatus)
        SELECT @OrderId, test.TestTypeId, test.DefaultPrice, N'Pending'
        FROM @RequestedTests requested
        INNER JOIN dbo.TestTypes test ON test.TestTypeId = requested.TestTypeId;

        INSERT dbo.AuditLogs (UserId, Action, EntityName, EntityId, Description)
        VALUES (@OrderedByUserId, N'CREATE', N'TestOrder', @OrderId, N'Laboratory order and items created atomically.');

        COMMIT TRANSACTION;
        SELECT @OrderId AS OrderId;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0
            ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

/* Additional workflow rule: only an active administrator can approve a completed result */
CREATE OR ALTER PROCEDURE dbo.sp_ApproveTestResult
    @ResultId UNIQUEIDENTIFIER,
    @VerifiedByUserId UNIQUEIDENTIFIER
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRANSACTION;

        IF NOT EXISTS
        (
            SELECT 1
            FROM dbo.Users u
            INNER JOIN dbo.Roles r ON r.RoleId = u.RoleId
            WHERE u.UserId = @VerifiedByUserId
              AND u.IsActive = 1
              AND r.RoleName IN (N'SUPER_ADMIN', N'ADMIN')
        )
            THROW 51020, N'An active administrator is required to approve a result.', 1;

        UPDATE tr
        SET ResultStatusId = rsApproved.ResultStatusId,
            VerifiedByUserId = @VerifiedByUserId,
            ResultDate = COALESCE(tr.ResultDate, SYSUTCDATETIME()),
            UpdatedAt = SYSUTCDATETIME()
        FROM dbo.TestResults tr
        INNER JOIN dbo.ResultStatuses rsCurrent ON rsCurrent.ResultStatusId = tr.ResultStatusId
        CROSS JOIN dbo.ResultStatuses rsApproved
        WHERE tr.ResultId = @ResultId
          AND rsCurrent.StatusName = N'Completed'
          AND rsApproved.StatusName = N'Approved';

        IF @@ROWCOUNT = 0
            THROW 51021, N'Result does not exist or is not in Completed status.', 1;

        INSERT dbo.AuditLogs (UserId, Action, EntityName, EntityId, Description)
        VALUES (@VerifiedByUserId, N'APPROVE', N'TestResult', @ResultId, N'Result approved through sp_ApproveTestResult.');

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0
            ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

/* Record result-entry events; the future application may set ActorUserId in session context. */
CREATE OR ALTER TRIGGER dbo.tr_TestResults_AuditInsert
ON dbo.TestResults
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @ActorUserId UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, SESSION_CONTEXT(N'ActorUserId'));
    IF NOT EXISTS (SELECT 1 FROM dbo.Users WHERE UserId = @ActorUserId)
        SET @ActorUserId = NULL;

    INSERT dbo.AuditLogs (UserId, Action, EntityName, EntityId, Description)
    SELECT @ActorUserId, N'RECORD', N'TestResult', inserted.ResultId, N'Test result inserted.'
    FROM inserted;
END;
GO

/* D.1: Which test types are ordered most frequently? INNER JOIN, GROUP BY, HAVING */
SELECT tt.TestCode, tt.TestName, COUNT_BIG(*) AS TimesOrdered
FROM dbo.OrderItems oi
INNER JOIN dbo.TestTypes tt ON tt.TestTypeId = oi.TestTypeId
GROUP BY tt.TestCode, tt.TestName
HAVING COUNT_BIG(*) >= 2
ORDER BY TimesOrdered DESC, tt.TestName;
GO

/* D.2: Which patients have the most orders, including patients with none? LEFT JOIN */
SELECT p.PatientId, p.MedicalRecordNumber, p.FirstName, p.LastName,
       COUNT(o.OrderId) AS OrderCount
FROM dbo.Patients p
LEFT JOIN dbo.TestOrders o ON o.PatientId = p.PatientId
GROUP BY p.PatientId, p.MedicalRecordNumber, p.FirstName, p.LastName
ORDER BY OrderCount DESC, p.LastName, p.FirstName;
GO

/* D.3: Which orders are pending or complete and what tests do they contain? */
SELECT o.OrderNumber, o.OrderDate, o.OrderStatus, o.Priority,
       p.MedicalRecordNumber, tt.TestCode, tt.TestName, oi.ItemStatus
FROM dbo.TestOrders o
INNER JOIN dbo.Patients p ON p.PatientId = o.PatientId
INNER JOIN dbo.OrderItems oi ON oi.OrderId = o.OrderId
INNER JOIN dbo.TestTypes tt ON tt.TestTypeId = oi.TestTypeId
WHERE o.OrderStatus IN (N'Pending', N'Completed')
ORDER BY o.OrderDate DESC, o.OrderNumber, tt.TestName;
GO

/* D.4: Which reported parameters are abnormal? A CTE filters completed/approved results. */
WITH FinalizedResults AS
(
    SELECT tr.ResultId
    FROM dbo.TestResults tr
    INNER JOIN dbo.ResultStatuses rs ON rs.ResultStatusId = tr.ResultStatusId
    WHERE rs.StatusName IN (N'Completed', N'Approved')
)
SELECT p.MedicalRecordNumber, o.OrderNumber, tt.TestName,
       rp.ParameterName, rp.MeasuredValue, rp.Unit,
       rp.ReferenceRangeMin, rp.ReferenceRangeMax, rs.StatusName AS ResultStatus
FROM FinalizedResults f
INNER JOIN dbo.TestResults tr ON tr.ResultId = f.ResultId
INNER JOIN dbo.OrderItems oi ON oi.OrderItemId = tr.OrderItemId
INNER JOIN dbo.TestOrders o ON o.OrderId = oi.OrderId
INNER JOIN dbo.Patients p ON p.PatientId = o.PatientId
INNER JOIN dbo.TestTypes tt ON tt.TestTypeId = oi.TestTypeId
INNER JOIN dbo.ResultStatuses rs ON rs.ResultStatusId = tr.ResultStatusId
INNER JOIN dbo.ResultParameters rp ON rp.ResultId = tr.ResultId
WHERE rp.IsAbnormal = 1
ORDER BY tr.ResultDate DESC, p.LastName, rp.ParameterName;
GO

/* D.5: How many completed tests has each laboratory performer handled? Rank workload. */
WITH PerformerWorkload AS
(
    SELECT u.UserId, u.FirstName, u.LastName, COUNT(rs.ResultStatusId) AS CompletedTests
    FROM dbo.Users u
    LEFT JOIN dbo.TestResults tr ON tr.PerformedByUserId = u.UserId
    LEFT JOIN dbo.ResultStatuses rs ON rs.ResultStatusId = tr.ResultStatusId
        AND rs.StatusName IN (N'Completed', N'Approved')
    WHERE u.IsActive = 1
    GROUP BY u.UserId, u.FirstName, u.LastName
)
SELECT UserId, FirstName, LastName, CompletedTests,
       DENSE_RANK() OVER (ORDER BY CompletedTests DESC) AS WorkloadRank
FROM PerformerWorkload
ORDER BY WorkloadRank, LastName, FirstName;
GO

/* E: Executable CRUD and business-procedure demonstrations */
DECLARE @AdminUserId UNIQUEIDENTIFIER = '30000000-0000-0000-0000-000000000002';
DECLARE @DemoPatientId UNIQUEIDENTIFIER;
DECLARE @DemoOrderId UNIQUEIDENTIFIER;

IF NOT EXISTS (SELECT 1 FROM dbo.Patients WHERE MedicalRecordNumber = N'MRN-DEMO-EXEC-0001')
BEGIN
    EXEC dbo.sp_CreatePatient
        @FirstName = N'Jamie',
        @LastName = N'Sample',
        @DateOfBirth = '1992-05-14',
        @Gender = N'Unknown',
        @MedicalRecordNumber = N'MRN-DEMO-EXEC-0001',
        @Email = N'jamie.sample@example.test',
        @PhoneNumber = N'+1-555-0999',
        @Address = N'1 Example Row',
        @PerformedByUserId = @AdminUserId,
        @PatientId = @DemoPatientId OUTPUT;
END
ELSE
BEGIN
    SELECT @DemoPatientId = PatientId
    FROM dbo.Patients
    WHERE MedicalRecordNumber = N'MRN-DEMO-EXEC-0001';
END;

EXEC dbo.sp_GetPatientById @PatientId = @DemoPatientId, @RequestedByUserId = @AdminUserId;

IF EXISTS (SELECT 1 FROM dbo.Patients WHERE PatientId = @DemoPatientId AND IsActive = 1)
BEGIN
    EXEC dbo.sp_UpdatePatient
        @PatientId = @DemoPatientId,
        @FirstName = N'Jamie',
        @LastName = N'Sample',
        @DateOfBirth = '1992-05-14',
        @Gender = N'Unknown',
        @MedicalRecordNumber = N'MRN-DEMO-EXEC-0001',
        @Email = N'jamie.sample@example.test',
        @PhoneNumber = N'+1-555-0999',
        @Address = N'1 Example Row, Updated',
        @PerformedByUserId = @AdminUserId;

    IF NOT EXISTS (SELECT 1 FROM dbo.TestOrders WHERE OrderNumber = N'ORD-DEMO-EXEC-0001')
    BEGIN
        EXEC dbo.sp_CreateLaboratoryOrder
            @PatientId = @DemoPatientId,
            @OrderedByUserId = @AdminUserId,
            @TestTypeIds = N'["50000000-0000-0000-0000-000000000001","50000000-0000-0000-0000-000000000002"]',
            @Priority = N'Routine',
            @Notes = N'Invented stored-procedure demonstration.',
            @OrderNumber = N'ORD-DEMO-EXEC-0001',
            @OrderId = @DemoOrderId OUTPUT;
    END;

    EXEC dbo.sp_DeactivatePatient @PatientId = @DemoPatientId, @PerformedByUserId = @AdminUserId;
END;
GO

/* Expected failure: an unknown test type must roll back the order and raise an error. */
BEGIN TRY
    DECLARE @InvalidOrderId UNIQUEIDENTIFIER;
    EXEC dbo.sp_CreateLaboratoryOrder
        @PatientId = '20000000-0000-0000-0000-000000000001',
        @OrderedByUserId = '30000000-0000-0000-0000-000000000002',
        @TestTypeIds = N'["ffffffff-ffff-ffff-ffff-ffffffffffff"]',
        @Priority = N'Routine',
        @OrderNumber = N'ORD-DEMO-INVALID-0001',
        @OrderId = @InvalidOrderId OUTPUT;

    THROW 51999, N'The invalid order example unexpectedly succeeded.', 1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER() = 51999
        THROW;
    IF ERROR_NUMBER() <> 51015
        THROW;
    PRINT N'Expected failure caught: invalid test type did not create an order.';
END CATCH;
GO
