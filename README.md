# Org Tracker

## Requirements

- XAMPP with PHP 8.1 or newer
- An internet connection for the Tailwind and Google Fonts CDNs

## Setup

1. Start Apache and MySQL in XAMPP.
2. Open phpMyAdmin.
3. Import `database/schema.sql`.
4. Open http://localhost/org-tracker/.

## Make an admin

Run this SQL in phpMyAdmin:

```sql
UPDATE users SET system_role='admin' WHERE email='you@example.com';
```

## Folder structure

- `actions/` — POST action handlers for organization membership and event operations.
- `assets/` — static CSS and JavaScript assets.
- `config/` — application and database configuration.
- `database/` — the MySQL schema.
- `includes/` — shared authentication, helpers, event helpers, and page layout includes.
- `pages/` — user-facing pages.

## Test checklist

- Register a new account.
- Log out and back in.
- Create an organization.
- Join it from a second account.
- Change a member's role.
- Propose an event.
- Approve the event.
- RSVP to the event.
- Assign an event role.
- Mark attendance.
- Cancel an event.
- Search events.
- Back up the database as an admin.
