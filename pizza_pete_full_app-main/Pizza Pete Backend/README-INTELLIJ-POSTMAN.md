# IntelliJ and Postman quick start

Open this folder's `pom.xml` from IntelliJ and run `BackendApplication`. Keep PostgreSQL running and create the `pizzapetes` database first. Default local connection settings are `localhost:5432`, user `postgres`, password `adminadmin`; override them with `DB_URL`, `DB_USERNAME`, and `DB_PASSWORD` in the run configuration if needed. The app creates/updates tables and inserts the menu when it starts.

## Smoke requests

1. `GET http://localhost:8080/api/health`
2. `GET http://localhost:8080/api/catalog`
3. `POST http://localhost:8080/api/auth/signup` with JSON:

```json
{"fullName":"Test User","email":"test@example.com","password":"change-this-password"}
```

Copy `token` from the response and use `Authorization: Bearer <token>` for account and order requests. See [README.md](README.md) for the complete routes and instructions to promote the first admin and create delivery accounts.
