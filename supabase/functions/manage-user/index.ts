// supabase/functions/manage-user/index.ts
//
// Super Junior account administration for OTHER accounts (and their own):
//   action "update_email"  -> change a login's email
//   action "set_password"  -> set a new password
//   action "delete"        -> delete the login permanently
//
// Runs as an Edge Function because these operations need the service_role
// key, which must never ship inside the app. The caller's token is validated
// by Supabase Auth, then the caller's role is re-read from the DATABASE;
// nothing in the request body is trusted for authorization.
//
// Passwords cannot be READ by anyone (Supabase stores only a one-way hash).
// "Reset to a new password" is the supported way to give someone access.
//
// Deploy: supabase functions deploy manage-user --no-verify-jwt

import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
};

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
const EMAIL = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: corsHeaders });
  if (req.method !== 'POST') return json({ error: 'Method not allowed' }, 405);

  try {
    const token = (req.headers.get('Authorization') ?? '').replace(/^Bearer\s+/i, '').trim();
    if (!token) return json({ error: 'Missing Authorization header' }, 401);

    const supabaseUrl = Deno.env.get('SUPABASE_URL');
    const serviceRoleKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY');
    if (!supabaseUrl || !serviceRoleKey) {
      console.error('manage-user: SUPABASE_URL or SUPABASE_SERVICE_ROLE_KEY is not set');
      return json({ error: 'Server is not configured' }, 500);
    }

    const admin = createClient(supabaseUrl, serviceRoleKey, {
      auth: { persistSession: false, autoRefreshToken: false },
    });

    // 1) Who is asking?
    const { data: callerData, error: callerError } = await admin.auth.getUser(token);
    if (callerError || !callerData?.user) {
      console.error('manage-user: invalid session:', callerError?.message);
      return json({ error: 'Invalid session' }, 401);
    }
    const callerId = callerData.user.id;

    // 2) Is the caller an active super_junior? Read from the database.
    const { data: caller, error: callerProfileError } = await admin
      .from('profiles')
      .select('role, disabled')
      .eq('id', callerId)
      .single();
    if (callerProfileError || !caller || caller.disabled || caller.role !== 'super_junior') {
      return json({ error: 'Only a Super Junior can manage accounts' }, 403);
    }

    // 3) Validate the request.
    let body: { action?: string; userId?: string; email?: string; password?: string };
    try {
      body = await req.json();
    } catch {
      return json({ error: 'Invalid request body' }, 400);
    }
    const action = (body.action ?? '').toString();
    const userId = (body.userId ?? '').toString();
    if (!UUID.test(userId)) return json({ error: 'A valid userId is required' }, 400);

    // 4) The target must be a real account.
    const { data: target, error: targetError } = await admin
      .from('profiles')
      .select('id, role, disabled')
      .eq('id', userId)
      .maybeSingle();
    if (targetError) {
      console.error('manage-user: target lookup failed:', targetError.message);
      return json({ error: 'Could not look up the account' }, 500);
    }
    if (!target) return json({ error: 'Account not found' }, 404);

    // Audit trail in the function logs: ids and action only, never secrets.
    console.log(`manage-user: caller=${callerId} action=${action} target=${userId}`);

    if (action === 'update_email') {
      const email = (body.email ?? '').toString().trim().toLowerCase();
      if (!EMAIL.test(email)) return json({ error: 'Enter a valid email address' }, 400);

      const { error } = await admin.auth.admin.updateUserById(userId, {
        email,
        email_confirm: true, // staff accounts: no verification email
      });
      if (error) {
        console.error('manage-user: update email failed:', error.message);
        return json({ error: error.message }, 400);
      }
      return json({ ok: true }, 200);
    }

    if (action === 'set_password') {
      const password = (body.password ?? '').toString();
      if (password.length < 8) return json({ error: 'Password must be at least 8 characters' }, 400);
      if (password.length > 72) return json({ error: 'Password must be at most 72 characters' }, 400);

      const { error } = await admin.auth.admin.updateUserById(userId, { password });
      if (error) {
        console.error('manage-user: set password failed:', error.message);
        return json({ error: error.message }, 400);
      }
      return json({ ok: true }, 200);
    }

    if (action === 'delete') {
      if (userId === callerId) {
        return json({ error: 'You cannot delete your own account', code: 'cannot_delete_self' }, 400);
      }

      if (target.role === 'super_junior' && !target.disabled) {
        const { count, error: countError } = await admin
          .from('profiles')
          .select('id', { count: 'exact', head: true })
          .eq('role', 'super_junior')
          .eq('disabled', false)
          .neq('id', userId);
        if (countError) {
          console.error('manage-user: admin count failed:', countError.message);
          return json({ error: 'Could not verify remaining admins' }, 500);
        }
        if (!count) {
          return json({ error: 'At least one active Super Junior must remain', code: 'last_super_junior' }, 409);
        }
      }

      // Hard delete. The profile row goes with it (foreign key cascade);
      // members and subscriptions this account created are kept.
      const { error } = await admin.auth.admin.deleteUser(userId);
      if (error) {
        console.error('manage-user: delete failed:', error.message);
        return json({ error: 'Could not delete the account' }, 500);
      }
      return json({ ok: true }, 200);
    }

    return json({ error: 'Unknown action' }, 400);
  } catch (e) {
    console.error('manage-user: unexpected error:', e);
    return json({ error: 'Unexpected server error' }, 500);
  }
});

function json(body: unknown, status: number) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, 'Content-Type': 'application/json' },
  });
}
