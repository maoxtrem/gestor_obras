-- =====================================================
-- CREAR USUARIO MASTER ADMIN
-- =====================================================
-- Este script crea el usuario master directamente en la tabla auth.users

-- IMPORTANTE: Ejecutar en Supabase SQL Editor

-- Primero, eliminar el usuario si ya existe
DELETE FROM auth.users WHERE email = 'admin@master.com';

-- Crear el usuario master
INSERT INTO auth.users (
    instance_id,
    id,
    aud,
    role,
    email,
    encrypted_password,
    email_confirmed_at,
    raw_app_meta_data,
    raw_user_meta_data,
    created_at,
    updated_at,
    confirmation_token,
    email_change,
    email_change_token_new,
    recovery_token
)
VALUES (
    '00000000-0000-0000-0000-000000000000',
    gen_random_uuid(),
    'authenticated',
    'authenticated',
    'admin@master.com',
    crypt('master2026', gen_salt('bf')),
    NOW(),
    '{"provider":"email","providers":["email"]}',
    '{"user_role":"super-admin","company_id":null}',
    NOW(),
    NOW(),
    '',
    '',
    '',
    ''
);

-- Verificar que se creó correctamente
SELECT 
    id,
    email,
    email_confirmed_at,
    raw_user_meta_data,
    created_at
FROM auth.users 
WHERE email = 'admin@master.com';

-- ✅ Si ves el usuario admin@master.com, ¡ESTÁ LISTO!
