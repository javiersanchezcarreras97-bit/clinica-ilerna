# Clínica ILERNA

Simulador educativo de recepción y logística dental; **únicamente datos ficticios**.

## Estado
Preparación para GitHub Pages + Supabase. Hasta configurar Supabase y probar la autenticación, **no apto para alumnado**.

## Publicación
1. Descomprime `Clinica_ILERNA_GitHub_Supabase_PREPARADA.zip`.
2. En GitHub → Add file → Upload files, añade a la raíz únicamente `index.html`, `logo-horizontal.png` y `logo-icono.png`.
3. En Supabase crea un proyecto gratuito y ejecuta los SQL del ZIP (primero `supabase_estructura.sql`, luego `supabase_alumnos_2026_2027.sql`).
4. Crea usuarios de prueba en Supabase Auth con **contraseñas nuevas**. No reutilices contraseñas de las antiguas versiones HTML.
5. Edita `config.js` con la URL del proyecto y su **clave pública** publishable/anon. Nunca publiques `service_role` ni claves secretas.
6. Activa GitHub → Settings → Pages → Deploy from a branch → main → / (root).
7. Verifica con dos alumnos y un profesor que los registros se guardan y que los permisos impiden acceder a trabajos de otros alumnos.

GitHub Pages aloja la web y Supabase almacena los datos. Los espacios individuales no son una agenda compartida entre alumnos.
