-- =============================================
-- Nova-VPS - Complete Supabase Database Setup
-- Includes ALL tables (19 tables total)
-- Run this in Supabase SQL Editor
-- =============================================

-- =============================================
-- 1. جدول المستخدمين
-- =============================================
CREATE TABLE IF NOT EXISTS users (
    id TEXT PRIMARY KEY,
    username TEXT,
    avatar TEXT,
    coins INTEGER DEFAULT 0,
    is_admin BOOLEAN DEFAULT FALSE,
    is_banned BOOLEAN DEFAULT FALSE,
    ban_reason TEXT
);

-- =============================================
-- 2. جدول السيرفرات
-- =============================================
CREATE TABLE IF NOT EXISTS servers (
    id SERIAL PRIMARY KEY,
    owner_id TEXT,
    name TEXT,
    is_suspended BOOLEAN DEFAULT FALSE,
    collaborators TEXT DEFAULT '[]',
    server_type TEXT DEFAULT 'nodejs',
    startup_file TEXT DEFAULT 'index.js',
    ram INTEGER DEFAULT 512,
    cpu INTEGER DEFAULT 50,
    disk INTEGER DEFAULT 1024,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- =============================================
-- 3. جدول موارد المستخدم
-- =============================================
CREATE TABLE IF NOT EXISTS user_resources (
    user_id TEXT PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
    ram INTEGER DEFAULT 0,
    cpu INTEGER DEFAULT 0,
    disk INTEGER DEFAULT 0
);

-- =============================================
-- 4. جدول الإعدادات
-- =============================================
CREATE TABLE IF NOT EXISTS config (
    key TEXT PRIMARY KEY,
    value TEXT
);

-- =============================================
-- 5. جدول أكواد الاستبدال
-- =============================================
CREATE TABLE IF NOT EXISTS redeem_codes (
    id SERIAL PRIMARY KEY,
    code TEXT UNIQUE NOT NULL,
    coins INTEGER NOT NULL,
    max_uses INTEGER DEFAULT 1,
    used_count INTEGER DEFAULT 0,
    created_by TEXT,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    expires_at TIMESTAMPTZ,
    is_active BOOLEAN DEFAULT TRUE
);

-- =============================================
-- 6. جدول المعاملات المالية
-- =============================================
CREATE TABLE IF NOT EXISTS transactions (
    id SERIAL PRIMARY KEY,
    user_id TEXT NOT NULL,
    type TEXT NOT NULL,
    amount INTEGER NOT NULL,
    description TEXT,
    reference_id TEXT,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- =============================================
-- 7. جدول سجل استبدال الأكواد
-- =============================================
CREATE TABLE IF NOT EXISTS code_redemptions (
    id SERIAL PRIMARY KEY,
    code_id INTEGER NOT NULL REFERENCES redeem_codes(id) ON DELETE CASCADE,
    user_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    redeemed_at TIMESTAMPTZ DEFAULT NOW()
);

-- =============================================
-- 8. جدول سجل النشاطات
-- =============================================
CREATE TABLE IF NOT EXISTS activity_logs (
    id SERIAL PRIMARY KEY,
    user_id TEXT NOT NULL,
    server_id INTEGER,
    action TEXT NOT NULL,
    details TEXT,
    ip_address TEXT,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- =============================================
-- 9. جدول مفاتيح API
-- =============================================
CREATE TABLE IF NOT EXISTS api_keys (
    id SERIAL PRIMARY KEY,
    api_key TEXT UNIQUE,
    name TEXT,
    permissions TEXT,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- =============================================
-- 10. جدول الإعلانات
-- =============================================
CREATE TABLE IF NOT EXISTS announcements (
    id SERIAL PRIMARY KEY,
    title TEXT NOT NULL,
    content TEXT NOT NULL,
    type TEXT DEFAULT 'info',
    target TEXT DEFAULT 'all',
    priority INTEGER DEFAULT 0,
    is_active BOOLEAN DEFAULT TRUE,
    expires_at TIMESTAMPTZ,
    created_by TEXT,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- =============================================
-- 11. جدول قراءة الإعلانات
-- =============================================
CREATE TABLE IF NOT EXISTS announcement_reads (
    id SERIAL PRIMARY KEY,
    announcement_id INTEGER,
    user_id TEXT,
    read_at TIMESTAMPTZ DEFAULT NOW(),
    UNIQUE(announcement_id, user_id)
);

-- =============================================
-- 12. جدول التذاكر
-- =============================================
CREATE TABLE IF NOT EXISTS tickets (
    id SERIAL PRIMARY KEY,
    user_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    subject TEXT NOT NULL,
    category TEXT DEFAULT 'general',
    priority TEXT DEFAULT 'medium',
    status TEXT DEFAULT 'open',
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    closed_at TIMESTAMPTZ,
    closed_by TEXT
);

-- =============================================
-- 13. جدول رسائل التذاكر
-- =============================================
CREATE TABLE IF NOT EXISTS ticket_messages (
    id SERIAL PRIMARY KEY,
    ticket_id INTEGER NOT NULL REFERENCES tickets(id) ON DELETE CASCADE,
    user_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    message TEXT DEFAULT '',
    attachments TEXT,
    is_staff BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- =============================================
-- 14. جدول خدمات صفحة الحالة
-- =============================================
CREATE TABLE IF NOT EXISTS status_services (
    id SERIAL PRIMARY KEY,
    name TEXT NOT NULL,
    status TEXT DEFAULT 'online',
    description TEXT,
    last_updated TIMESTAMPTZ DEFAULT NOW()
);

-- =============================================
-- 15. جدول الإضافات
-- =============================================
CREATE TABLE IF NOT EXISTS plugins (
    id TEXT PRIMARY KEY,
    name TEXT NOT NULL,
    version TEXT,
    type TEXT DEFAULT 'plugin',
    enabled BOOLEAN DEFAULT FALSE,
    settings TEXT DEFAULT '{}',
    installed_at TIMESTAMPTZ DEFAULT NOW()
);

-- =============================================
-- 16. جدول إعدادات الإضافات
-- =============================================
CREATE TABLE IF NOT EXISTS plugin_settings (
    plugin_id TEXT,
    key TEXT,
    value TEXT,
    PRIMARY KEY (plugin_id, key)
);

-- =============================================
-- 17. جدول الإشعارات
-- =============================================
CREATE TABLE IF NOT EXISTS notifications (
    id SERIAL PRIMARY KEY,
    user_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    type TEXT DEFAULT 'info',
    title TEXT NOT NULL,
    message TEXT,
    data TEXT,
    is_read BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- =============================================
-- 18. جدول السشنات (Sessions)
-- حفظ جلسات المستخدمين في قاعدة البيانات بدل الرام
-- =============================================
CREATE TABLE IF NOT EXISTS sessions (
    sid TEXT PRIMARY KEY,
    expired INTEGER NOT NULL DEFAULT 0,
    sess JSONB NOT NULL
);

-- =============================================
-- 19. جدول ملفات السيرفرات (Server Files)
-- حفظ محتوى الملفات في قاعدة البيانات بدل النظام
-- =============================================
CREATE TABLE IF NOT EXISTS server_files (
    id SERIAL PRIMARY KEY,
    server_id INTEGER NOT NULL REFERENCES servers(id) ON DELETE CASCADE,
    file_path TEXT NOT NULL,
    content TEXT DEFAULT '',
    is_directory BOOLEAN DEFAULT FALSE,
    size INTEGER DEFAULT 0,
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    UNIQUE(server_id, file_path)
);

-- =============================================
-- إعدادات افتراضية
-- =============================================
INSERT INTO config (key, value) VALUES
    ('price', '50'),
    ('credit_rate', '1'),
    ('sitename', 'Nova VPS'),
    ('site_logo', '/img/logo.png'),
    ('payment_id', 'NONE'),
    ('payment_channel', 'NONE'),
    ('probot_id', '282859044593598464')
ON CONFLICT (key) DO NOTHING;

-- =============================================
-- Row Level Security (RLS)
-- Disable RLS on ALL tables — this is a server-side app
-- using a single service key, so RLS is not needed.
-- =============================================
ALTER TABLE users DISABLE ROW LEVEL SECURITY;
ALTER TABLE servers DISABLE ROW LEVEL SECURITY;
ALTER TABLE user_resources DISABLE ROW LEVEL SECURITY;
ALTER TABLE config DISABLE ROW LEVEL SECURITY;
ALTER TABLE redeem_codes DISABLE ROW LEVEL SECURITY;
ALTER TABLE transactions DISABLE ROW LEVEL SECURITY;
ALTER TABLE code_redemptions DISABLE ROW LEVEL SECURITY;
ALTER TABLE activity_logs DISABLE ROW LEVEL SECURITY;
ALTER TABLE api_keys DISABLE ROW LEVEL SECURITY;
ALTER TABLE announcements DISABLE ROW LEVEL SECURITY;
ALTER TABLE announcement_reads DISABLE ROW LEVEL SECURITY;
ALTER TABLE tickets DISABLE ROW LEVEL SECURITY;
ALTER TABLE ticket_messages DISABLE ROW LEVEL SECURITY;
ALTER TABLE status_services DISABLE ROW LEVEL SECURITY;
ALTER TABLE plugins DISABLE ROW LEVEL SECURITY;
ALTER TABLE plugin_settings DISABLE ROW LEVEL SECURITY;
ALTER TABLE notifications DISABLE ROW LEVEL SECURITY;
ALTER TABLE sessions DISABLE ROW LEVEL SECURITY;
ALTER TABLE server_files DISABLE ROW LEVEL SECURITY;
ALTER TABLE discount_codes DISABLE ROW LEVEL SECURITY;

-- =============================================
-- Indexes لتحسين الأداء
-- =============================================
CREATE INDEX IF NOT EXISTS idx_servers_owner ON servers(owner_id);
CREATE INDEX IF NOT EXISTS idx_servers_collaborators ON servers USING GIN (to_jsonb(collaborators::json));
CREATE INDEX IF NOT EXISTS idx_transactions_user ON transactions(user_id);
CREATE INDEX IF NOT EXISTS idx_transactions_type ON transactions(type);
CREATE INDEX IF NOT EXISTS idx_activity_logs_user ON activity_logs(user_id);
CREATE INDEX IF NOT EXISTS idx_activity_logs_server ON activity_logs(server_id);
CREATE INDEX IF NOT EXISTS idx_tickets_user ON tickets(user_id);
CREATE INDEX IF NOT EXISTS idx_tickets_status ON tickets(status);
CREATE INDEX IF NOT EXISTS idx_ticket_messages_ticket ON ticket_messages(ticket_id);
CREATE INDEX IF NOT EXISTS idx_announcement_reads ON announcement_reads(announcement_id, user_id);
CREATE INDEX IF NOT EXISTS idx_code_redemptions_code ON code_redemptions(code_id);
CREATE INDEX IF NOT EXISTS idx_redeem_codes_code ON redeem_codes(code);
CREATE INDEX IF NOT EXISTS idx_api_keys_key ON api_keys(api_key);
CREATE INDEX IF NOT EXISTS idx_announcements_active ON announcements(is_active) WHERE is_active = TRUE;
CREATE INDEX IF NOT EXISTS idx_notifications_user ON notifications(user_id);
CREATE INDEX IF NOT EXISTS idx_notifications_read ON notifications(user_id, is_read);
CREATE INDEX IF NOT EXISTS idx_server_files_server ON server_files(server_id);
CREATE INDEX IF NOT EXISTS idx_server_files_path ON server_files(server_id, file_path);
CREATE INDEX IF NOT EXISTS idx_sessions_expired ON sessions(expired);
