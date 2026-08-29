#!/usr/bin/env python3
"""
Auto-fix missing await on db.* calls in Express route files.
Adds 'async' to route handlers and 'await' to db.* calls.
"""

import re
import os
import sys

# All db function names that are async
ASYNC_DB_FUNCS = [
    'getUser', 'createUser', 'getAllUsers', 'updateCoins', 'setCoins',
    'getServer', 'createServer', 'deleteServer', 'getAllServers',
    'getUserServers', 'getUserTransactions', 'addTransaction',
    'getConfig', 'setConfig', 'getUserResources', 'getUserUsedResources',
    'addUserResources', 'updateServerResources', 'updateServerName',
    'updateStartup', 'getStartup', 'updateServerCollabs',
    'getStatusServices', 'addStatusService', 'updateServiceStatus',
    'deleteStatusService', 'getActivityStats', 'getUserActivityLogs',
    'addActivityLog', 'getAnnouncements', 'createAnnouncement',
    'updateAnnouncement', 'deleteAnnouncement', 'toggleAnnouncement',
    'markAnnouncementRead', 'getUnreadAnnouncements',
    'getAllRedeemCodes', 'createRedeemCode', 'toggleRedeemCode',
    'deleteRedeemCode', 'redeemCode', 'getAllTransactions',
    'getPaymentStats', 'setAdmin', 'setBan',
    'getApiKeys', 'createApiKey', 'deleteApiKey', 'regenerateApiKey',
    'getApiKeyByKey', 'getOpenTicketsCount',
]

FIXED_FILES = [
    'src/routes/tickets.js',
    'src/sockets/ticketSocket.js',
    'src/routes/admin/tickets.js',
    'src/routes/dashboard.js',
    'src/routes/index.js',
    'src/routes/admin/plugins.js',
]

SRC_DIR = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'src')

def make_db_pattern():
    """Create regex pattern matching db.someFunc( calls"""
    funcs = '|'.join(ASYNC_DB_FUNCS)
    # Match: db.funcName( but NOT await db.funcName(
    return re.compile(r'(?<!await\s)(?<!await )db\.(' + funcs + r')\s*\(')

def make_this_db_pattern():
    """Create regex pattern matching this.db.someFunc( calls"""
    funcs = '|'.join(ASYNC_DB_FUNCS)
    return re.compile(r'(?<!await\s)(?!await\s)this\.db\.(' + funcs + r')\s*\(')

def is_inside_async_function(lines, target_line_idx):
    """Check if a line is inside an async function by looking backwards"""
    depth_brace = 0
    depth_paren = 0
    found_async = False
    
    for i in range(target_line_idx, -1, -1):
        line = lines[i]
        
        # Track braces/parens to understand scope
        for ch in reversed(line):
            if ch == '}':
                depth_brace += 1
            elif ch == '{':
                if depth_brace > 0:
                    depth_brace -= 1
                else:
                    # We exited the function scope
                    return found_async
            elif ch == ')':
                depth_paren += 1
            elif ch == '(':
                if depth_paren > 0:
                    depth_paren -= 1
        
        # Check if this line declares an async function
        if re.search(r'\basync\s+(function\s+\w+|(\(|[a-zA-Z_]\w*\s*[=(])', line):
            # Make sure it's a declaration, not just a call
            if re.search(r'(async\s+function|async\s*\(req|async\s+\w+\s*\(|=>\s*\{)', line) or re.search(r'async\s+(req|next|socket|callback)', line):
                found_async = True
    
    return found_async

def needs_async(line):
    """Check if a line contains a db call that needs await"""
    return bool(make_db_pattern().search(line)) or bool(make_this_db_pattern().search(line))

def fix_file(filepath):
    """Fix a single file"""
    with open(filepath, 'r', encoding='utf-8') as f:
        content = f.read()
    
    original = content
    lines = content.split('\n')
    changed = False
    
    # Strategy: First, add async to route handlers that have db calls but aren't async
    # Then add await to db calls that don't have it
    
    # Phase 1: Find route handlers that need async
    new_lines = []
    i = 0
    while i < len(lines):
        line = lines[i]
        new_line = line
        
        # Check if this is a route handler (router.get/post/put/delete/patch/use)
        route_match = re.search(r'router\.(get|post|put|delete|patch|use)\s*\([\'"]', line)
        
        if route_match:
            # Look at the handler pattern - it could be on same line or next line
            # Pattern 1: router.get('/path', middleware, (req, res) => {
            # Pattern 2: router.get('/path', middleware, (req, res, next) => {
            # Pattern 3: router.get('/path', isAuth, async (req, res) => {
            # Pattern 4: router.get('/path', isAuth, (req, res) => {
            
            # Collect the full handler line (might span multiple lines)
            handler_text = line
            j = i
            while '{' not in handler_text and j < len(lines) - 1:
                j += 1
                handler_text += ' ' + lines[j]
            
            # Check if handler already has async
            if 'async' not in handler_text:
                # Check if the function body (up to closing brace) has any db.* calls
                # Look ahead for db calls
                has_db_call = False
                brace_count = 0
                found_first_brace = False
                for k in range(i, min(i + 200, len(lines))):
                    for ch in lines[k]:
                        if ch == '{':
                            brace_count += 1
                            found_first_brace = True
                        elif ch == '}':
                            brace_count -= 1
                    if found_first_brace and brace_count == 0:
                        break
                    if make_db_pattern().search(lines[k]) or make_this_db_pattern().search(lines[k]):
                        has_db_call = True
                        break
                
                if has_db_call:
                    # Add async to the handler
                    # Pattern: (req, res) => { -> async (req, res) => {
                    # Pattern: (req, res, next) => { -> async (req, res, next) => {
                    new_line = re.sub(
                        r'(\(\s*(?:req|socket|message)\s*,\s*(?:res|next|callback)\s*(?:,\s*\w+)*\s*\)\s*=>)',
                        r'async \1',
                        new_line
                    )
                    # Also handle: (req, res, next) =>
                    new_line = re.sub(
                        r'(\(\s*req\s*,\s*res\s*,\s*next\s*\)\s*=>)',
                        r'async \1',
                        new_line
                    )
                    # Handle: (req, res) =>
                    new_line = re.sub(
                        r'(\(\s*req\s*,\s*res\s*\)\s*=>)',
                        r'async \1',
                        new_line
                    )
                    
                    if new_line != line:
                        changed = True
        
        new_lines.append(new_line)
        i += 1
    
    content = '\n'.join(new_lines)
    
    # Phase 2: Add await to db.* calls that don't have it
    db_pattern = make_db_pattern()
    this_db_pattern = make_this_db_pattern()
    
    # Only add await if we're confident we're inside an async function now
    lines = content.split('\n')
    result_lines = []
    
    for idx, line in enumerate(lines):
        new_line = line
        
        # Add await before db.func( if not already there
        if db_pattern.search(line):
            new_line = db_pattern.sub(r'await db.\1(', new_line)
        if this_db_pattern.search(line):
            new_line = this_db_pattern.sub(r'await this.db.\1(', new_line)
        
        if new_line != line:
            changed = True
        
        result_lines.append(new_line)
    
    content = '\n'.join(result_lines)
    
    if changed:
        with open(filepath, 'w', encoding='utf-8') as f:
            f.write(content)
        return True
    return False

def main():
    # Find all JS files in routes, sockets, handlers (except db.js and already-fixed files)
    target_dirs = [
        os.path.join(SRC_DIR, 'routes'),
        os.path.join(SRC_DIR, 'sockets'),
        os.path.join(SRC_DIR, 'handlers'),
    ]
    
    fixed_count = 0
    skipped_count = 0
    error_count = 0
    
    for target_dir in target_dirs:
        for root, dirs, files in os.walk(target_dir):
            for fname in files:
                if not fname.endswith('.js'):
                    continue
                
                filepath = os.path.join(root, fname)
                relpath = os.path.relpath(filepath, os.path.dirname(os.path.abspath(__file__)))
                
                # Skip already-fixed files and db.js
                if relpath in FIXED_FILES:
                    skipped_count += 1
                    continue
                if 'database/db.js' in relpath:
                    skipped_count += 1
                    continue
                
                try:
                    if fix_file(filepath):
                        fixed_count += 1
                        print(f'  ✅ Fixed: {relpath}')
                    else:
                        skipped_count += 1
                        print(f'  ⏭️  Skipped (no changes): {relpath}')
                except Exception as e:
                    error_count += 1
                    print(f'  ❌ Error: {relpath}: {e}')
    
    print(f'\n📊 Summary: {fixed_count} fixed, {skipped_count} skipped, {error_count} errors')

if __name__ == '__main__':
    main()
