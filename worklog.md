---
Task ID: 1
Agent: Super Z (Main)
Task: Convert Nova Host from SQLite to Supabase + Fix all bugs

Work Log:
- Analyzed full project structure and identified SQLite as database layer
- User confirmed they use Supabase, not SQLite
- Completely rewrote src/database/db.js to use @supabase/supabase-js
- All db functions converted from synchronous to async (await required)
- Added column name mapping (Supabase snake_case → App camelCase) for users and servers
- Fixed store.js: added await to db.getDiscountCode() and db.useDiscountCode()
- Fixed admin/servers.js: added await to db.suspendServer() + changed forEach to for...of
- Fixed admin/api.js: added await to db.suspendServer()
- Fixed processManager.js: converted walkAndSave to async with await for db.saveFile()
- Fixed files.js: converted walkDir to async with await for db.createFile/db.saveFile
- Fixed notifications.js: replaced db.db.prepare() with db.supabase query
- Fixed admin/settings.js: replaced db.db.prepare() DELETE operations with db.supabase queries
- Fixed admin/backup.js: removed SQLite db backup, kept instances/config backup only
- Fixed files.ejs upload handler: improved error handling to show actual server error messages
- Fixed files.ejs: added upload button loading state
- Fixed multer temp directory: changed from relative path to os.tmpdir()
- Fixed multer unarchive: added try/catch for binary files, improved walkDir
- Updated .env with Supabase credentials and GUILD_ID
- Created nova-vps-discount-codes.sql for Supabase table setup
- Verified no remaining references to better-sqlite3 or db.db.prepare()

Stage Summary:
- Full migration from SQLite (better-sqlite3) to Supabase (PostgreSQL) completed
- 10 files modified
- 1 SQL file created (discount_codes table)
- Upload issue root causes fixed: temp directory path + frontend error display
- All non-awaited db calls across the project fixed
