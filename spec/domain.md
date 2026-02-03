# Domain Model

## Overview

The Task Management system is built around a simple but extensible domain model centered on Tasks and Users (represented by OCI OCIDs).

## Entities

### Task

The core entity representing a work item to be completed.

**Attributes:**

- `id` (UUID) - Unique identifier, generated server-side
- `title` (String, required, max 200 chars) - Brief description of the task
- `description` (String, optional, max 5000 chars) - Detailed task information
- `status` (Enum, required) - Current task state
  - `TODO` - Not started
  - `IN_PROGRESS` - Currently being worked on
  - `COMPLETED` - Finished
  - `ARCHIVED` - Completed and archived
- `priority` (Enum, optional, default: MEDIUM)
  - `LOW`
  - `MEDIUM`
  - `HIGH`
  - `URGENT`
- `owner_ocid` (String, required) - OCI User OCID of the task owner
- `assignee_ocid` (String, optional) - OCI User OCID of assigned user (can be different from owner)
- `due_date` (DateTime, optional) - When the task should be completed
- `tags` (Array[String], optional) - List of tags for categorization
- `created_at` (DateTime, required) - Timestamp when task was created (auto-generated)
- `updated_at` (DateTime, required) - Timestamp when task was last modified (auto-updated)

**Business Rules:**

1. Only the owner or assignee can update a task
2. Only the owner can delete a task
3. Status transitions must follow the flow: TODO → IN_PROGRESS → COMPLETED → ARCHIVED
4. Tasks cannot be modified once ARCHIVED (except to un-archive)
5. `owner_ocid` must be a valid OCI User OCID format
6. Tags are case-insensitive and automatically lowercased

### User (Virtual Entity)

Users are represented by their OCI User OCIDs. The system does not store user profiles; authentication and identity are handled entirely through OCI IAM.

**Virtual Attributes (from OCI IAM):**

- `ocid` - OCI User OCID (primary identifier)
- `name` - User name (from OCI IAM)
- `email` - User email (from OCI IAM)
- `groups` - OCI Groups the user belongs to

**Local Mode Simulation:**

For local development without OCI, mock OCIDs are used:
- Format: `ocid1.user.oc1..mock<username>`
- Example: `ocid1.user.oc1..mockadmin`

## Domain Operations

### Task Lifecycle

```
┌─────────┐
│  TODO   │
└────┬────┘
     │ start_task()
     ▼
┌──────────────┐
│ IN_PROGRESS  │
└────┬─────────┘
     │ complete_task()
     ▼
┌───────────┐
│ COMPLETED │
└────┬──────┘
     │ archive_task()
     ▼
┌──────────┐
│ ARCHIVED │
└──────────┘
```

### Authorization Rules

**Owner Permissions:**
- Create tasks (user becomes owner)
- Read their own tasks
- Update their own tasks
- Delete their own tasks
- Assign tasks to others

**Assignee Permissions:**
- Read assigned tasks
- Update assigned task status and details
- Cannot delete tasks they don't own

**Admin Permissions (via OCI IAM Group):**
- Read all tasks
- Update any task
- Delete any task
- For local mode: users with group "Administrators"

## Value Objects

### TaskFilter

Used for querying tasks:

- `status` - Filter by status
- `owner_ocid` - Filter by owner
- `assignee_ocid` - Filter by assignee
- `tags` - Filter by tags (AND or OR)
- `priority` - Filter by priority
- `due_date_before` - Tasks due before date
- `due_date_after` - Tasks due after date

### TaskSummary

Aggregate statistics:

- `total_tasks` - Total task count
- `by_status` - Count per status
- `by_priority` - Count per priority
- `overdue_count` - Tasks past due date

## Domain Events

Events that may trigger side effects (logging, notifications, etc.):

1. `TaskCreated` - New task created
2. `TaskUpdated` - Task modified
3. `TaskDeleted` - Task deleted
4. `TaskAssigned` - Task assigned to user
5. `TaskStatusChanged` - Task status updated
6. `TaskOverdue` - Task past due date

## Data Integrity Constraints

1. **Referential Integrity**: `owner_ocid` and `assignee_ocid` must be valid OCID formats
2. **Temporal Integrity**: `updated_at` >= `created_at`
3. **Status Integrity**: Status transitions must be valid
4. **Unique Constraint**: Task `id` must be unique across the system

## Extension Points

The domain model is designed to be extended:

1. **Custom Fields**: Additional metadata can be stored in a JSON `metadata` field
2. **Task Types**: Subtype classification via tags or metadata
3. **Comments**: Future addition for task discussions
4. **Attachments**: Future addition for file uploads
5. **Subtasks**: Future hierarchical task relationships
