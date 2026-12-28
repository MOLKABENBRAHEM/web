# Pizza Pete backend

Spring Boot API used by the React website and Flutter app. Run `BackendApplication` from this IntelliJ project. PostgreSQL must be running with a database named `pizzapetes`; Hibernate updates the tables and the app seeds the menu when the backend starts.

## Database connection

Defaults are `localhost:5432`, database `pizzapetes`, user `postgres`, password `adminadmin`. Override with `DB_URL`, `DB_USERNAME`, and `DB_PASSWORD` environment variables in the IntelliJ run configuration if your local PostgreSQL settings differ.

## Client URLs

- Web: set `VITE_API_BASE_URL` in `PizzaPeteWeb/.env.local` if the API is not `http://localhost:8080/api`.
- Flutter: default API URL is `http://localhost:8080/api` on web/desktop and `http://10.0.2.2:8080/api` on an Android emulator. For a physical phone, run Flutter with `--dart-define=PIZZA_API_BASE_URL=http://YOUR_COMPUTER_LAN_IP:8080/api` and allow port 8080 through the computer firewall.

## First administrator and delivery account

1. Start the backend and create a normal account from the web or mobile signup screen.
2. In pgAdmin Query Tool, promote that account (replace the email):

```sql
UPDATE users SET role = 'ADMIN' WHERE email = 'your-email@example.com';
```

3. Sign out and back in. The web admin dashboard will be available at `/admin`. In its **Users and roles** panel, set other accounts to `DELIVERY` to create delivery users. A delivery user signs into the mobile app and opens **Delivery workspace** from their account page.

## API overview

| Method | Route | Access | Purpose |
| --- | --- | --- | --- |
| POST | `/api/auth/signup`, `/api/auth/register` | Public | Create customer account and bearer token |
| POST | `/api/auth/login` | Public | Sign in |
| GET | `/api/auth/me` | Signed in | Current user |
| POST | `/api/auth/logout` | Signed in | Revoke current bearer token |
| GET | `/api/catalog` | Public | Menu catalog |
| POST | `/api/orders` | Customer | Place order |
| GET | `/api/orders/my-orders` | Customer | Previous orders |
| GET | `/api/admin/dashboard` | Admin | Sales, counts, statuses, recent orders |
| GET | `/api/admin/orders` | Admin | All orders |
| PATCH | `/api/admin/orders/{id}/status` | Admin | Update order status |
| PATCH | `/api/admin/orders/{id}/driver` | Admin | Assign delivery account (`{"driverId": 4}`) |
| GET | `/api/admin/users` | Admin | User and role management |
| PATCH | `/api/admin/users/{id}/role` | Admin | Set `CUSTOMER`, `DELIVERY`, or `ADMIN` |
| GET | `/api/delivery/orders` | Delivery | Assigned deliveries |
| PATCH | `/api/delivery/orders/{id}/status` | Assigned delivery | Set `OUT_FOR_DELIVERY`, then `DELIVERED` |

Authenticated requests use `Authorization: Bearer <token>`. Tokens expire after 30 days. CORS allows local web development origins.
