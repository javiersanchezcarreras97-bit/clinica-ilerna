// Supabase Edge Function: ilerna-reset-password
// Requiere secrets que Supabase proporciona automáticamente:
// SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY
// Nunca publicar SUPABASE_SERVICE_ROLE_KEY en GitHub ni en el navegador.
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2'

const origin = 'https://javiersanchezcarreras97-bit.github.io'
const cors = {
  'Access-Control-Allow-Origin': origin,
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
  'Vary': 'Origin',
  'Content-Type': 'application/json; charset=utf-8'
}
const reply = (status: number, body: Record<string, unknown>) =>
  new Response(JSON.stringify(body), { status, headers: cors })

Deno.serve(async (req: Request) => {
  if (req.method === 'OPTIONS') return new Response(null, { status: 204, headers: cors })
  if (req.method !== 'POST') return reply(405, { error: 'Método no permitido' })
  if (req.headers.get('origin') !== origin) return reply(403, { error: 'Origen no permitido' })

  const jwt = (req.headers.get('authorization') || '').replace(/^Bearer\s+/i, '').trim()
  if (!jwt) return reply(401, { error: 'Inicia sesión como profesor.' })
  const supabaseUrl = Deno.env.get('SUPABASE_URL')
  const serviceRole = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')
  if (!supabaseUrl || !serviceRole) return reply(500, { error: 'Falta configuración del servidor.' })

  // Esta clave permanece únicamente en el entorno de la Edge Function.
  const admin = createClient(supabaseUrl, serviceRole, {
    auth: { autoRefreshToken: false, persistSession: false }
  })
  const { data: who, error: authError } = await admin.auth.getUser(jwt)
  if (authError || !who.user) return reply(401, { error: 'Sesión caducada. Vuelve a entrar.' })

  const { data: teacher, error: teacherError } = await admin
    .from('profiles').select('id,role,active')
    .eq('id', who.user.id).maybeSingle()
  if (teacherError || !teacher || teacher.role !== 'profesor' || teacher.active !== true)
    return reply(403, { error: 'Solo el profesor puede restablecer contraseñas.' })

  let payload: { username?: unknown, password?: unknown }
  try { payload = await req.json() }
  catch { return reply(400, { error: 'Solicitud incorrecta.' }) }

  const username = payload.username
  const password = payload.password
  if (typeof username !== 'string' || !/^alumno\d{2}$/.test(username))
    return reply(400, { error: 'Usuario de alumno no válido.' })
  if (typeof password !== 'string' || password.length < 12 || password.length > 128 ||
      !/[A-Z]/.test(password) || !/[a-z]/.test(password) || !/\d/.test(password))
    return reply(400, { error: 'La contraseña debe tener entre 12 y 128 caracteres, mayúsculas, minúsculas y números.' })

  const { data: pupil, error: pupilError } = await admin
    .from('profiles').select('id,username,role,active,course_id')
    .eq('username', username).maybeSingle()
  if (pupilError || !pupil || pupil.role !== 'alumno')
    return reply(404, { error: 'No se encuentra una cuenta de alumno válida.' })
  if (pupil.active !== true)
    return reply(409, { error: 'La cuenta está desactivada.' })

  const { error: resetError } = await admin.auth.admin.updateUserById(pupil.id, { password })
  if (resetError) return reply(400, { error: 'No se ha podido actualizar la contraseña.' })
  return reply(200, { ok: true, username })
})
