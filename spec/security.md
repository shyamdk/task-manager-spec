# Security Specification

## Overview

The Task Manager implements a dual-authentication system:
- **OCI IAM** for production deployments (OCI VM and OKE)
- **Mock Authentication** for local development and testing

All authentication and authorization decisions are based on OCI User OCIDs, ensuring consistency across deployment modes.

## Authentication Modes

### 1. OCI IAM Mode (Production)

**Use Case**: OCI VM and OCI OKE deployments

**Authentication Method**: OCI Request Signatures (HTTP Signature Scheme)

**Flow:**
```
┌──────┐                  ┌─────────┐                  ┌────────┐
│Client│                  │  API    │                  │OCI IAM │
└──┬───┘                  └────┬────┘                  └───┬────┘
   │                           │                           │
   │ 1. Request with           │                           │
   │    OCI Signature          │                           │
   ├──────────────────────────>│                           │
   │                           │                           │
   │                           │ 2. Verify signature       │
   │                           ├──────────────────────────>│
   │                           │                           │
   │                           │ 3. Return user details    │
   │                           │<──────────────────────────┤
   │                           │                           │
   │ 4. Response with          │                           │
   │    user context           │                           │
   │<──────────────────────────┤                           │
   │                           │                           │
```

**OCI Request Signature Components:**
- API Key (RSA private key)
- Request headers:
  - `date`: Request timestamp
  - `(request-target)`: HTTP method and path
  - `host`: API host
  - `content-length`: Body size (for POST/PUT)
  - `content-type`: Media type (for POST/PUT)
  - `x-content-sha256`: SHA256 hash of request body

**Example Request:**
```http
POST /api/v1/tasks HTTP/1.1
Host: tasks.example.com
Date: Mon, 03 Feb 2026 10:30:00 GMT
Content-Type: application/json
Content-Length: 123
x-content-sha256: qwerty123...
Authorization: Signature version="1",
    keyId="ocid1.tenancy.oc1..xxx/ocid1.user.oc1..yyy/ab:cd:ef:...",
    algorithm="rsa-sha256",
    headers="(request-target) date host content-type content-length x-content-sha256",
    signature="base64encodedSignature..."
```

**Backend Implementation:**

```python
from oci.auth.signers import RequestSigner
from oci.config import from_file

def verify_oci_signature(request: Request) -> str:
    """
    Verify OCI request signature and return user OCID.

    Args:
        request: HTTP request object

    Returns:
        str: User OCID

    Raises:
        HTTPException: If signature is invalid or missing
    """
    auth_header = request.headers.get("Authorization")
    if not auth_header or not auth_header.startswith("Signature"):
        raise HTTPException(status_code=401, detail="Missing OCI signature")

    try:
        # Extract keyId from signature (contains user OCID)
        # keyId format: tenancy_ocid/user_ocid/fingerprint
        key_id = extract_key_id(auth_header)
        user_ocid = key_id.split("/")[1]

        # Verify signature using OCI SDK
        signer = RequestSigner(...)
        is_valid = signer.verify(request)

        if not is_valid:
            raise HTTPException(status_code=401, detail="Invalid signature")

        return user_ocid

    except Exception as e:
        raise HTTPException(status_code=401, detail=f"Authentication failed: {e}")
```

### 2. Local Mock Mode (Development)

**Use Case**: Local development without OCI credentials

**Authentication Method**: Bearer token with mock OCID

**Flow:**
```
┌──────┐                  ┌─────────┐
│Client│                  │  API    │
└──┬───┘                  └────┬────┘
   │                           │
   │ 1. Request with           │
   │    Bearer token           │
   ├──────────────────────────>│
   │                           │
   │                           │ 2. Validate token format
   │                           │    Extract mock OCID
   │                           │
   │ 3. Response with          │
   │    user context           │
   │<──────────────────────────┤
   │                           │
```

**Token Format:**
```
Authorization: Bearer mock:<username>
```

**Example:**
```http
POST /api/v1/tasks HTTP/1.1
Host: localhost:8000
Authorization: Bearer mock:john
Content-Type: application/json
```

**Backend Implementation:**

```python
def verify_mock_auth(request: Request) -> str:
    """
    Verify mock authentication token and return mock OCID.

    Args:
        request: HTTP request object

    Returns:
        str: Mock user OCID (format: ocid1.user.oc1..mock<username>)

    Raises:
        HTTPException: If token is invalid or missing
    """
    auth_header = request.headers.get("Authorization")
    if not auth_header or not auth_header.startswith("Bearer mock:"):
        raise HTTPException(status_code=401, detail="Missing mock auth token")

    try:
        # Extract username from token
        username = auth_header.replace("Bearer mock:", "")

        # Validate username format (alphanumeric, dash, underscore)
        if not re.match(r'^[a-zA-Z0-9_-]+$', username):
            raise HTTPException(status_code=401, detail="Invalid username format")

        # Generate mock OCID
        mock_ocid = f"ocid1.user.oc1..mock{username}"

        return mock_ocid

    except Exception as e:
        raise HTTPException(status_code=401, detail=f"Authentication failed: {e}")
```

**Mock User Simulation:**

```python
# Simulated users for testing
MOCK_USERS = {
    "john": {
        "ocid": "ocid1.user.oc1..mockjohn",
        "name": "John Doe",
        "email": "john@example.com",
        "groups": []
    },
    "admin": {
        "ocid": "ocid1.user.oc1..mockadmin",
        "name": "Admin User",
        "email": "admin@example.com",
        "groups": ["Administrators"]
    },
    "jane": {
        "ocid": "ocid1.user.oc1..mockjane",
        "name": "Jane Smith",
        "email": "jane@example.com",
        "groups": []
    }
}
```

## Authorization

### Role-Based Access Control (RBAC)

**Roles** are determined by OCI Groups (or mock groups in local mode).

**Defined Roles:**

1. **User** (default)
   - Create own tasks
   - Read own tasks (owner or assignee)
   - Update own tasks
   - Delete own tasks

2. **Admin** (via "Administrators" group)
   - All User permissions
   - Read all tasks
   - Update any task
   - Delete any task
   - Manage users (future)

**Group Membership Check:**

```python
async def is_admin(user_ocid: str, auth_mode: str) -> bool:
    """
    Check if user is an admin.

    Args:
        user_ocid: User OCID
        auth_mode: "oci" or "local"

    Returns:
        bool: True if user is admin
    """
    if auth_mode == "local":
        # Check mock user groups
        username = user_ocid.replace("ocid1.user.oc1..mock", "")
        user = MOCK_USERS.get(username, {})
        return "Administrators" in user.get("groups", [])
    else:
        # Query OCI IAM for user groups
        identity_client = oci.identity.IdentityClient(...)
        groups = identity_client.list_user_group_memberships(
            compartment_id=TENANCY_OCID,
            user_id=user_ocid
        )
        admin_group = "Administrators"  # Or specific group OCID
        return any(g.display_name == admin_group for g in groups.data)
```

### Resource-Level Authorization

**Permission Matrix:**

| Action       | Owner | Assignee | Admin | Other User |
|--------------|-------|----------|-------|------------|
| Create Task  | ✓     | ✓        | ✓     | ✓          |
| Read Task    | ✓     | ✓        | ✓     | ✗          |
| Update Task  | ✓     | ✓        | ✓     | ✗          |
| Delete Task  | ✓     | ✗        | ✓     | ✗          |

**Authorization Decorator:**

```python
def authorize_task_access(
    action: str,
    require_owner: bool = False
):
    """
    Decorator to enforce task-level authorization.

    Args:
        action: Action being performed (read, update, delete)
        require_owner: If True, only owner can perform action

    Returns:
        Decorated function
    """
    def decorator(func):
        @wraps(func)
        async def wrapper(
            task_id: str,
            current_user: str = Depends(get_current_user),
            db: Session = Depends(get_db)
        ):
            # Fetch task
            task = db.query(Task).filter(Task.id == task_id).first()
            if not task:
                raise HTTPException(status_code=404, detail="Task not found")

            # Check if user is admin
            is_admin_user = await is_admin(current_user, get_auth_mode())

            # Check permissions
            if is_admin_user:
                pass  # Admins can do anything
            elif require_owner and task.owner_ocid != current_user:
                raise HTTPException(status_code=403, detail="Only task owner can perform this action")
            elif task.owner_ocid != current_user and task.assignee_ocid != current_user:
                raise HTTPException(status_code=403, detail="Access denied")

            return await func(task_id, current_user, db)
        return wrapper
    return decorator
```

**Usage:**

```python
@router.get("/tasks/{task_id}")
@authorize_task_access(action="read")
async def get_task(
    task_id: str,
    current_user: str = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    # Authorization already checked by decorator
    task = db.query(Task).filter(Task.id == task_id).first()
    return task

@router.delete("/tasks/{task_id}")
@authorize_task_access(action="delete", require_owner=True)
async def delete_task(
    task_id: str,
    current_user: str = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    # Only owner or admin can reach here
    task = db.query(Task).filter(Task.id == task_id).first()
    db.delete(task)
    db.commit()
    return {"message": "Task deleted"}
```

## OCI IAM Integration

### Prerequisites

**Required OCI Resources:**
1. **IAM User**: User accessing the API
2. **API Key**: RSA key pair for signing requests
3. **Group**: "Administrators" group for admin users
4. **Policy**: IAM policy granting access

### IAM Policy

```hcl
# Allow users to authenticate to Task Manager API
Allow group TaskManagerUsers to use instances in compartment TaskManager
Allow group TaskManagerUsers to manage all-resources in compartment TaskManager where request.principal.type = 'user'

# Admin group - full access
Allow group Administrators to manage all-resources in compartment TaskManager
```

### Backend Configuration

```python
# config/settings.py
from pydantic import BaseSettings

class Settings(BaseSettings):
    # Authentication mode
    AUTH_MODE: str = "local"  # "local" or "oci"

    # OCI Configuration (for OCI mode)
    OCI_CONFIG_FILE: str = "~/.oci/config"
    OCI_CONFIG_PROFILE: str = "DEFAULT"
    OCI_TENANCY_OCID: Optional[str] = None
    OCI_COMPARTMENT_OCID: Optional[str] = None

    # Security
    ALLOWED_ORIGINS: List[str] = ["http://localhost:8501"]

    class Config:
        env_file = ".env"
```

### Middleware

```python
from fastapi import FastAPI, Request
from fastapi.middleware.cors import CORSMiddleware

app = FastAPI()

# CORS configuration
app.add_middleware(
    CORSMiddleware,
    allow_origins=settings.ALLOWED_ORIGINS,
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Authentication middleware
@app.middleware("http")
async def authentication_middleware(request: Request, call_next):
    """Extract and validate authentication from request."""

    # Skip auth for health check
    if request.url.path == "/api/v1/health":
        return await call_next(request)

    try:
        # Determine auth mode
        auth_mode = settings.AUTH_MODE

        if auth_mode == "oci":
            user_ocid = verify_oci_signature(request)
        else:
            user_ocid = verify_mock_auth(request)

        # Attach user to request state
        request.state.user_ocid = user_ocid
        request.state.auth_mode = auth_mode

        response = await call_next(request)
        return response

    except HTTPException as e:
        return JSONResponse(
            status_code=e.status_code,
            content={"error": "unauthorized", "message": e.detail}
        )
```

## Security Best Practices

### 1. Transport Security

- **HTTPS Only**: All production deployments must use HTTPS
- **TLS 1.2+**: Minimum TLS version
- **Certificate Management**: Use OCI Certificates service or Let's Encrypt

### 2. API Security

- **Rate Limiting**: Implement rate limiting per user
  ```python
  from slowapi import Limiter, _rate_limit_exceeded_handler
  from slowapi.util import get_remote_address

  limiter = Limiter(key_func=get_remote_address)
  app.state.limiter = limiter
  app.add_exception_handler(RateLimitExceeded, _rate_limit_exceeded_handler)

  @app.get("/api/v1/tasks")
  @limiter.limit("100/minute")
  async def list_tasks(request: Request):
      pass
  ```

- **Request Validation**: Validate all input using Pydantic models
- **SQL Injection Prevention**: Use parameterized queries (SQLAlchemy ORM)
- **XSS Prevention**: Sanitize output, set proper Content-Type headers

### 3. Data Security

- **Encryption at Rest**: Consider SQLCipher for encrypted database
- **Backup Encryption**: Encrypt backups before storing in Object Storage
- **Secrets Management**: Use OCI Vault for API keys and secrets
- **No Sensitive Data in Logs**: Redact OCIDs and tokens from logs

### 4. Audit Logging

```python
import logging

audit_logger = logging.getLogger("audit")

def audit_log(
    user_ocid: str,
    action: str,
    resource_type: str,
    resource_id: str,
    status: str,
    details: Optional[dict] = None
):
    """
    Log security-relevant actions.

    Args:
        user_ocid: User performing action
        action: Action performed (create, read, update, delete)
        resource_type: Type of resource (task, user, etc.)
        resource_id: Resource identifier
        status: success or failure
        details: Additional context
    """
    audit_logger.info(
        f"AUDIT: user={user_ocid} action={action} "
        f"resource={resource_type}:{resource_id} "
        f"status={status} details={details}"
    )
```

**Usage:**

```python
@router.delete("/tasks/{task_id}")
async def delete_task(task_id: str, current_user: str = Depends(get_current_user)):
    try:
        # Delete task
        audit_log(current_user, "delete", "task", task_id, "success")
        return {"message": "Task deleted"}
    except Exception as e:
        audit_log(current_user, "delete", "task", task_id, "failure", {"error": str(e)})
        raise
```

### 5. Dependency Security

- **Dependency Scanning**: Use `pip-audit` or `safety` for vulnerability scanning
- **Version Pinning**: Pin all dependency versions in requirements.txt
- **Regular Updates**: Keep dependencies up to date
- **Security Advisories**: Monitor CVE databases and GitHub Security Advisories

### 6. Container Security

- **Non-Root User**: Run containers as non-root user
- **Minimal Base Image**: Use slim Python images
- **Image Scanning**: Scan images with Trivy or Clair
- **Read-Only Filesystem**: Mount filesystem as read-only where possible

## Compliance and Standards

- **OWASP Top 10**: Address all OWASP Top 10 vulnerabilities
- **CIS Benchmarks**: Follow CIS Docker and Kubernetes benchmarks
- **PCI DSS** (if applicable): Comply with payment card data standards
- **GDPR** (if applicable): Handle personal data appropriately

## Security Testing

### 1. Unit Tests

```python
def test_oci_signature_validation():
    """Test OCI signature verification."""
    # Mock valid signature
    # Test verification succeeds

def test_mock_auth_validation():
    """Test mock authentication."""
    # Test valid and invalid tokens
```

### 2. Integration Tests

```python
async def test_unauthorized_access():
    """Test that unauthenticated requests are rejected."""
    response = await client.get("/api/v1/tasks")
    assert response.status_code == 401

async def test_forbidden_access():
    """Test that users cannot access others' tasks."""
    # User A creates task
    # User B tries to access task
    # Assert 403 Forbidden
```

### 3. Penetration Testing

- SQL Injection attempts
- XSS attempts
- Authentication bypass attempts
- Authorization bypass attempts
- Rate limit testing
