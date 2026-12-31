// supabase/functions/create-user/index.ts
//
// Creates a new login account (Junior or Super Junior) and its profile row.
// Runs as an Edge Function because creating an auth user needs the
// service_role key, which must never ship inside the app.
//
// Authorization: the caller's token is validated by Supabase Auth, then the
// caller's role is re-read from the DATABASE. Nothing in the request body is
// ever trusted for that check.
//
// Deploy (this function checks the token itself, so the gateway check is off):
//   supabase functions deploy create-user --no-verify-jwt

import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
};

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: corsHeaders });
  if (req.method !== 'POST') return json({ error: 'Method not allowed' }, 405);

  try {
    const token = (req.headers.get('Authorization') ?? '').replace(/^Bearer\s+/i, '').trim();
    if (!token) return json({ error: 'Missing Authorization header' }, 401);

    const supabaseUrl = Deno.env.get('SUPABASE_URL');
    const serviceRoleKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY');
    if (!supabaseUrl || !serviceRoleKey) {
      console.error('create-user: SUPABASE_URL or SUPABASE_SERVICE_ROLE_KEY is not set');
      return json({ error: 'Server is not configured' }, 500);
    }

    const adminClient = createClient(supabaseUrl, serviceRoleKey, {
      auth: { persistSession: false, autoRefreshToken: false },
    });

    // 1) Who is asking? Supabase Auth validates the caller's token.
    const { data: callerData, error: callerError } = await adminClient.auth.getUser(token);
    if (callerError || !callerData?.user) {
      console.error('create-user: invalid session:', callerError?.message);
      return json({ error: 'Invalid session' }, 401);
    }

    // 2) Is the caller an active super_junior? Read from the database.
    const { data: callerProfile, error: profileError } = await adminClient
      .from('profiles')
      .select('role, disabled')
      .eq('id', callerData.user.id)
      .single();

    if (profileError || !callerProfile || callerProfile.disabled ||
        callerProfile.role !== 'super_junior') {
      if (profileError) console.error('create-user: caller profile lookup failed:', profileError.message);
      return json({ error: 'Only a Super Junior can create accounts' }, 403);
    }

    // 3) Validate the request.
    let body: { email?: string; password?: string; fullName?: string; role?: string };
    try {
      body = await req.json();
    } catch {
      return json({ error: 'Invalid request body' }, 400);
    }

    const email = (body.email ?? '').toString().trim();
    const password = (body.password ?? '').toString();
    const fullName = (body.fullName ?? '').toString().trim();
    const role = (body.role ?? '').toString();

    if (!email || !password || !fullName || !role) {
      return json({ error: 'email, password, fullName, and role are all required' }, 400);
    }
    if (role !== 'super_junior' && role !== 'junior') {
      return json({ error: 'role must be super_junior or junior' }, 400);
    }
    if (password.length < 8) {
      return json({ error: 'Password must be at least 8 characters' }, 400);
    }

    // 4) Create the login.
    const { data: created, error: createError } = await adminClient.auth.admin.createUser({
      email,
      password,
      email_confirm: true, // staff accounts: no email-verification flow
    });

    if (createError || !created?.user) {
      console.error('create-user: auth createUser failed:', createError?.message);
      return json({ error: createError?.message ?? 'Could not create the account' }, 400);
    }

    // 5) Create its profile; undo the login if that fails.
    const { error: insertError } = await adminClient.from('profiles').insert({
      id: created.user.id,
      full_name: fullName,
      role,
    });

    if (insertError) {
      console.error('create-user: profile insert failed:', insertError.code, insertError.message);
      await adminClient.auth.admin.deleteUser(created.user.id);
      return json({ error: `Could not save the account profile (${insertError.code ?? 'unknown'})` }, 500);
    }

    return json({ id: created.user.id, email, fullName, role }, 200);
  } catch (e) {
    console.error('create-user: unexpected error:', e);
    return json({ error: 'Unexpected server error' }, 500);
  }
});

function json(body: unknown, status: number) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, 'Content-Type': 'application/json' },
  });
}
