-- Campus Support Desk Database Mini-Project
-- SQL Server / T-SQL
-- Demonstrates relational design, keys, constraints, sample records, and reporting queries.

CREATE DATABASE CampusSupportDesk;
GO
USE CampusSupportDesk;
GO

CREATE TABLE dbo.Users (
    UserId       INT IDENTITY(1,1) PRIMARY KEY,
    FullName     NVARCHAR(100) NOT NULL,
    Email        NVARCHAR(254) NOT NULL UNIQUE,
    RoleName     VARCHAR(20) NOT NULL
        CONSTRAINT CK_Users_Role CHECK (RoleName IN ('Student', 'Support', 'Admin')),
    CreatedAt    DATETIME2(0) NOT NULL CONSTRAINT DF_Users_CreatedAt DEFAULT SYSUTCDATETIME()
);
GO

CREATE TABLE dbo.Tickets (
    TicketId       INT IDENTITY(1001,1) PRIMARY KEY,
    Title          NVARCHAR(120) NOT NULL,
    Description    NVARCHAR(1000) NOT NULL,
    Category       VARCHAR(30) NOT NULL,
    Priority       VARCHAR(10) NOT NULL CONSTRAINT DF_Tickets_Priority DEFAULT 'Medium',
    Status         VARCHAR(15) NOT NULL CONSTRAINT DF_Tickets_Status DEFAULT 'Open',
    CreatedBy      INT NOT NULL,
    AssignedTo     INT NULL,
    CreatedAt      DATETIME2(0) NOT NULL CONSTRAINT DF_Tickets_CreatedAt DEFAULT SYSUTCDATETIME(),
    ResolvedAt     DATETIME2(0) NULL,
    CONSTRAINT FK_Tickets_CreatedBy FOREIGN KEY (CreatedBy) REFERENCES dbo.Users(UserId),
    CONSTRAINT FK_Tickets_AssignedTo FOREIGN KEY (AssignedTo) REFERENCES dbo.Users(UserId),
    CONSTRAINT CK_Tickets_Priority CHECK (Priority IN ('Low', 'Medium', 'High', 'Critical')),
    CONSTRAINT CK_Tickets_Status CHECK (Status IN ('Open', 'In Progress', 'Resolved')),
    CONSTRAINT CK_Tickets_ResolvedAt CHECK ((Status = 'Resolved' AND ResolvedAt IS NOT NULL) OR (Status <> 'Resolved' AND ResolvedAt IS NULL))
);
GO

CREATE TABLE dbo.TicketUpdates (
    UpdateId      INT IDENTITY(1,1) PRIMARY KEY,
    TicketId      INT NOT NULL,
    UpdatedBy     INT NOT NULL,
    OldStatus     VARCHAR(15) NULL,
    NewStatus     VARCHAR(15) NOT NULL,
    Note          NVARCHAR(500) NULL,
    UpdatedAt     DATETIME2(0) NOT NULL CONSTRAINT DF_TicketUpdates_UpdatedAt DEFAULT SYSUTCDATETIME(),
    CONSTRAINT FK_TicketUpdates_Ticket FOREIGN KEY (TicketId) REFERENCES dbo.Tickets(TicketId),
    CONSTRAINT FK_TicketUpdates_User FOREIGN KEY (UpdatedBy) REFERENCES dbo.Users(UserId),
    CONSTRAINT CK_TicketUpdates_NewStatus CHECK (NewStatus IN ('Open', 'In Progress', 'Resolved'))
);
GO

CREATE INDEX IX_Tickets_StatusPriorityCreated ON dbo.Tickets(Status, Priority, CreatedAt DESC);
CREATE INDEX IX_Tickets_CreatedBy ON dbo.Tickets(CreatedBy);
CREATE INDEX IX_TicketUpdates_TicketUpdatedAt ON dbo.TicketUpdates(TicketId, UpdatedAt DESC);
GO

INSERT INTO dbo.Users (FullName, Email, RoleName) VALUES
('Sanjay Kumar', 'sanjay@example.edu', 'Student'),
('Maya Support', 'maya.support@example.edu', 'Support'),
('Arun Admin', 'arun.admin@example.edu', 'Admin');
GO

INSERT INTO dbo.Tickets (Title, Description, Category, Priority, Status, CreatedBy, AssignedTo, CreatedAt, ResolvedAt) VALUES
('Unable to submit canteen order', 'Submit button does not respond after adding a meal.', 'Canteen', 'High', 'Open', 1, 2, '2026-12-20T09:30:00', NULL),
('Password reset email delayed', 'Reset email arrived after several minutes.', 'Account', 'Medium', 'In Progress', 1, 2, '2026-12-21T11:00:00', NULL),
('Room display needs correction', 'The room shown for a club event is outdated.', 'Facilities', 'Low', 'Resolved', 1, 2, '2026-12-18T14:15:00', '2026-12-18T16:00:00');
GO

INSERT INTO dbo.TicketUpdates (TicketId, UpdatedBy, OldStatus, NewStatus, Note, UpdatedAt) VALUES
(1001, 1, NULL, 'Open', 'Issue reported by student.', '2026-12-20T09:30:00'),
(1002, 1, NULL, 'Open', 'Issue reported by student.', '2026-12-21T11:00:00'),
(1002, 2, 'Open', 'In Progress', 'Checking mail delivery logs.', '2026-12-21T11:25:00'),
(1003, 1, NULL, 'Open', 'Issue reported by student.', '2026-12-18T14:15:00'),
(1003, 2, 'Open', 'Resolved', 'Room display was updated.', '2026-12-18T16:00:00');
GO

-- 1. Ticket counts by status and priority.
SELECT Status, Priority, COUNT(*) AS TicketCount
FROM dbo.Tickets
GROUP BY Status, Priority
ORDER BY Status, Priority;
GO

-- 2. Active high-impact tickets, oldest first.
SELECT TicketId, Title, Category, Priority, Status, CreatedAt
FROM dbo.Tickets
WHERE Status <> 'Resolved' AND Priority IN ('High', 'Critical')
ORDER BY CreatedAt ASC;
GO

-- 3. Average resolution time in hours by category.
SELECT Category,
       COUNT(*) AS ResolvedTickets,
       CAST(AVG(CAST(DATEDIFF(MINUTE, CreatedAt, ResolvedAt) AS DECIMAL(12,2))) / 60.0 AS DECIMAL(10,2)) AS AvgHoursToResolve
FROM dbo.Tickets
WHERE Status = 'Resolved' AND ResolvedAt IS NOT NULL
GROUP BY Category
ORDER BY AvgHoursToResolve DESC;
GO

-- 4. Recent ticket history with the staff member who made each update.
SELECT t.TicketId, t.Title, u.FullName AS UpdatedBy, h.OldStatus, h.NewStatus, h.Note, h.UpdatedAt
FROM dbo.TicketUpdates AS h
JOIN dbo.Tickets AS t ON t.TicketId = h.TicketId
JOIN dbo.Users AS u ON u.UserId = h.UpdatedBy
ORDER BY h.UpdatedAt DESC;
GO
