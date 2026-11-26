# Fixly Operations Portal — Department + System Admin

A single responsive **React + TypeScript + Vite** web application with two role-specific workspaces:

- **Department Dashboard** (preserved from the existing project)
- **System Admin Dashboard** (added in this revision)

> **Demo status:** This project uses `localStorage` and sample sign-in forms so it can be explored before Firebase integration. Do **not** use these client-side demo controls as real authentication or access control.

## Start locally

Requirements: Node.js 20+ and npm.

```bash
npm install
npm run dev
```

Open the local address printed by Vite, normally `http://localhost:5173`.

For a production build:

```bash
npm run build
npm run preview
```

## Start-up and user flow

1. Choose **Department Dashboard** or **System Admin Dashboard** on the entry screen.
2. Both demo login forms accept a syntactically valid email and a password with six or more characters. These inputs do not authenticate anyone.
3. Use the Department Portal to create staff, generate employee IDs, assign complaints and verify repairs.
4. Return to workspace selection, then open Admin to inspect the same employees/complaints.
5. The Admin Dashboard can create departments, manage staff statuses, configure locality/category routing records, register/pause dashcam devices, review new AI-originated cases, inspect all cases, see basic analytics and read the demo audit log.

### Demo state and synchronization

- Department operations are stored under `fixly-department-react-demo-v1`.
- Admin configuration is stored under `fixly-admin-config-demo-v1`.
- Data survives refresh in the same browser via `localStorage`.
- Switching between workspaces remounts each dashboard so it reads the latest shared local data.
- These records **do not sync to the Flutter app or Firebase**.
- A newly added department will appear in the department demo login selector, but creating a new department does not provision real officer authentication or backend routing.

## Existing department features preserved

- Department-scoped complaint lists and overview
- Registration of field employees
- Unique demonstration employee IDs of the form `FX-RD-2026-0003`
- Employee active/suspended management
- Search, staff directory and CSV export
- Assignment of complaints to active employees from the same department
- Repair proof reference and department approval/rework actions

## New System Admin features

| Section | Actions |
|---|---|
| Overview | Metrics, recent complaints, quick navigation |
| Departments | Add and activate/deactivate departments |
| All Employees | Search employees from all departments, suspend/reactivate |
| Routing Rules | Add and enable/disable category-to-locality-to-department mappings |
| Vehicles & Dashcams | Register devices and pause/reactivate them |
| Detection Review | Review new dashcam candidates and record demo decisions |
| All Complaints | Search and inspect all departmental complaints |
| Analytics | Counts, complaint-source breakdown and basic charts |
| Audit Log | Log major admin operations, restore initial admin demo data |

### Important limitations

- No live Firebase Authentication, Firestore, Storage or Functions integration.
- Generated employee IDs are **identifiers, never passwords**. In production, issue IDs via a trusted backend transaction and link them to approved Firebase Authentication accounts.
- Admin role and department scope are simulated in the browser and not enforced by a server.
- The admin review actions are local demonstrations. A real system needs explicit moderation/rejection states, provenance and permissions.
- Device registration does not establish genuine hardware trust, and cannot remotely control physical cameras.
- The analytics data comes from local sample records.
- Real AI detection and uploads are outside this web app and belong to the Fixly phone detection pipeline.

## Next production integration

Adapt this to the existing Fixly Firebase schema and backend callable operations; do not replace the existing backend with local browser logic. Recommended API boundaries:

- `department.createEmployee` / `staff.getByDepartment` with backend-generated unique employee ID
- `complaints.getScoped` / `complaints.assign` / `complaints.verifyRepair`
- `admin.createDepartment` / `admin.setAccountAccess`
- `admin.saveRoutingRule` / `admin.registerDevice` / `admin.reviewDetection`
- Auth-bound security checks, audit logging, pagination and explicit errors

## Testing performed

- TypeScript/JSX source syntax transpilation: **passed**.
- `npm install`: **timed out in the build environment**.
- Full `tsc` and Vite build, interactive browser QA: **not verified**.

## Design references

The user's four Python wireframe files under their Windows `C:\Users\DELL\Documents\semester 7th\FYP` were not available in this environment, so the existing departmental dashboard styling was preserved and extended.
