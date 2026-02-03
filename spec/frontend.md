# Frontend Specification

## Overview

The Task Manager frontend is built with **Streamlit**, providing a simple, interactive web UI for task management. The architecture is designed to support alternative frontend implementations (React, Vue, etc.) through a well-defined API client library.

## Technology Stack

**Default Implementation: Streamlit**
- **Framework**: Streamlit 1.30+
- **Language**: Python 3.9+
- **HTTP Client**: httpx (async support)
- **State Management**: Streamlit session state
- **Authentication**: OCI IAM / Mock auth

**Alternative Implementations:**
- Any framework can be used as long as it consumes the REST API
- Reference client libraries generated from OpenAPI spec
- Examples: React + TypeScript, Vue.js, Angular

## Application Structure

```
frontend/
├── app.py                      # Main Streamlit app entry point
├── pages/
│   ├── 01_dashboard.py         # Dashboard with task summary
│   ├── 02_tasks.py             # Task list and management
│   ├── 03_create_task.py       # Create new task
│   └── 04_profile.py           # User profile
├── components/
│   ├── __init__.py
│   ├── auth.py                 # Authentication components
│   ├── task_card.py            # Task display component
│   ├── task_form.py            # Task creation/edit form
│   ├── filters.py              # Task filters sidebar
│   └── stats.py                # Statistics widgets
├── api/
│   ├── __init__.py
│   ├── client.py               # API client wrapper
│   └── models.py               # Pydantic models
├── config/
│   ├── __init__.py
│   └── settings.py             # Configuration management
├── utils/
│   ├── __init__.py
│   ├── auth.py                 # Authentication utilities
│   └── formatting.py           # Display formatting helpers
├── requirements.txt
└── README.md
```

## User Interface Design

### 1. Login Page

**Purpose**: Authenticate user via OCI IAM or mock auth

**Layout:**
```
┌─────────────────────────────────────┐
│   🔐 Task Manager - Login           │
├─────────────────────────────────────┤
│                                     │
│   [Local Mode / OCI Mode Toggle]   │
│                                     │
│   Local Mode:                       │
│   Username: [___________]           │
│   [Login Button]                    │
│                                     │
│   OCI Mode:                         │
│   User OCID: [________________]     │
│   API Key: [Browse...]              │
│   [Connect to OCI]                  │
│                                     │
└─────────────────────────────────────┘
```

**Features:**
- Toggle between Local and OCI authentication modes
- Local mode: Simple username (creates mock OCID)
- OCI mode: Full OCI IAM credential configuration
- Remember credentials (stored in session state)

### 2. Dashboard Page

**Purpose**: Overview of task statistics and recent activity

**Layout:**
```
┌─────────────────────────────────────────────────────────┐
│  📊 Dashboard                          User: john@oci   │
├─────────────────────────────────────────────────────────┤
│                                                         │
│  ┌─────────┐ ┌─────────┐ ┌─────────┐ ┌─────────┐     │
│  │ TODO    │ │IN PROG  │ │COMPLETED│ │ OVERDUE │     │
│  │  15     │ │   8     │ │   42    │ │   3     │     │
│  └─────────┘ └─────────┘ └─────────┘ └─────────┘     │
│                                                         │
│  📈 Task Distribution by Priority                      │
│  ▓▓▓▓▓▓▓▓▓▓ LOW (10)                                  │
│  ▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓ MEDIUM (15)                          │
│  ▓▓▓▓▓▓▓ HIGH (7)                                      │
│  ▓▓▓ URGENT (3)                                        │
│                                                         │
│  📋 Recent Tasks                                       │
│  ┌──────────────────────────────────────────┐         │
│  │ Fix authentication bug      [IN_PROGRESS]│         │
│  │ Update documentation        [TODO]       │         │
│  │ Deploy to production        [URGENT]     │         │
│  └──────────────────────────────────────────┘         │
│                                                         │
└─────────────────────────────────────────────────────────┘
```

**Features:**
- Summary statistics cards (metrics)
- Priority distribution chart (bar chart)
- Recent tasks list (dataframe)
- Quick action buttons
- Refresh data button

### 3. Tasks Page

**Purpose**: View, filter, and manage tasks

**Layout:**
```
┌─────────────────────────────────────────────────────────┐
│  📋 My Tasks                                            │
├──────────┬──────────────────────────────────────────────┤
│ Filters  │  🔍 Search: [____________] [Search Button]  │
│          │                                              │
│ Status:  │  ┌────────────────────────────────────────┐ │
│ ☑ TODO   │  │ Task Title          Status  Priority   │ │
│ ☑ PROG   │  ├────────────────────────────────────────┤ │
│ ☐ DONE   │  │ Fix login bug       TODO    HIGH  [✎] │ │
│ ☐ ARCH   │  │ Update docs         TODO    MEDIUM[✎] │ │
│          │  │ Deploy app          PROG    URGENT[✎] │ │
│ Priority:│  │ Write tests         TODO    LOW   [✎] │ │
│ ☐ LOW    │  └────────────────────────────────────────┘ │
│ ☑ MED    │                                              │
│ ☑ HIGH   │  Showing 4 of 23 tasks                      │
│ ☑ URG    │  [< Previous] [Next >]                      │
│          │                                              │
│ Tags:    │  [+ Create New Task]                        │
│ 🏷 bug   │                                              │
│ 🏷 docs  │                                              │
└──────────┴──────────────────────────────────────────────┘
```

**Features:**
- Sidebar filters (status, priority, tags, date range)
- Search by title/description
- Interactive data table with sorting
- Inline edit buttons
- Pagination
- Create new task button
- Export to CSV option

### 4. Task Detail / Edit Modal

**Purpose**: View and edit task details

**Layout:**
```
┌─────────────────────────────────────┐
│   Edit Task                    [×]  │
├─────────────────────────────────────┤
│                                     │
│  Title: [____________________]      │
│                                     │
│  Description:                       │
│  [___________________________]      │
│  [___________________________]      │
│  [___________________________]      │
│                                     │
│  Status: [Dropdown: TODO ▼]        │
│  Priority: [Dropdown: MEDIUM ▼]    │
│                                     │
│  Assignee: [_________________]      │
│  Due Date: [📅 Select Date]        │
│                                     │
│  Tags: [tag1] [tag2] [+ Add]       │
│                                     │
│  Created: 2026-02-01 10:30 AM      │
│  Updated: 2026-02-03 02:15 PM      │
│                                     │
│  [Cancel] [Save Changes] [Delete]  │
│                                     │
└─────────────────────────────────────┘
```

**Features:**
- Form validation
- Status transition validation
- Date picker for due date
- Tag management
- Confirmation for delete action
- Show created/updated timestamps

### 5. Create Task Page

**Purpose**: Create a new task

**Layout:**
```
┌─────────────────────────────────────┐
│   ➕ Create New Task                │
├─────────────────────────────────────┤
│                                     │
│  Title: [____________________]      │
│  * Required                         │
│                                     │
│  Description:                       │
│  [___________________________]      │
│  [___________________________]      │
│                                     │
│  Status: ● TODO  ○ IN_PROGRESS     │
│                                     │
│  Priority: [Dropdown: MEDIUM ▼]    │
│                                     │
│  Assign to: [_________________]     │
│  (Leave empty to assign to self)    │
│                                     │
│  Due Date: [📅 Select Date]        │
│  (Optional)                         │
│                                     │
│  Tags: [___________] [+ Add Tag]   │
│  📌 backend, frontend, bug, docs    │
│                                     │
│  [Cancel] [Create Task]             │
│                                     │
└─────────────────────────────────────┘
```

**Features:**
- Required field validation
- Default values (status=TODO, priority=MEDIUM)
- Tag suggestions
- Clear form after successful creation
- Redirect to task list after creation

## Component Specifications

### TaskCard Component

```python
def task_card(task: Task, editable: bool = True):
    """
    Displays a task in card format.

    Args:
        task: Task object
        editable: Show edit/delete buttons

    Returns:
        None (renders in Streamlit)
    """
    pass
```

**Visual Design:**
```
┌─────────────────────────────────────┐
│ 🔴 URGENT │ Fix critical bug        │
│                                     │
│ Database connection failing in prod │
│                                     │
│ 👤 john@oci → jane@oci              │
│ 📅 Due: 2026-02-05                  │
│ 🏷 bug, urgent, backend              │
│                                     │
│ [✎ Edit] [✓ Complete] [🗑 Delete]  │
└─────────────────────────────────────┘
```

### TaskFilter Component

```python
def task_filters(on_filter_change: callable):
    """
    Renders filter sidebar for tasks.

    Args:
        on_filter_change: Callback when filters change

    Returns:
        dict: Current filter values
    """
    pass
```

**Features:**
- Multi-select for status
- Multi-select for priority
- Tag search with autocomplete
- Date range picker
- Clear all filters button

### StatsWidget Component

```python
def stats_widget(label: str, value: int, icon: str, color: str):
    """
    Displays a metric in a styled card.

    Args:
        label: Metric label
        value: Metric value
        icon: Emoji or icon
        color: Background color

    Returns:
        None (renders in Streamlit)
    """
    pass
```

## API Client Library

### Client Class

```python
from typing import List, Optional
from httpx import AsyncClient
from .models import Task, TaskCreate, TaskUpdate, TaskSummary

class TaskManagerClient:
    """API client for Task Manager backend."""

    def __init__(
        self,
        base_url: str,
        auth_mode: str = "local",
        credentials: Optional[dict] = None
    ):
        """
        Initialize API client.

        Args:
            base_url: Base URL of the API
            auth_mode: "local" or "oci"
            credentials: Auth credentials
        """
        self.base_url = base_url
        self.auth_mode = auth_mode
        self.credentials = credentials
        self.client = AsyncClient()

    async def list_tasks(
        self,
        status: Optional[str] = None,
        priority: Optional[str] = None,
        tags: Optional[List[str]] = None,
        limit: int = 20,
        offset: int = 0
    ) -> dict:
        """List tasks with filters."""
        pass

    async def get_task(self, task_id: str) -> Task:
        """Get task by ID."""
        pass

    async def create_task(self, task: TaskCreate) -> Task:
        """Create a new task."""
        pass

    async def update_task(self, task_id: str, updates: TaskUpdate) -> Task:
        """Update an existing task."""
        pass

    async def delete_task(self, task_id: str) -> None:
        """Delete a task."""
        pass

    async def get_summary(self) -> TaskSummary:
        """Get task summary statistics."""
        pass
```

## State Management

Streamlit session state is used for:

```python
# User authentication
st.session_state.authenticated = False
st.session_state.user_ocid = None
st.session_state.auth_mode = "local"

# API client
st.session_state.api_client = None

# Current filters
st.session_state.filters = {
    "status": [],
    "priority": [],
    "tags": [],
}

# Current page
st.session_state.current_page = "dashboard"

# Task being edited
st.session_state.editing_task = None
```

## Configuration

### settings.py

```python
from pydantic import BaseSettings

class Settings(BaseSettings):
    # API Configuration
    API_BASE_URL: str = "http://localhost:8000/api/v1"

    # Authentication
    AUTH_MODE: str = "local"  # "local" or "oci"

    # OCI Configuration (for OCI mode)
    OCI_USER_OCID: Optional[str] = None
    OCI_TENANCY_OCID: Optional[str] = None
    OCI_REGION: Optional[str] = None
    OCI_KEY_FILE: Optional[str] = None
    OCI_FINGERPRINT: Optional[str] = None

    # UI Configuration
    PAGE_TITLE: str = "Task Manager"
    PAGE_ICON: str = "📋"
    LAYOUT: str = "wide"

    # Pagination
    TASKS_PER_PAGE: int = 20

    class Config:
        env_file = ".env"
```

## Error Handling

```python
def handle_api_error(error: Exception):
    """Display user-friendly error messages."""
    if isinstance(error, httpx.HTTPStatusError):
        if error.response.status_code == 401:
            st.error("🔒 Authentication failed. Please log in again.")
            st.session_state.authenticated = False
        elif error.response.status_code == 403:
            st.error("⛔ You don't have permission to perform this action.")
        elif error.response.status_code == 404:
            st.error("❌ Task not found.")
        elif error.response.status_code == 422:
            st.error("⚠️ Invalid data. Please check your input.")
        else:
            st.error(f"❌ Error: {error.response.text}")
    else:
        st.error(f"❌ An unexpected error occurred: {str(error)}")
```

## Deployment

### Local Development

```bash
# Install dependencies
pip install -r requirements.txt

# Run Streamlit app
streamlit run app.py
```

### Docker

```dockerfile
FROM python:3.9-slim

WORKDIR /app

COPY requirements.txt .
RUN pip install -r requirements.txt

COPY . .

EXPOSE 8501

CMD ["streamlit", "run", "app.py", "--server.port=8501", "--server.address=0.0.0.0"]
```

### OCI Deployment

- Package as Docker container
- Deploy to OCI Container Instances or OKE
- Configure ingress for HTTPS access
- Set environment variables for OCI IAM mode

## Alternative Frontend Implementations

### React + TypeScript Example Structure

```
frontend-react/
├── src/
│   ├── components/
│   │   ├── TaskCard.tsx
│   │   ├── TaskForm.tsx
│   │   └── TaskList.tsx
│   ├── api/
│   │   └── client.ts          # Generated from OpenAPI
│   ├── hooks/
│   │   ├── useAuth.ts
│   │   └── useTasks.ts
│   ├── pages/
│   │   ├── Dashboard.tsx
│   │   └── Tasks.tsx
│   └── App.tsx
├── package.json
└── tsconfig.json
```

### Client Generation

Use OpenAPI Generator to create client libraries:

```bash
# Python client
openapi-generator-cli generate \
  -i contracts/openapi.yaml \
  -g python \
  -o generated/clients/python

# TypeScript/Fetch client
openapi-generator-cli generate \
  -i contracts/openapi.yaml \
  -g typescript-fetch \
  -o generated/clients/typescript
```

## Testing

### Unit Tests

```python
# Test components
def test_task_card_rendering():
    task = Task(...)
    result = task_card(task)
    assert result is not None

# Test API client
async def test_list_tasks():
    client = TaskManagerClient(base_url="http://test")
    tasks = await client.list_tasks()
    assert isinstance(tasks, list)
```

### Integration Tests

```python
# Test full user flows
def test_create_task_flow():
    # 1. Navigate to create task page
    # 2. Fill in form
    # 3. Submit
    # 4. Verify task appears in list
    pass
```

## Accessibility

- Keyboard navigation support
- ARIA labels for screen readers
- High contrast mode
- Responsive design (mobile-friendly)
- Clear error messages

## Performance

- Lazy loading for large task lists
- Caching API responses (with TTL)
- Debounced search input
- Virtualized lists for 100+ tasks
- Optimistic UI updates
